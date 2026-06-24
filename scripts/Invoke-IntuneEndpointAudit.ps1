[CmdletBinding()]
param(
    [string]$ConfigPath,
    [string]$OutputPath
)

$ErrorActionPreference = "Stop"

. (Join-Path -Path $PSScriptRoot -ChildPath "..\shared\IntuneEndpointAudit.Common.ps1")

$config = Get-IntuneEndpointAuditConfig -ConfigPath $ConfigPath
$context = Connect-GraphFromConfig -Config $config
$runPath = New-AuditRunDirectory -BaseOutputPath $(if ($OutputPath) { $OutputPath } else { $config.reportOutputPath })

$workloadScripts = @(
    [pscustomobject]@{ Name = "ManagedDevices";        Script = "02-Export-ManagedDevices.ps1" },
    [pscustomobject]@{ Name = "DeviceCompliance";      Script = "03-Export-DeviceCompliance.ps1" },
    [pscustomobject]@{ Name = "ConfigurationProfiles"; Script = "04-Export-ConfigurationProfiles.ps1" },
    [pscustomobject]@{ Name = "DetectedApps";          Script = "05-Export-DetectedApps.ps1" },
    [pscustomobject]@{ Name = "AppAssignments";        Script = "06-Export-AppAssignments.ps1" },
    [pscustomobject]@{ Name = "StaleDevices";          Script = "07-Export-StaleDevicesReport.ps1" },
    [pscustomobject]@{ Name = "Enrollment";            Script = "08-Export-EnrollmentReport.ps1" },
    [pscustomobject]@{ Name = "EndpointSummary";       Script = "09-Export-EndpointSummary.ps1" }
)

$manifest = New-Object System.Collections.Generic.List[object]

foreach ($workload in $workloadScripts) {
    if (-not (Test-ConfiguredWorkload -Config $config -WorkloadName $workload.Name)) {
        $manifest.Add([pscustomobject]@{
            Workload     = $workload.Name
            Status       = "Skipped"
            StartedAt    = $null
            CompletedAt  = $null
            OutputFolder = $runPath
            ErrorMessage = "Not enabled in config workloads array."
        })
        continue
    }

    $startedAt = Get-Date
    $scriptPath = Join-Path -Path $PSScriptRoot -ChildPath $workload.Script

    try {
        Write-Host ("Running workload: {0}" -f $workload.Name)
        & $scriptPath -ConfigPath $config.ConfigPath -OutputPath $runPath -SkipConnect | Out-Null

        $manifest.Add([pscustomobject]@{
            Workload     = $workload.Name
            Status       = "Success"
            StartedAt    = $startedAt.ToString("o")
            CompletedAt  = (Get-Date).ToString("o")
            OutputFolder = $runPath
            ErrorMessage = $null
        })
    }
    catch {
        Write-Warning ("Workload failed but audit will continue: {0}. {1}" -f $workload.Name, $_.Exception.Message)
        $manifest.Add([pscustomobject]@{
            Workload     = $workload.Name
            Status       = "Failed"
            StartedAt    = $startedAt.ToString("o")
            CompletedAt  = (Get-Date).ToString("o")
            OutputFolder = $runPath
            ErrorMessage = $_.Exception.Message
        })
    }
}

$manifestPathJson = Join-Path -Path $runPath -ChildPath "manifest.json"
$manifestPathCsv = Join-Path -Path $runPath -ChildPath "manifest.csv"

$manifestPayload = [pscustomobject]@{
    generatedAt      = (Get-Date).ToString("o")
    organizationName = $config.organizationName
    tenantId         = $config.tenantId
    account          = $context.Account
    outputPath       = $runPath
    workloads        = $manifest
}

Write-JsonFile -Path $manifestPathJson -Data $manifestPayload
Write-CsvFile -Path $manifestPathCsv -Data $manifest.ToArray()

Write-Host ("Audit complete. Output folder: {0}" -f $runPath)
