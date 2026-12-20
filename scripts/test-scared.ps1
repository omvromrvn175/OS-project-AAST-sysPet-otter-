$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'test-mood.ps1') -Case Scared -Seconds 25
