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
$apps = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceAppManagement/mobileApps")

$assignmentRecords = New-Object System.Collections.Generic.List[object]
foreach ($app in $apps) {
    try {
        $assignments = @(Get-GraphCollectionAll -Uri ("https://graph.microsoft.com/v1.0/deviceAppManagement/mobileApps/{0}/assignments" -f $app.id))
        if ($assignments.Count -eq 0) {
            $assignmentRecords.Add([pscustomobject]@{
                appId            = $app.id
                displayName      = $app.displayName
                publisher        = $app.publisher
                appType          = $app.'@odata.type'
                assignmentId     = $null
                intent           = $null
                targetType       = $null
                targetGroupId    = $null
                targetCollection = $null
            })
        }
        else {
            foreach ($assignment in $assignments) {
                $target = $assignment.target
                $assignmentRecords.Add([pscustomobject]@{
                    appId            = $app.id
                    displayName      = $app.displayName
                    publisher        = $app.publisher
                    appType          = $app.'@odata.type'
                    assignmentId     = $assignment.id
                    intent           = $assignment.intent
                    targetType       = $target.'@odata.type'
                    targetGroupId    = $target.groupId
                    targetCollection = $target.deviceAndAppManagementAssignmentFilterType
                })
            }
        }
    }
    catch {
        Write-Warning ("Unable to retrieve assignments for app {0}: {1}" -f $app.id, $_.Exception.Message)
    }
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "mobileApps.json") -Data $apps
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "appAssignments.csv") -Data $assignmentRecords.ToArray()
Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "appAssignments.json") -Data $assignmentRecords.ToArray()

return $assignmentRecords.ToArray()
