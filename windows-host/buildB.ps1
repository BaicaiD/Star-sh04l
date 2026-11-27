# 兼容入口：等价于 build.ps1 -Tree b-tree
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\buildB.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\buildB.ps1 -Target sh04l
param(
    [string]$Target = "sh04l",
    [string]$Zig = ""
)
$ErrorActionPreference = "Stop"
$ps = Join-Path $PSScriptRoot "build.ps1"
$argv = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $ps, "-Tree", "b-tree", "-Target", $Target)
if ($Zig) { $argv += @("-Zig", $Zig) }
& powershell.exe @argv
exit $LASTEXITCODE
