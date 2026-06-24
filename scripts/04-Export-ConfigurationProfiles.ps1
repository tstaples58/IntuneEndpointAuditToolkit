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
$profiles = @(Get-GraphCollectionAll -Uri "https://graph.microsoft.com/v1.0/deviceManagement/deviceConfigurations")
$profileRecords = foreach ($profile in $profiles) {
    [pscustomobject]@{
        id                   = $profile.id
        profileName          = $profile.displayName
        type                 = $profile.'@odata.type'
        createdDateTime      = $profile.createdDateTime
        lastModifiedDateTime = $profile.lastModifiedDateTime
        description          = $profile.description
    }
}

$detailRecords = New-Object System.Collections.Generic.List[object]
foreach ($profile in $profiles) {
    $detailRecords.Add([pscustomobject]@{
        id                   = $profile.id
        profileName          = $profile.displayName
        type                 = $profile.'@odata.type'
        createdDateTime      = $profile.createdDateTime
        lastModifiedDateTime = $profile.lastModifiedDateTime
        rawJson              = ($profile | ConvertTo-Json -Depth 20 -Compress)
    })
}

Write-JsonFile -Path (Join-Path -Path $targetPath -ChildPath "configurationProfiles.json") -Data $profiles
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "configurationProfiles.csv") -Data $profileRecords
Write-CsvFile -Path (Join-Path -Path $targetPath -ChildPath "configurationProfiles.settings.csv") -Data $detailRecords.ToArray()

return $profileRecords
