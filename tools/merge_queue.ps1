param(
    [Parameter(Mandatory = $true)]
    [string]$Branch,
    [string]$TargetBranch = 'v5-governance',
    [string]$Holder = 'integrator',
    [ValidateSet('fast', 'full')]
    [string]$Level = 'fast',
    [string]$Tests = '',
    [string]$Cluster = 'merge-queue',
    [string]$Worktree = (Get-Location).Path,
    [string]$MainRepo = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'
$useBdSlot = $false
$mutex = $null
$mutexHeld = $false

function Ensure-Slot {
    $null = & bd merge-slot check --json 2>$null
    if ($LASTEXITCODE -ne 0) {
        $null = & bd merge-slot create 2>$null
    }
    $acq = & bd merge-slot acquire --holder $Holder 2>&1
    if ($LASTEXITCODE -eq 0) {
        $script:useBdSlot = $true
        Write-Host "[merge_queue] acquired bd merge-slot as $Holder"
        return
    }
    # Fallback to named Windows Mutex when merge-slot is unavailable
    Write-Host "[merge_queue] bd merge-slot unavailable ($acq); falling back to named Mutex"
    $script:mutex = [System.Threading.Mutex]::new($false, 'Local\TideArchiveMergeQueueMutex')
    $script:mutexHeld = $script:mutex.WaitOne([TimeSpan]::FromMinutes(10))
    if (-not $script:mutexHeld) { throw "Could not acquire fallback merge mutex" }
}

function Release-Slot {
    if ($script:useBdSlot) {
        & bd merge-slot release --holder $Holder 2>&1 | Out-Null
        Write-Host "[merge_queue] released bd merge-slot"
    } elseif ($script:mutexHeld -and $script:mutex) {
        $script:mutex.ReleaseMutex()
        $script:mutex.Dispose()
        Write-Host "[merge_queue] released fallback mutex"
    }
}

Push-Location $Worktree
try {
    Ensure-Slot
    Write-Host "[merge_queue] rebasing $Branch onto $TargetBranch"
    git checkout $Branch
    if ($LASTEXITCODE -ne 0) { throw "git checkout $Branch failed" }
    git rebase $TargetBranch
    if ($LASTEXITCODE -ne 0) {
        git rebase --abort 2>$null
        throw "git rebase $TargetBranch failed on $Branch"
    }
    Write-Host "[merge_queue] running gate -Level $Level"
    & pwsh -NoProfile -File (Join-Path $Worktree 'tools\gate.ps1') -Level $Level -Cluster $Cluster -Worktree $Worktree -Tests $Tests
    if ($LASTEXITCODE -ne 0) { throw "gate failed for $Branch" }

    Write-Host "[merge_queue] fast-forward merging $Branch into $TargetBranch (in $MainRepo)"
    git -C $MainRepo checkout $TargetBranch
    if ($LASTEXITCODE -ne 0) { throw "git checkout $TargetBranch failed in $MainRepo" }
    git -C $MainRepo merge --ff-only $Branch
    if ($LASTEXITCODE -ne 0) { throw "fast-forward merge failed for $Branch" }
    Write-Host "[merge_queue] MERGED $Branch -> $TargetBranch OK"
} finally {
    Release-Slot
    Pop-Location
}
