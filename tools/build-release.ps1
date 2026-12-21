#Requires -Version 7.0
param(
    [Parameter(Mandatory)]
    [string] $Godot,
    [Parameter(Mandatory)]
    [ValidateSet('Android', 'Windows Desktop')]
    [string] $Platform
)

$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$godotPath = (Get-Command -Name $Godot -CommandType Application).Source
$dist = Join-Path $project 'dist'
$extension = if ($Platform -eq 'Android') { 'apk' } else { 'exe' }
$release = Join-Path $dist "TideArchive.$extension"
$staging = Join-Path $dist ".TideArchive-staging.$extension"
$signatureSidecar = "$staging.idsig"
$log = Join-Path $dist 'build.log'
$budget = 10000000000L
$reserve = 512MB

function Assert-AndroidAssets([string] $Apk) {
    $presets = [IO.File]::ReadAllText((Join-Path $project 'export_presets.cfg'))
    $section = [regex]::Match($presets, '(?ms)^\[preset\.\d+\]\s*name="Android".*?(?=^\[|\z)').Value
    $includes = [regex]::Match($section, '(?m)^include_filter="([^"]+)"').Groups[1].Value
    if (-not $includes) { throw 'Android export has no raw asset include filters.' }
    $archive = [IO.Compression.ZipFile]::OpenRead($Apk)
    $verified = 0
    try {
        foreach ($pattern in $includes.Split(',')) {
            $fullPattern = Join-Path $project $pattern
            if ($pattern.Contains('*') -or $pattern.Contains('?')) {
                $files = @(Get-ChildItem -Path $fullPattern -File)
            } else {
                $parent = [IO.Path]::GetDirectoryName($fullPattern)
                $files = @(Get-ChildItem -LiteralPath $parent -File -Filter ([IO.Path]::GetFileName($fullPattern)))
            }
            if ($files.Count -eq 0) { throw "Required Android content is missing: $pattern" }
            foreach ($file in $files) {
                $relative = [IO.Path]::GetRelativePath($project, $file.FullName).Replace('\', '/')
                $member = $archive.GetEntry("assets/$relative")
                if ($null -eq $member -or $member.Length -ne $file.Length) { throw "Missing or incomplete APK asset: $relative" }
                $stream = $member.Open()
                try { $digest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)) }
                finally { $stream.Dispose() }
                if ($digest -ne (Get-FileHash -LiteralPath $file.FullName).Hash) { throw "APK content mismatch: $relative" }
                $verified++
            }
        }
    } finally { $archive.Dispose() }
    Add-Content -LiteralPath $log -Value "Verified $verified packaged source files by SHA-256."
}

if (Test-Path -LiteralPath $dist) {
    $output = Get-Item -LiteralPath $dist -Force
    if (-not $output.PSIsContainer -or ($output.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected a local output directory at $dist."
    }
} else {
    $null = New-Item -ItemType Directory -Path $dist
}

# An exclusive handle prevents two builds from using the same log and staging file.
$lockPath = Join-Path $dist '.build.lock'
$lock = [IO.FileStream]::new($lockPath, [IO.FileMode]::OpenOrCreate,
    [IO.FileAccess]::ReadWrite, [IO.FileShare]::None, 1, [IO.FileOptions]::DeleteOnClose)
try {
    if (Test-Path -LiteralPath $staging) {
        Remove-Item -LiteralPath $staging -Force
    }
    $bytes = (Get-ChildItem -LiteralPath $project -Recurse -Force -File | Measure-Object Length -Sum).Sum
    $disk = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($project))
    if ($bytes + $reserve -gt $budget -or $disk.AvailableFreeSpace -lt $reserve) {
        throw 'The project needs at least 512 MiB of build headroom within the 10 GB budget.'
    }

    Set-Content -LiteralPath $log -Value "Tide Archive | $Platform release" -Encoding UTF8
    foreach ($arguments in @(
        @( '--headless', '--path', $project, '--editor', '--import' ),
        @( '--headless', '--path', $project, '--export-release', $Platform, $staging )
    )) {
        & $godotPath @arguments 2>&1 | ForEach-Object {
            $line = [string] $_
            $password = $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
            if ($password) { $line = $line.Replace($password, '<REDACTED>') }
            $line
        } | Add-Content -LiteralPath $log -Encoding UTF8
        if ($LASTEXITCODE -ne 0) {
            throw "Godot exited with code $LASTEXITCODE. See $log."
        }
    }
    if ((Select-String -LiteralPath $log -Pattern '^(SCRIPT ERROR:|ERROR:)') -or
        -not (Test-Path -LiteralPath $staging -PathType Leaf)) {
        throw "Godot reported an error or did not produce the release. See $log."
    }

    $bytes = (Get-ChildItem -LiteralPath $project -Recurse -Force -File | Measure-Object Length -Sum).Sum
    if ($bytes -gt $budget) {
        throw 'The new build exceeds the 10 GB project budget.'
    }
    if ($Platform -eq 'Android') {
        Assert-AndroidAssets $staging
    }
    for ($attempt = 1; ; $attempt++) {
        try {
            [IO.File]::Move($staging, $release, $true)
            break
        } catch [IO.IOException] {
            $code = $_.Exception.HResult -band 0xffff
            if ($code -notin 32, 33) {
                throw
            }
            if ($attempt -eq 20) {
                throw "Windows has locked $release. Close any program using it before rebuilding."
            }
            Start-Sleep -Milliseconds 200
        }
    }
    Write-Output $release
} finally {
    try {
        if (Test-Path -LiteralPath $staging) {
            Remove-Item -LiteralPath $staging -Force
        }
        if (Test-Path -LiteralPath $signatureSidecar) {
            Remove-Item -LiteralPath $signatureSidecar -Force
        }
    } finally {
        $lock.Dispose()
    }
}
