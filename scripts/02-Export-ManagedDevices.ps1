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
$select = "id,deviceName,operatingSystem,osVersion,complianceState,managementAgent,ownerType,enrolledDateTime,lastSyncDateTime,userPrincipalName,manufacturer,model,serialNumber"
$uri = "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?`$select=$select"
$devices = @(Get-GraphCollectionAll -Uri $uri)

$records = foreach ($device in $devices) {
    [pscustomobject]@{
        id                = $device.id
        deviceName        = $device.deviceName
        operatingSystem   = $device.operatingSystem
        osVersion         = $device.osVersion
        complianceState   = $device.complianceState
        managementAgent   = $device.managementAgent
        ownerType         = $device.ownerType
        enrolledDateTime  = $device.enrolledDateTime
        lastSyncDateTime  = $device.lastSyncDateTime
        userPrincipalName = $device.userPrincipalName
        manufacturer      = $device.manufacturer
        model             = $device.model
        serialNumber      = $device.serialNumber
    }
}

$summary = [pscustomobject]@{
    generatedAt       = (Get-Date).ToString("o")
    totalDevices      = $records.Count
    operatingSystems  = @($records | Group-Object operatingSystem | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
    complianceStates  = @($records | Group-Object complianceState | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ name = $_.Name; count = $_.Count }
        })
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "managedDevices.json") -Data $records
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "managedDevices.csv") -Data $records
Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "managedDevices.summary.json") -Data $summary

return $records
