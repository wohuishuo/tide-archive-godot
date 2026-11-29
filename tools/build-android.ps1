#Requires -Version 7.0
param(
    [Parameter(Mandatory)]
    [string] $Godot
)

$ErrorActionPreference = 'Stop'
$credentialNames = @(
    'GODOT_ANDROID_KEYSTORE_RELEASE_PATH'
    'GODOT_ANDROID_KEYSTORE_RELEASE_USER'
    'GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD'
)
$configured = @($credentialNames | Where-Object { [Environment]::GetEnvironmentVariable($_, 'Process') })
if ($configured.Count -eq $credentialNames.Count) {
    & "$PSScriptRoot/build-release.ps1" -Godot $Godot -Platform Android
    return
}
if ($configured.Count -gt 0) {
    throw 'Set all three Godot release signing variables, or clear them to use the local signing key.'
}

$signing = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'TideArchive/signing'
$null = New-Item -ItemType Directory -Path $signing -Force
$keystore = Join-Path $signing 'release.keystore'
$passwordFile = Join-Path $signing 'release-password.dpapi'
$keyExists = Test-Path -LiteralPath $keystore -PathType Leaf
$passExists = Test-Path -LiteralPath $passwordFile -PathType Leaf
if ($keyExists -ne $passExists) {
    throw "The release signing files in $signing must stay together to preserve APK updates."
}

try {
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'tidearchive'
    if ($keyExists) {
        $secure = ConvertTo-SecureString (Get-Content -LiteralPath $passwordFile -Raw).Trim()
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = ConvertFrom-SecureString -SecureString $secure -AsPlainText
    } else {
        $secretBytes = [byte[]]::new(24)
        $generator = [Security.Cryptography.RandomNumberGenerator]::Create()
        try { $generator.GetBytes($secretBytes) } finally { $generator.Dispose() }
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [BitConverter]::ToString($secretBytes).Replace('-', '')
        $secure = ConvertTo-SecureString $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -AsPlainText -Force
        $keytool = (Get-Command keytool -CommandType Application).Source
        & $keytool -genkeypair -keystore $keystore -alias tidearchive -storetype PKCS12 -keyalg RSA -keysize 2048 `
            -validity 10000 -dname 'CN=Tide Archive Android' -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
        if ($LASTEXITCODE -ne 0) {
            throw "Could not create the Android signing key (exit $LASTEXITCODE)."
        }
        ConvertFrom-SecureString $secure | Set-Content -LiteralPath $passwordFile -Encoding ascii
    }
    & "$PSScriptRoot/build-release.ps1" -Godot $Godot -Platform Android
} finally {
    foreach ($name in $credentialNames) {
        [Environment]::SetEnvironmentVariable($name, $null, 'Process')
    }
}
