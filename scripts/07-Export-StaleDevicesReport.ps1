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
$thresholdDate = (Get-Date).AddDays(-[int]$config.staleDeviceDays)
$select = "id,deviceName,operatingSystem,osVersion,complianceState,lastSyncDateTime,userPrincipalName,managementAgent,ownerType"
$devices = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?`$select=$select")

$staleRecords = foreach ($device in $devices) {
    if (-not $device.lastSyncDateTime) {
        continue
    }

    $lastSync = [datetimeoffset]$device.lastSyncDateTime
    if ($lastSync.UtcDateTime -lt $thresholdDate.ToUniversalTime()) {
        [pscustomobject]@{
            id                = $device.id
            deviceName        = $device.deviceName
            operatingSystem   = $device.operatingSystem
            osVersion         = $device.osVersion
            complianceState   = $device.complianceState
            lastSyncDateTime  = $device.lastSyncDateTime
            daysSinceLastSync = [math]::Round(((Get-Date) - $lastSync.LocalDateTime).TotalDays, 0)
            userPrincipalName = $device.userPrincipalName
            managementAgent   = $device.managementAgent
            ownerType         = $device.ownerType
        }
    }
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "staleDevices.json") -Data @($staleRecords)
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "staleDevices.csv") -Data @($staleRecords)

return @($staleRecords)
