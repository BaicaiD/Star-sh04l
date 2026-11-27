# 一键上传到 GitHub
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\push.ps1 -Remote https://github.com/<你>/kagerou-sh04l-port.git
#
# 首次会创建 main 分支并推送；之后再跑只做 push。
# 仓库里已经有两个 commit，不要 -f 覆盖。
param(
    [Parameter(Mandatory = $true)][string]$Remote,
    [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot      # 仓库根
Push-Location $repo
try {
    if (-not (Test-Path (Join-Path $repo ".git"))) {
        throw "不是 git 仓库：$repo"
    }
    $existing = git remote 2>$null
    if ($existing -contains "origin") {
        git remote set-url origin $Remote
        Write-Host "origin 已更新 -> $Remote"
    } else {
        git remote add origin $Remote
        Write-Host "origin 已添加 -> $Remote"
    }
    $cur = (git rev-parse --abbrev-ref HEAD).Trim()
    if ($cur -ne $Branch) { git branch -M $Branch }
    git push -u origin $Branch
    Write-Host ""
    Write-Host "完成。仓库地址：$Remote"
} finally {
    Pop-Location
}
