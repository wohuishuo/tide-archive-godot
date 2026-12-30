param(
    [ValidateSet('fast', 'full')]
    [string]$Level = 'fast',
    [string]$Cluster = 'default',
    [string]$Worktree = (Get-Location).Path,
    [string]$Godot = 'E:\Godot_v4.7.2-stable_win64_console.exe',
    [string]$Tests = '',
    [int]$TimeoutSec = 300,
    [string]$BugParent = '',
    [int]$SimulateSleepSec = 0
)

$ErrorActionPreference = 'Stop'
$semName = 'Local\TideArchiveGodotGateSem'
$sem = [System.Threading.Semaphore]::new(2, 2, $semName)
$acquired = $false
$tWaitStart = [DateTime]::UtcNow
$outDir = "E:\tide-tmp\$Cluster"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Run-Step([string]$Name, [string[]]$CmdArgs, [string]$AppDataDir = '', [int]$StepTimeout = $TimeoutSec) {
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $logFile = Join-Path $outDir "gate_$($Level)_$Name.log"
    $oldAppData = $env:APPDATA
    try {
        if ($AppDataDir) {
            New-Item -ItemType Directory -Force -Path $AppDataDir | Out-Null
            $env:APPDATA = $AppDataDir
        }
        $exe = $CmdArgs[0]
        $rest = if ($CmdArgs.Length -gt 1) { $CmdArgs[1..($CmdArgs.Length - 1)] } else { @() }
        $proc = Start-Process -FilePath $exe -ArgumentList $rest -WorkingDirectory $Worktree -NoNewWindow -PassThru -RedirectStandardOutput $logFile -RedirectStandardError ($logFile + '.err')
        if (-not $proc.WaitForExit($StepTimeout * 1000)) {
            try { $proc.Kill($true) } catch {}
            throw "TIMEOUT after ${StepTimeout}s in step $Name (log: $logFile)"
        }
        $sw.Stop()
        $exitCode = $proc.ExitCode
        Write-Host ("[gate:{0}:{1}] {2} exit={3} {4:N1}s" -f $Cluster, $Level, $Name, $exitCode, $sw.Elapsed.TotalSeconds)
        if ($exitCode -ne 0) {
            if ($BugParent) {
                $errTail = (Get-Content -LiteralPath ($logFile + '.err') -Tail 15 -ErrorAction SilentlyContinue) -join ' '
                python (Join-Path $Worktree 'tools\run_blackbox.py') --record-only --parent $BugParent --title "Gate $Level failure: $Name" --log $logFile --summary "exit=$exitCode $errTail" | Out-Null
            }
            throw "FAILED step $Name (exit=$exitCode, log=$logFile)"
        }
    } finally {
        $env:APPDATA = $oldAppData
    }
}

try {
    Write-Host ("[gate:{0}] waiting semaphore {1} at {2}" -f $Cluster, $semName, $tWaitStart.ToString('o'))
    $acquired = $sem.WaitOne([TimeSpan]::FromMinutes(15))
    if (-not $acquired) {
        throw "Timed out waiting for Godot gate semaphore"
    }
    $tAcquired = [DateTime]::UtcNow
    $waitedMs = [int]($tAcquired - $tWaitStart).TotalMilliseconds
    Write-Host ("[gate:{0}] ACQUIRED at {1} waited_ms={2}" -f $Cluster, $tAcquired.ToString('o'), $waitedMs)

    if ($SimulateSleepSec -gt 0) {
        Start-Sleep -Seconds $SimulateSleepSec
        $tDone = [DateTime]::UtcNow
        Write-Host ("[gate:{0}] SIMULATED_DONE at {1} waited_ms={2}" -f $Cluster, $tDone.ToString('o'), $waitedMs)
        exit 0
    }

    $profileBase = "E:\tide-tmp\profiles\$Cluster"
    if ($Level -eq 'fast') {
        Run-Step 'validate_cases' @('python', 'tools/validate_cases.py')
        if ($Tests) {
            foreach ($t in ($Tests -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
                $safe = ($t -replace '[^a-zA-Z0-9_]', '_')
                $ad = ''
                if ($t -like '*field_inventory*') { $ad = "$profileBase\inventory-test-profile" }
                elseif ($t -like '*expedition_soak*') { $ad = "$profileBase\expedition-soak-profile" }
                Run-Step $safe @($Godot, '--headless', '--path', $Worktree, '--script', $t) $ad
            }
        } else {
            Run-Step 'rules_v5' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/rules_v5.gd')
        }
    } else {
        Run-Step 'validate_cases' @('python', 'tools/validate_cases.py')
        Run-Step 'verify_audio' @('python', 'tools/audio/verify_audio.py')
        Run-Step 'rules_v5' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/rules_v5.gd')
        Run-Step 'rules_v3' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/rules_v3.gd')
        Run-Step 'field_inventory' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/field_inventory.gd') "$profileBase\inventory-test-profile"
        Run-Step 'expedition_soak' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/expedition_soak.gd') "$profileBase\expedition-soak-profile"
        $uiAdPortrait = Join-Path $Worktree '.work\ui-qa-profile\portrait'
        $uiAdTall = Join-Path $Worktree '.work\ui-qa-profile\tall'
        try {
            if (Test-Path (Join-Path $Worktree '.work\ui-qa-profile')) { Remove-Item -Recurse -Force (Join-Path $Worktree '.work\ui-qa-profile') -ErrorAction SilentlyContinue }
            Run-Step 'release_ui_portrait' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/release_ui.gd', '--', '--portrait') $uiAdPortrait
            Run-Step 'release_ui_tall' @($Godot, '--headless', '--path', $Worktree, '--script', 'res://tests/release_ui.gd', '--', '--tall') $uiAdTall
        } finally {
            $workDir = Join-Path $Worktree '.work'
            if (Test-Path $workDir) { Remove-Item -Recurse -Force $workDir -ErrorAction SilentlyContinue }
        }
        Run-Step 'chaos_transition_audit' @($Godot, '--path', $Worktree, '--script', 'res://tests/chaos_transition_audit.gd')
    }
    Write-Host ("[gate:{0}:{1}] ALL_GREEN" -f $Cluster, $Level)
} finally {
    if ($acquired) {
        $null = $sem.Release()
        Write-Host ("[gate:{0}] RELEASED at {1}" -f $Cluster, [DateTime]::UtcNow.ToString('o'))
    }
    $sem.Dispose()
}
