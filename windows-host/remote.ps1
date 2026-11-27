# Run a local shell script on the Linux build box over SSH.
#
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\remote.ps1 .\tasks\foo.sh
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\remote.ps1 -Port 2222 .\tasks\foo.sh
#
# The local file is base64-encoded and piped into `bash` on the remote side,
# which sidesteps all Windows/PowerShell/native-arg quoting loss.
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$ScriptFile,
    [string]$Target,
    [int]$Port = 22,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$ScriptArgs
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$key  = "$root/.dsh-ssh/sh04l_kbuild_key"
$kh   = "$root/.dsh-ssh/known_hosts"

if (-not (Test-Path $key)) { Write-Error "missing key: $key"; exit 2 }

if (-not $Target) {
    $tf = "$root/.dsh-ssh/target.txt"
    if (-not (Test-Path $tf)) { Write-Error "no -Target and no $tf"; exit 2 }
    $Target = (
        Get-Content -LiteralPath $tf |
        Where-Object { $_.Trim() -ne '' -and -not $_.TrimStart().StartsWith('#') } |
        Select-Object -First 1
    ).Trim()
}

$text = Get-Content -LiteralPath $ScriptFile -Raw
$text = $text -replace "`r`n", "`n"
$b64  = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($text))
if ($b64.Length -gt 60000) { Write-Error "script too large for one-shot ($($b64.Length) chars)"; exit 2 }

$extra = ''
if ($ScriptArgs -and $ScriptArgs.Count -gt 0) {
    $extra = ' -- ' + (($ScriptArgs | ForEach-Object { "'" + ($_ -replace "'", "'\''") + "'" }) -join ' ')
}
$remote = "echo $b64 | base64 -d | bash -s$extra"
& ssh -i $key -p $Port -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o "UserKnownHostsFile=$kh" -o ConnectTimeout=10 $Target $remote
exit $LASTEXITCODE
