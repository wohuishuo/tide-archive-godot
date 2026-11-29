#Requires -Version 7.0
param(
    [Parameter(Mandatory)]
    [string] $Godot
)

& "$PSScriptRoot/build-release.ps1" -Godot $Godot -Platform 'Windows Desktop'
