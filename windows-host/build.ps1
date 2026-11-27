# 交叉编译 exploit（A 树 / B 树）—— 仓库内自包含版本
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -Tree b-tree -Target sh04l
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1 -Zig C:\zig\zig.exe
#
# 产物：
#   out/ghostlock-<target>      A 树（pselect 载体）
#   out/ghostlockB-<target>     B 树（sendmsg 载体 + stackwrite）
param(
    [ValidateSet("a-tree", "b-tree")][string]$Tree = "a-tree",
    [string]$Target = "808sh",
    [string]$Zig = "",
    [switch]$Preload          # A 树才会编 preload.so（best-effort，需要 bionic）
)

$ErrorActionPreference = "Stop"

$repo  = Split-Path -Parent $PSScriptRoot          # 仓库根
$build = Join-Path (Join-Path $repo "exploit") $Tree
$out   = Join-Path $PSScriptRoot "out"

if (-not $Zig) {
    # 依次尝试：环境变量 → PATH → 仓库上一级的 .tools（开发时的布局）
    if ($env:ZIG) { $Zig = $env:ZIG }
    elseif (Get-Command zig -ErrorAction SilentlyContinue) { $Zig = (Get-Command zig).Source }
    else {
        $cand = Join-Path (Split-Path -Parent $repo) ".tools\zig\ziglang\zig.exe"
        if (Test-Path $cand) { $Zig = $cand }
    }
}
if (-not $Zig -or -not (Test-Path $Zig)) {
    throw "zig not found. 用 -Zig <path> 指定，或设 `$env:ZIG，或把 zig 放进 PATH。"
}
if (-not (Test-Path $build)) { throw "tree not found: $build" }

New-Item -ItemType Directory -Force -Path $out | Out-Null
$env:ZIG_GLOBAL_CACHE_DIR = Join-Path $out "zigcache"
$env:ZIG_LOCAL_CACHE_DIR  = Join-Path $out "zigcache"

$srcsA = @(
    "main.c", "util.c", "slide.c", "perf_slide.c", "fops.c",
    "sendmsg_route.c", "pipe.c", "root.c", "standalone.c"
)
$srcsB = $srcsA + @("stackwrite.c")
$srcs  = if ($Tree -eq "b-tree") { $srcsB } else { $srcsA }

$cfiles = $srcs | ForEach-Object { Join-Path $build "src\$_" }
foreach ($f in $cfiles) { if (-not (Test-Path $f)) { throw "missing source: $f" } }

$inc = Join-Path $build "src"
$hdr = Join-Path $inc "targets\$Target\target.h"
if (-not (Test-Path $hdr)) { throw "missing target header: $hdr" }

$common = @(
    "-O2", "-fPIE", "-Wall", "-Wextra",
    "-Wno-unused-parameter", "-Wno-sign-compare", "-Wno-unused-function",
    "-I", $inc, "-include", $hdr
)

$name = if ($Tree -eq "b-tree") { "ghostlockB-$Target" } else { "ghostlock-$Target" }
Write-Host "== $Tree standalone (static musl, target=$Target) =="
$exe = Join-Path $out $name
& $Zig cc -target aarch64-linux-musl -static @common @cfiles -o $exe -pthread
if ($LASTEXITCODE -ne 0) { throw "standalone build failed" }
Write-Host ("OK  {0}  {1:N0} bytes" -f $exe, (Get-Item $exe).Length)

if ($Preload -and $Tree -eq "a-tree") {
    Write-Host "== preload.so (bionic, -nostdlib) =="
    $objdir = Join-Path $out "obj"
    New-Item -ItemType Directory -Force -Path $objdir | Out-Null
    $objs = @(); $ok = $true
    foreach ($f in @("main", "util", "slide", "fops", "pipe", "root", "preload")) {
        $o = Join-Path $objdir "$f.o"; $objs += $o
        & $Zig cc -target aarch64-linux-musl -fPIC -O2 -w -I $inc -include $hdr `
            -c (Join-Path $build "src\$f.c") -o $o
        if ($LASTEXITCODE -ne 0) { $ok = $false; break }
    }
    if ($ok) {
        & $Zig cc -target aarch64-linux-musl -shared -nostdlib @objs -o (Join-Path $out "preload-$Target.so")
        $ok = ($LASTEXITCODE -eq 0)
    }
    if ($ok) { Write-Host "OK  preload-$Target.so" }
    else     { Write-Warning "preload.so build failed (best-effort; standalone 不受影响)" }
}

Write-Host "done -> $out"
