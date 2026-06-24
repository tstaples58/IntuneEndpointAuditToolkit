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
$select = "id,operatingSystem,complianceState,lastSyncDateTime,deviceEnrollmentType"
$devices = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?`$select=$select")
$thresholdDate = (Get-Date).AddDays(-[int]$config.staleDeviceDays)
$staleCount = @($devices | Where-Object {
        $_.lastSyncDateTime -and ([datetimeoffset]$_.lastSyncDateTime).UtcDateTime -lt $thresholdDate.ToUniversalTime()
    }).Count

$summary = [pscustomobject]@{
    generatedTimestamp   = (Get-Date).ToString("o")
    totalManagedDevices  = $devices.Count
    complianceCounts     = @($devices | Group-Object complianceState | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
    osCounts             = @($devices | Group-Object operatingSystem | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
    staleDeviceCount     = $staleCount
    enrollmentTypeCounts = @($devices | Group-Object deviceEnrollmentType | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "endpointSummary.json") -Data $summary

return $summary
