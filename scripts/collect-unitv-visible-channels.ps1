param(
    [Parameter(Mandatory=$true)][string]$Adb,
    [Parameter(Mandatory=$true)][string]$Serial,
    [Parameter(Mandatory=$true)][string]$OutputCsv,
    [ValidateRange(1,20)][int]$Pages = 10
)
$ErrorActionPreference = 'Stop'
# Only explicitly whitelisted channel labels leave memory. No raw hierarchy.
$channels = @{}
if (Test-Path -LiteralPath $OutputCsv) {
    Import-Csv -LiteralPath $OutputCsv | ForEach-Object {
        $channels[$_.displayNumber + '|' + $_.name] = $_
    }
}
$previous = ''
$stalled = 0
for ($page = 0; $page -lt $Pages; $page++) {
    $raw = (& $Adb -s $Serial exec-out uiautomator dump --compressed /dev/tty) -join "`n"
    $start = $raw.IndexOf('<?xml')
    $end = $raw.IndexOf('</hierarchy>')
    if ($start -lt 0 -or $end -lt $start) { throw 'No valid UI hierarchy; stopping without saving raw data.' }
    [xml]$ui = $raw.Substring($start, $end + 12 - $start)
    $list = $ui.SelectSingleNode('//node[@resource-id="com.global.unitviptv:id/mLvChannelList"]')
    if (-not $list) { throw 'Channel list not visible; no input sent.' }
    $names = @($list.SelectNodes('.//node[@resource-id="com.global.unitviptv:id/mTvChannelName"]'))
    $numbers = @($list.SelectNodes('.//node[@resource-id="com.global.unitviptv:id/mTvNumber"]'))
    $keys = @()
    foreach ($nameNode in $names) {
        $name = $nameNode.GetAttribute('text')
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        $bounds = [regex]::Match($nameNode.GetAttribute('bounds'), '^\[\d+,(\d+)\]\[\d+,(\d+)\]$')
        $number = ''
        foreach ($numberNode in $numbers) {
            $nb = [regex]::Match($numberNode.GetAttribute('bounds'), '^\[\d+,(\d+)\]\[\d+,(\d+)\]$')
            if ($nb.Success -and $bounds.Success -and $nb.Groups[1].Value -eq $bounds.Groups[1].Value) {
                $number = $numberNode.GetAttribute('text'); break
            }
        }
        $key = $number + '|' + $name
        $keys += $key
        $channels[$key] = [pscustomobject]@{
            displayNumber = $number; name = $name
            evidence = 'visible_ui'; backendId = ''; playbackSource = ''
        }
    }
    $channels.Values | Sort-Object name,displayNumber | Export-Csv -LiteralPath $OutputCsv -NoTypeInformation -Encoding UTF8
    $signature = $keys -join '|'
    if ($signature -eq $previous) { $stalled++ } else { $stalled = 0 }
    Write-Output ('PAGE=' + ($page+1) + ' UNIQUE_OBSERVED=' + $channels.Count + ' UNCHANGED=' + $stalled)
    if ($stalled -ge 2 -or $names.Count -eq 0) { break }
    $previous = $signature
    if ($page -lt $Pages-1) {
        $lb = [regex]::Match($list.GetAttribute('bounds'), '^\[(\d+),(\d+)\]\[(\d+),(\d+)\]$')
        if (-not $lb.Success) { throw 'Unknown list bounds; no input sent.' }
        $x = [int](([int]$lb.Groups[1].Value + [int]$lb.Groups[3].Value)/2)
        $bottom = [int]$lb.Groups[4].Value - 35
        $top = [int]$lb.Groups[2].Value + 35
        & $Adb -s $Serial shell input swipe $x $bottom $x $top 500 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'ADB swipe failed.' }
    }
}
