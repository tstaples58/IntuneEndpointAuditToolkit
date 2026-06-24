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
$select = "id,deviceName,operatingSystem,ownerType,managementAgent,deviceEnrollmentType,complianceState"
$devices = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?`$select=$select")

$summary = [pscustomobject]@{
    generatedAt          = (Get-Date).ToString("o")
    totalDevices         = $devices.Count
    enrollmentTypeCounts = @($devices | Group-Object deviceEnrollmentType | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
    operatingSystemCounts = @($devices | Group-Object operatingSystem | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
    ownershipTypeCounts  = @($devices | Group-Object ownerType | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
    managementAgentCounts = @($devices | Group-Object managementAgent | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
}

$breakdown = foreach ($device in $devices) {
    [pscustomobject]@{
        id                   = $device.id
        deviceName           = $device.deviceName
        operatingSystem      = $device.operatingSystem
        ownerType            = $device.ownerType
        managementAgent      = $device.managementAgent
        deviceEnrollmentType = $device.deviceEnrollmentType
        complianceState      = $device.complianceState
    }
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "enrollmentReport.json") -Data $summary
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "enrollmentBreakdown.csv") -Data $breakdown

return $summary
