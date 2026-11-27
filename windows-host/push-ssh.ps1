# 用 deploy key 推送（一次性脚本）
#
# 前提：
#   1) 已在 GitHub 仓库 Settings → Deploy keys 里添加 .secrets\deploy_key.pub
#      并且**勾选了 Allow write access**
#   2) 私钥在 <repo>\.secrets\deploy_key（已生成，已被 .gitignore 排除）
#
# 用法：
#   # 先只验证密钥有没有配对（不推送）
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\push-ssh.ps1 -TestOnly
#
#   # 正常推送
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\push-ssh.ps1
#
#   # 22 端口不通时走 443
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\push-ssh.ps1 -Use443
#
#   # 仓库名/账号不同
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\push-ssh.ps1 -Owner BaicaiD -RepoName myrepo
param(
    [string]$Owner = "BaicaiD",
    [string]$RepoName = "kagerou-sh04l-port",
    [string]$Branch = "main",
    [string]$KeyPath = "",
    [switch]$Use443,
    [switch]$TestOnly
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$sec  = Join-Path $repo ".secrets"
$key  = if ($KeyPath) { $KeyPath } else { Join-Path $sec "deploy_key" }
$kh   = Join-Path $sec "known_hosts"

if (-not (Test-Path $key)) { throw "私钥不存在：$key`n（先生成：ssh-keygen -t ed25519 -f <repo>\.secrets\deploy_key -N '""'）" }
New-Item -ItemType Directory -Force -Path $sec | Out-Null
if (-not (Test-Path $kh)) { New-Item -ItemType File -Path $kh | Out-Null }

# 优先用原生 OpenSSH（Git 自带的 MSYS ssh 在某些环境下会因信号管道失败）
$ssh = "C:\Windows\System32\OpenSSH\ssh.exe"
if (-not (Test-Path $ssh)) { $ssh = "ssh" }

$hostName = if ($Use443) { "ssh.github.com" } else { "github.com" }
$port     = if ($Use443) { 443 } else { 22 }
$url      = if ($Use443) { "ssh://git@ssh.github.com:443/$Owner/$RepoName.git" }
            else          { "git@github.com:$Owner/$RepoName.git" }

# 让 git 调用我们指定的 ssh（带 -i 与主机指纹策略）
$env:GIT_SSH_COMMAND = "`"$ssh`" -i `"$key`" -o IdentitiesOnly=yes -o UserKnownHostsFile=`"$kh`" -o StrictHostKeyChecking=accept-new"

Write-Host "ssh     : $ssh"
Write-Host "key     : $key"
Write-Host "target  : $url"
Write-Host ""

if ($TestOnly) {
    Write-Host "== 验证 deploy key 是否被 GitHub 接受 =="
    & $ssh -i $key -o IdentitiesOnly=yes -o UserKnownHostsFile=$kh -o StrictHostKeyChecking=accept-new `
        -p $port "git@$hostName" 2>&1 | ForEach-Object { "  $_" }
    Write-Host ""
    Write-Host "看到 'successfully authenticated' 且提到仓库名 = 配对成功（exit 1 是正常的）"
    return
}

Push-Location $repo
try {
    if (-not (Test-Path (Join-Path $repo ".git"))) { throw "不是 git 仓库：$repo" }
    if ((& git remote) -contains "origin") { & git remote set-url origin $url }
    else { & git remote add origin $url }
    Write-Host "origin -> $(& git remote get-url origin)"
    Write-Host ""
    Write-Host "== push $Branch =="
    & git push -u origin $Branch
    if ($LASTEXITCODE -ne 0) { throw "push 失败（exit $LASTEXITCODE）" }
    Write-Host ""
    Write-Host "完成：https://github.com/$Owner/$RepoName"
} finally {
    Remove-Item Env:GIT_SSH_COMMAND -ErrorAction SilentlyContinue
    Pop-Location
}
