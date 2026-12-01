param(
    [Parameter(Mandatory=$true)][string]$Library,
    [Parameter(Mandatory=$true)][string]$Objdump,
    [ValidateSet('dispatcher','jni','registration')][string]$Initializer='dispatcher'
)
$ErrorActionPreference = 'Stop'
# Static, narrow interpretation of the ARM64 string initializer, not APK execution.
# Addresses apply only to the analyzed UniTV 4.17.0 ranger ARM64 binary.
if ((Get-FileHash -LiteralPath $Library -Algorithm SHA256).Hash -ne 'FFC8BED5C41D3B5118E1DDBC4D2659B1DD731FA9474B106991FA3475A6CD2A51') {
    throw 'Unexpected library hash; fixed initializer offsets are not valid for this file.'
}
$bytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Library))
if ($bytes[4] -ne 2 -or [BitConverter]::ToUInt16($bytes,18) -ne 183) { throw 'Expected AArch64 ELF.' }
$segments = @()
$phoff = [BitConverter]::ToUInt64($bytes,32)
$phsize = [BitConverter]::ToUInt16($bytes,54)
$phnum = [BitConverter]::ToUInt16($bytes,56)
for ($i=0; $i -lt $phnum; $i++) {
    $p = [int]($phoff + $i*$phsize)
    if ([BitConverter]::ToUInt32($bytes,$p) -eq 1) {
        $segments += [pscustomobject]@{offset=[BitConverter]::ToUInt64($bytes,$p+8); address=[BitConverter]::ToUInt64($bytes,$p+16); size=[BitConverter]::ToUInt64($bytes,$p+32)}
    }
}
function FileOffset([long]$address) {
    foreach ($segment in $segments) {
        if ($address -ge $segment.address -and $address -lt $segment.address+$segment.size) {
            return [int]($segment.offset+$address-$segment.address)
        }
    }
    throw 'Initializer accessed an unmapped address.'
}
$registers = @{x24=0x100000000L; x19=0x100000100L} # Opaque caller pointers, never dereferenced here.
function Value([string]$operand) {
    $operand=$operand.Trim()
    if ($operand.StartsWith('#')) { $operand=$operand.Substring(1) }
    if ($operand -match '^0x') { return [Convert]::ToInt64($operand.Substring(2),16) }
    if ($operand -match '^\d+$') { return [long]$operand }
    $key=$operand -replace '^w','x'
    if (-not $registers.ContainsKey($key)) { throw "Unknown register: $key" }
    return [long]$registers[$key]
}
$writes = [Collections.Generic.HashSet[int]]::new()
$ranges=@{dispatcher=@('0x5f7d34','0x5f914c');jni=@('0x3be1fc','0x3bf3e8');registration=@('0x3bf9f0','0x3bfb74')}
$startAddress,$stopAddress=$ranges[$Initializer]
$assembly = & $Objdump -d "--start-address=$startAddress" "--stop-address=$stopAddress" $Library
if ($LASTEXITCODE -ne 0) { throw 'Disassembly failed.' }
foreach ($line in $assembly) {
    if ($line -notmatch '^\s*[a-f0-9]+:\s+[a-f0-9]+\s+(\w+)\s+(.+)$') { continue }
    $op=$Matches[1]; $argsText=($Matches[2] -split '//')[0].Trim()
    # These four instructions spill/restore input pointers, unrelated to constants.
    if ($op -in @('stur','ldur')) { continue }
    $argsList=$argsText -split ',\s*'
    $dest=$argsList[0] -replace '^w','x'
    switch ($op) {
        {$_ -in @('mov','adrp')} { $registers[$dest]=Value $argsList[1] }
        'add' { $registers[$dest]=(Value $argsList[1])+(Value $argsList[2]) }
        'eor' { $registers[$dest]=((Value $argsList[1]) -bxor (Value $argsList[2])) -band 0xffffffffL }
        'mvn' { $registers[$dest]=(-bnot (Value $argsList[1])) -band 0xffffffffL }
        {$_ -in @('ldrb','strb')} {
            if ($argsText -notmatch '^\w+, \[(x\d+)(?:, #(0x[0-9a-f]+))?\]$') { throw 'Unexpected memory operand.' }
            $base=Value $Matches[1]; $offset=0
            if ($Matches[2]) { $offset=Value $Matches[2] }
            $fileIndex=FileOffset ($base+$offset)
            if ($op -eq 'ldrb') { $registers[$dest]=[long]$bytes[$fileIndex] }
            else { $bytes[$fileIndex]=[byte]((Value $argsList[0]) -band 255); [void]$writes.Add($fileIndex) }
        }
        default { throw "Unsupported instruction: $op" }
    }
}
# Output only short identifier-shaped strings changed by this initializer.
# No URLs, JSON payloads, binary dump, or complete decoded image is saved.
$text=[Text.Encoding]::ASCII.GetString($bytes)
$identifiers=@()
foreach ($match in [regex]::Matches($text,'[\x20-\x7e]{3,100}')) {
    if ($match.Value -notmatch '^[A-Za-z][A-Za-z_.]{2,47}$' -and $match.Value -notmatch '^(?:com|org|net|java)/[A-Za-z0-9_/$]{3,95}$') { continue }
    for ($i=$match.Index; $i -lt $match.Index+$match.Length; $i++) {
        if ($writes.Contains($i)) {
            $address=$null
            foreach ($segment in $segments) {
                if ($match.Index -ge $segment.offset -and $match.Index -lt $segment.offset+$segment.size) {
                    $address='0x{0:x}' -f ($segment.address+$match.Index-$segment.offset); break
                }
            }
            $identifiers += [pscustomobject]@{name=$match.Value; virtualAddress=$address}
            break
        }
    }
}
$descriptors=@()
if ($Initializer -eq 'jni') {
    foreach ($address in @(0x8d7c9c,0x8d7ca4,0x8d7cc0)) {
        $offset=FileOffset $address
        $length=0
        while ($length -lt 128 -and $bytes[$offset+$length] -ne 0) { $length++ }
        $value=[Text.Encoding]::ASCII.GetString($bytes,$offset,$length)
        if ($value -eq '<init>' -or $value -match '^\([A-Za-z0-9_/$;\[\]]*\)[A-Za-z0-9_/$;\[\]]+$') {
            $descriptors += [pscustomobject]@{virtualAddress=('0x{0:x}' -f $address); descriptor=$value}
        }
    }
}
$nativeBinding=$null
if ($Initializer -eq 'registration') {
    $values=@()
    foreach ($address in @(0x151215,0x151784)) {
        $offset=FileOffset $address; $length=0
        while ($length -lt 128 -and $bytes[$offset+$length] -ne 0) { $length++ }
        $values += [Text.Encoding]::ASCII.GetString($bytes,$offset,$length)
    }
    if ($values[0] -cmatch '^[A-Za-z]{1,20}$' -and $values[1] -match '^\([A-Za-z0-9_/$;\[\]]*\)[A-Za-z0-9_/$;\[\]]+$') {
        $nativeBinding=[pscustomobject]@{method=$values[0];descriptor=$values[1];function='0x3c0178';table='0x8d75c8'}
    }
}
[pscustomobject]@{initializer=$Initializer; modifiedBytes=$writes.Count; staticIdentifiers=@($identifiers|Sort-Object name -Unique); jniDescriptors=$descriptors; nativeBinding=$nativeBinding} | ConvertTo-Json -Depth 3
