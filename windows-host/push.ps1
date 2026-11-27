# 一键上传到 GitHub
#
#   方式 A（推荐，无需在本机留 token）：
#     powershell -NoProfile -ExecutionPolicy Bypass -File .\push.ps1 `
#       -Remote https://github.com/<你>/kagerou-sh04l-port.git
#   → 会走 git 的凭据管理器，浏览器登录一次即可
#
#   方式 B（token 自动推送）：把 token 存到 <repo>\.secrets\gh_token.txt（已 gitignore），然后
#     powershell -NoProfile -ExecutionPolicy Bypass -File .\push.ps1 `
#       -Remote https://github.com/<你>/kagerou-sh04l-port.git
#   （脚本会自动发现该文件；也支持 -Token 或 $env:GITHUB_TOKEN）
#
#   可选：把历史提交署名改成你自己的 GitHub 身份
#     ... -UserName "yourname" -UserEmail "123456+yourname@users.noreply.github.com" -RewriteAuthors
param(
    [Parameter(Mandatory = $true)][string]$Remote,
    [string]$Branch = "main",
    [string]$Token = "",
    [string]$UserName = "",
    [string]$UserEmail = "",
    [switch]$RewriteAuthors
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
Push-Location $repo
try {
    if (-not (Test-Path (Join-Path $repo ".git"))) { throw "不是 git 仓库：$repo" }

    # ---- 这台机器上 schannel 取不到凭据（SEC_E_NO_CREDENTIALS），一律改用 openssl 后端 ----
    $git = @("-c", "http.sslBackend=openssl")

    # ---- 身份 ----
    if ($UserName)  { & git @git config user.name  $UserName  }
    if ($UserEmail) { & git @git config user.email $UserEmail }
    if ($RewriteAuthors) {
        if (-not $UserName -or -not $UserEmail) { throw "-RewriteAuthors 需要同时给 -UserName 和 -UserEmail" }
        Write-Host "== 重写历史提交的署名 =="
        $env:GIT_AUTHOR_NAME = $UserName;  $env:GIT_AUTHOR_EMAIL = $UserEmail
        $env:GIT_COMMITTER_NAME = $UserName; $env:GIT_COMMITTER_EMAIL = $UserEmail
        & git @git rebase --root --exec "git commit --amend --no-edit --reset-author" | Out-Null
        Remove-Item Env:GIT_AUTHOR_NAME, Env:GIT_AUTHOR_EMAIL, Env:GIT_COMMITTER_NAME, Env:GIT_COMMITTER_EMAIL
        & git log --oneline
    }

    # ---- token：-Token > $env:GITHUB_TOKEN > .secrets\gh_token.txt ----
    $tokFile = Join-Path $repo ".secrets\gh_token.txt"
    if (-not $Token -and $env:GITHUB_TOKEN) { $Token = $env:GITHUB_TOKEN }
    if (-not $Token -and (Test-Path $tokFile)) {
        $Token = (Get-Content -LiteralPath $tokFile -Raw).Trim()
    }
    if ($Token) {
        $pair = "x-access-token:$Token"
        $b64  = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($pair))
        $git += @("-c", "http.extraHeader=Authorization: Basic $b64")
        Write-Host "认证方式：token（不回显）"
    } else {
        Write-Host "认证方式：git 凭据管理器 / 交互式登录"
    }

    # ---- remote ----
    $existing = & git remote 2>$null
    if ($existing -contains "origin") {
        & git @git remote set-url origin $Remote
        Write-Host "origin 已更新 -> $Remote"
    } else {
        & git @git remote add origin $Remote
        Write-Host "origin 已添加 -> $Remote"
    }

    $cur = (& git rev-parse --abbrev-ref HEAD).Trim()
    if ($cur -ne $Branch) { & git branch -M $Branch }

    Write-Host ""
    Write-Host "== push $Branch =="
    & git @git push -u origin $Branch
    if ($LASTEXITCODE -ne 0) { throw "push 失败（exit $LASTEXITCODE）" }

    Write-Host ""
    Write-Host "完成：$Remote"
} finally {
    Pop-Location
}
