# Run a command on the Linux build box over SSH using the workspace key.
#
#   .\ssh-remote.ps1 "uname -a"
#   .\ssh-remote.ps1 -Target user@host -Port 2222 "nproc"
#   .\ssh-remote.ps1 -T user@host "ls"
#
# Target defaults to the first non-comment line of .dsh-ssh\target.txt.
# BatchMode=yes => never prompts for a password; fails fast instead of hanging.
# On this machine script execution is policy-restricted, so invoke it as:
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\ssh-remote.ps1 "..."
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
$key  = "$root/.dsh-ssh/sh04l_kbuild_key"
$kh   = "$root/.dsh-ssh/known_hosts"

if (-not (Test-Path $key)) { Write-Error "missing key: $key"; exit 2 }

$target = $null
$port   = 22
$cmd    = @()

for ($i = 0; $i -lt $args.Count; $i++) {
    $a = [string]$args[$i]
    switch ($a) {
        '-Target' { $target = [string]$args[$i + 1]; $i++ }
        '-T'      { $target = [string]$args[$i + 1]; $i++ }
        '-Port'   { $port   = [int]$args[$i + 1];    $i++ }
        '-p'      { $port   = [int]$args[$i + 1];    $i++ }
        default   { $cmd   += $a }
    }
}

if (-not $target) {
    $tf = "$root/.dsh-ssh/target.txt"
    if (-not (Test-Path $tf)) { Write-Error "no -Target and no $tf"; exit 2 }
    $target = (
        Get-Content -LiteralPath $tf |
        Where-Object { $_.Trim() -ne '' -and -not $_.TrimStart().StartsWith('#') } |
        Select-Object -First 1
    )
    if ($null -eq $target) { Write-Error "target.txt has no usable line"; exit 2 }
    $target = $target.Trim()
}

if ($cmd.Count -eq 0) { $cmd = @('true') }
$remote = $cmd -join ' '

& ssh -i $key -p $port -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o "UserKnownHostsFile=$kh" -o ConnectTimeout=10 $target $remote
exit $LASTEXITCODE
