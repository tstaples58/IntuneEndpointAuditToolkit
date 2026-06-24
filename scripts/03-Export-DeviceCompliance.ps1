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
$policies = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/deviceCompliancePolicies")
$devices = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?`$select=id,deviceName,userPrincipalName,operatingSystem,complianceState,lastSyncDateTime")

$policyRecords = foreach ($policy in $policies) {
    [pscustomobject]@{
        id                   = $policy.id
        displayName          = $policy.displayName
        description          = $policy.description
        createdDateTime      = $policy.createdDateTime
        lastModifiedDateTime = $policy.lastModifiedDateTime
        version              = $policy.version
    }
}

$deviceStateRecords = New-Object System.Collections.Generic.List[object]
foreach ($device in $devices) {
    try {
        $states = @(Get-GraphCollectionAll -Uri ("https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/{0}/deviceCompliancePolicyStates" -f $device.id))
        if ($states.Count -eq 0) {
            $deviceStateRecords.Add([pscustomobject]@{
                deviceId         = $device.id
                deviceName       = $device.deviceName
                userPrincipalName = $device.userPrincipalName
                operatingSystem  = $device.operatingSystem
                deviceState      = $device.complianceState
                policyId         = $null
                policyDisplayName = $null
                policyState      = $null
                lastSyncDateTime = $device.lastSyncDateTime
            })
        }
        else {
            foreach ($state in $states) {
                $deviceStateRecords.Add([pscustomobject]@{
                    deviceId          = $device.id
                    deviceName        = $device.deviceName
                    userPrincipalName = $device.userPrincipalName
                    operatingSystem   = $device.operatingSystem
                    deviceState       = $device.complianceState
                    policyId          = $state.id
                    policyDisplayName = $state.displayName
                    policyState       = $state.state
                    lastSyncDateTime  = $device.lastSyncDateTime
                })
            }
        }
    }
    catch {
        Write-Warning ("Unable to retrieve detailed compliance states for device {0}: {1}" -f $device.id, $_.Exception.Message)
    }
}

$summary = [pscustomobject]@{
    generatedAt   = (Get-Date).ToString("o")
    policyCount   = $policyRecords.Count
    deviceCounts  = @($devices | Group-Object complianceState | Sort-Object Count -Descending | ForEach-Object {
            [pscustomobject]@{ state = $_.Name; count = $_.Count }
        })
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "compliancePolicies.json") -Data $policies
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "compliancePolicies.csv") -Data $policyRecords
Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "deviceComplianceStates.json") -Data $deviceStateRecords.ToArray()
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "deviceComplianceStates.csv") -Data $deviceStateRecords.ToArray()
Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "deviceCompliance.summary.json") -Data $summary

return $summary
