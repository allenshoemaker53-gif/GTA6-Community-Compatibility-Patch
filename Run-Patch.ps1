param([string]$Game, [string]$DataRoot, [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$exe = Join-Path $PSScriptRoot 'runtime\victory.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Missing runtime\victory.exe; extract the entire package.' }
if ($CheckOnly) { & $exe --version; exit $LASTEXITCODE }
if (Get-Process victory* -ErrorAction SilentlyContinue) { throw 'Close the existing VIctory game first.' }
if (-not $Game) { $Game = Read-Host 'Drag your game_scarlett_master.exe here, then press Enter' }
$Game = $Game.Trim().Trim('"')
if (-not (Test-Path -LiteralPath $Game -PathType Leaf)) { throw 'Game executable not found.' }
$Game = (Resolve-Path -LiteralPath $Game).Path
$gameDir = Split-Path -Parent $Game
if (-not $DataRoot) { $DataRoot = Join-Path $env:LOCALAPPDATA 'GTA6CommunityPatch' }
$DataRoot = [IO.Path]::GetFullPath($DataRoot)
Get-ChildItem Env:VICTORY_* -ErrorAction SilentlyContinue | ForEach-Object { Remove-Item "Env:$($_.Name)" }
$env:VICTORY_GAME_DIR = $gameDir
$env:VICTORY_CACHE_DIR = Join-Path $DataRoot 'cache'
$env:VICTORY_DATA_DIR = Join-Path $DataRoot 'data'
$CardBuffersMB = 1024
$CardWindowsMB = 512
$MipDrop = 0
$set = [ordered]@{
    VICTORY_GAME_DIR             = $gameDir
    VICTORY_PIPELINE_BOOK        = '1'
    VICTORY_LOG                  = 'info'
    VICTORY_BVH_BUILDER          = '0'
    VICTORY_RT_RESOLVE           = '0'
    VICTORY_ACTIVATE_RAYS        = '0'
    VICTORY_FRAME_INTERVAL_MS    = '16.667'

    # RTX 3070 8GB VRAM budget + Scarlett page pool (-1.2 GB texture VRAM)
    VICTORY_DYNAMIC_SLOTS        = '524288'
    VICTORY_MAX_PRELUDES         = '32'
    VICTORY_CARD_BUFFERS_MB      = "$CardBuffersMB"
    VICTORY_CARD_WINDOWS_MB      = "$CardWindowsMB"
    VICTORY_TEXTURE_MIP_DROP     = "$MipDrop"
    VICTORY_TEXTURE_ROOM_PERCENT = '94'
    VICTORY_PAGE_POOL            = '1'
    VICTORY_STAGING_PACK         = '1'
    VICTORY_LEVELS_ON_DEMAND     = '0'

    # Scarlett CPU submit & upload wins (+ 3050 Nsight A/B tweaks)
    VICTORY_WAIT_RESIDENT        = '0'
    VICTORY_JOIN_COPIES          = '0'
    VICTORY_REFRESH_ONCE         = '1'
    VICTORY_CARD_REHASH_RUNS     = '1'
    VICTORY_BACK_OWN_VIEW        = '1'
    VICTORY_WIDE_MERGE           = '1'
    VICTORY_MIRROR_FAST          = '1'
    VICTORY_PIPELINE_WAIT_MS     = '20'
    VICTORY_ASYNC_SUBMIT         = '1'
    VICTORY_QUEUE2               = '1'
    VICTORY_INDIRECT_WINDOW      = '1'
    VICTORY_TEXTURE_NO_WAIT      = '1'
    VICTORY_COPY_PLAIN           = '1'
    VICTORY_WIDE_TEXTURES        = '1'
    VICTORY_INDIRECT_GATHER      = '1'
    VICTORY_LATE_WAIT_LISTS      = '1024'
    VICTORY_CARD_FILLS_BATCH     = '0'
    VICTORY_GATHER_DISPATCH      = '0'
    VICTORY_RELAY                = '2'
    VICTORY_WIDE_BACK            = '1'
    VICTORY_RELAY_COPY           = '1'
    VICTORY_CARD_STEPS           = '2'
    VICTORY_INDIRECT_BATCH       = '2'
    VICTORY_MAP_THREADS          = '1'
    VICTORY_CARD_AWAKE           = '0'
    VICTORY_SHOW_AFTER           = '1'
    VICTORY_JOIN_PARTS           = '8'
    VICTORY_UPLOAD_AHEAD         = '1'
    VICTORY_CARD_BUFFERS_MIN_KB  = '64'
    VICTORY_POOL_DISCARD         = '1'
    VICTORY_FILL_TITLE           = '1'
    VICTORY_PARTIAL_DELTA        = '1'
    VICTORY_BAKE_DELTA           = '1'
    VICTORY_MAP_LOCK_FINE        = '1'
    VICTORY_POOL_CAP             = '1'
    VICTORY_TABLE_MEMO           = '1'
    VICTORY_LIST_ALIAS_EXACT     = '1'
    VICTORY_LIST_HOLD            = '1'
    VICTORY_EARLY_TEXTURES_MS    = '40'
    VICTORY_BAKE_TEXTURES_MS     = '10000'
    VICTORY_HEAP_PASS_MAX        = '0'
    VICTORY_HEAP_CHANGED_MAX     = '0'
    VICTORY_LEAVE_OUT            = '02384a60fda6f2d0'
    VICTORY_WC_NO_BACK           = '1'
    VICTORY_WC_NO_BACK_MIN_KB    = '1024'
    VICTORY_SYNC_IN_PLACE        = '1'
    VICTORY_SPANS_QUICK          = '1'
    VICTORY_SYNC_FINE            = '1'
    VICTORY_HEAP_SYNC_FIRST      = '1'
    VICTORY_HEAP_SYNC_AT_SUBMIT  = '1'
    VICTORY_SOFT_VIEWS           = 'copies'
    VICTORY_SAMPLERS_MADE        = '1'
    VICTORY_TABLE_NAMED_ONLY     = '1'
    VICTORY_QUEUE_MARKS          = '1'
    VICTORY_PORT_CONSTANTS       = '1'
    VICTORY_EARLY_DEPTH          = '1'
}

$set.VICTORY_TEXTURE_MIP_SAFE = '1'
$set.VICTORY_AMBIENT = '0.75'
$set.VICTORY_AMBIENT_AIR = '1.5'
foreach ($name in $set.Keys) { Set-Item -Path "Env:$name" -Value $set[$name] }
New-Item -ItemType Directory -Force -Path $env:VICTORY_CACHE_DIR,$env:VICTORY_DATA_DIR | Out-Null
$logDir = Join-Path $DataRoot 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir ('run-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
Write-Host "Stable controller profile. No startup prewarm. Log: $log" -ForegroundColor Green
$ErrorActionPreference = 'Continue'
& $exe run $Game --execute --console series-s 2>&1 | Tee-Object -FilePath $log
$code = $LASTEXITCODE
Write-Host "Runtime exited with code $code"
exit $code