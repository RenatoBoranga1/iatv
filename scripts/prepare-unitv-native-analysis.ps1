param(
    [Parameter(Mandatory=$true)][string]$Apk,
    [Parameter(Mandatory=$true)][string]$Upx
)
$ErrorActionPreference='Stop'
foreach ($path in @($Apk,$Upx,$PSScriptRoot)) {
    if ([IO.Path]::GetFullPath($path).StartsWith('D:',[StringComparison]::OrdinalIgnoreCase)) { throw 'Drive D is prohibited.' }
}
if ((Get-FileHash -LiteralPath $Apk -Algorithm SHA256).Hash -ne 'EA884EF8C61D7D290C577470894F7E5F6130CBEB1C1BC16B4A1A7BF10B25CD70') { throw 'Unexpected APK hash.' }
$directory=Join-Path (Split-Path $PSScriptRoot -Parent) 'runtime-private/unitv-native'
New-Item -ItemType Directory -Path $directory -Force | Out-Null
$output=Join-Path $directory 'ranger-arm64-unpacked.so'
$expected='FFC8BED5C41D3B5118E1DDBC4D2659B1DD731FA9474B106991FA3475A6CD2A51'
if (Test-Path -LiteralPath $output) {
    if ((Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash -ne $expected) { throw 'Unexpected existing output; refusing to overwrite.' }
    Write-Output 'Verified existing unpacked library.'
    return
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Apk))
try {
    $stream=$zip.GetEntry('lib/arm64-v8a/libranger-jni.so').Open()
    $memory=[IO.MemoryStream]::new()
    try { $stream.CopyTo($memory); $bytes=$memory.ToArray() }
    finally { $stream.Dispose(); $memory.Dispose() }
} finally { $zip.Dispose() }
# This exact version has 604 trailing bytes after its valid UPX footer.
# Only a separate analysis copy is shortened. Never patch the APK/device.
if ($bytes.Length -ne 7989184 -or [Text.Encoding]::ASCII.GetString($bytes,7988544,4) -ne 'UPX!' -or [BitConverter]::ToUInt32($bytes,7988576) -ne 3263004) { throw 'Unexpected UPX layout.' }
$candidate=Join-Path $directory 'ranger-arm64-footer-candidate.so'
$trimmed=New-Object byte[] 7988580
[Array]::Copy($bytes,$trimmed,$trimmed.Length)
[IO.File]::WriteAllBytes($candidate,$trimmed)
& $Upx -t $candidate
if ($LASTEXITCODE -ne 0) { throw 'UPX integrity test failed; do not trust unpacking.' }
& $Upx -d -o $output $candidate
if ($LASTEXITCODE -ne 0) { throw 'UPX unpack failed.' }
if ((Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash -ne $expected) { throw 'Unexpected unpacked hash.' }
Write-Output 'UPX integrity test and unpacked SHA-256 verified.'
