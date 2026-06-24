[CmdletBinding()]
param(
    [string]$ConfigPath
)

$ErrorActionPreference = "Stop"

. (Join-Path -Path $PSScriptRoot -ChildPath "..\shared\IntuneEndpointAudit.Common.ps1")

$config = Get-IntuneEndpointAuditConfig -ConfigPath $ConfigPath
$context = Connect-GraphFromConfig -Config $config

Write-Host "Connected to Microsoft Graph."
Write-Host ("TenantId: {0}" -f $context.TenantId)
Write-Host ("ClientId: {0}" -f $context.ClientId)
Write-Host ("Account:  {0}" -f $context.Account)
Write-Host ("Scopes:   {0}" -f (($context.Scopes | Sort-Object) -join ", "))
