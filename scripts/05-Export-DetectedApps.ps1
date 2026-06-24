[CmdletBinding()]
param(
    [string]$ConfigPath,
    [string]$OutputPath,
    [switch]$SkipConnect
)

$ErrorActionPreference = "Stop"

. (Join-Path -Path $PSScriptRoot -ChildPath "..\shared\IntuneEndpointAudit.Common.ps1")

$config = Get-IntuneEndpointAuditConfig -ConfigPath $ConfigPath
if (-not $SkipConnect) {
    Connect-GraphFromConfig -Config $config | Out-Null
}

$targetPath = Ensure-OutputDirectory -Path $(if ($OutputPath) { $OutputPath } else { $config.reportOutputPath })
$apps = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/detectedApps")

$records = foreach ($app in $apps) {
    [pscustomobject]@{
        id          = $app.id
        displayName = $app.displayName
        version     = $app.version
        publisher   = $app.publisher
        deviceCount = $app.deviceCount
        sizeInByte  = $app.sizeInByte
    }
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "detectedApps.json") -Data $apps
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "detectedApps.csv") -Data $records

return $records
