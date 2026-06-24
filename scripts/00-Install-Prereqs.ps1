[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

. (Join-Path -Path $PSScriptRoot -ChildPath "..\shared\IntuneEndpointAudit.Common.ps1")

Write-Host "Ensuring Microsoft Graph PowerShell prerequisites are installed..."
Ensure-Module -Name "Microsoft.Graph.Authentication" | Out-Null
Ensure-Module -Name "Microsoft.Graph" | Out-Null
Write-Host "Prerequisite check complete."
