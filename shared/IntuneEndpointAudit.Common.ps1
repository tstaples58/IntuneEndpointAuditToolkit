Set-StrictMode -Version Latest

function Get-IntuneEndpointAuditRoot {
    [CmdletBinding()]
    param()

    $root = Split-Path -Path $PSScriptRoot -Parent
    return (Resolve-Path -Path $root).Path
}

function Get-IntuneEndpointAuditConfig {
    [CmdletBinding()]
    param(
        [string]$ConfigPath
    )

    $root = Get-IntuneEndpointAuditRoot

    if (-not $ConfigPath) {
        $defaultConfig = Join-Path -Path $root -ChildPath "config\tenant.json"
        $sampleConfig = Join-Path -Path $root -ChildPath "config\tenant.sample.json"
        $ConfigPath = if (Test-Path -LiteralPath $defaultConfig) { $defaultConfig } else { $sampleConfig }
    }

    if (-not (Test-Path -LiteralPath $ConfigPath)) {
        throw "Config file not found: $ConfigPath"
    }

    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json -Depth 10
    $config | Add-Member -NotePropertyName ConfigPath -NotePropertyValue (Resolve-Path -Path $ConfigPath).Path -Force
    return $config
}

function Ensure-Module {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [string]$MinimumVersion
    )

    $installedModule = Get-Module -ListAvailable -Name $Name | Sort-Object Version -Descending | Select-Object -First 1
    if ($installedModule) {
        if (-not $MinimumVersion -or $installedModule.Version -ge [version]$MinimumVersion) {
            return $true
        }
    }

    Write-Host "Installing module $Name for CurrentUser scope..."
    $installParams = @{
        Name       = $Name
        Scope      = "CurrentUser"
        Force      = $true
        Repository = "PSGallery"
    }

    if ($MinimumVersion) {
        $installParams["MinimumVersion"] = $MinimumVersion
    }

    Install-Module @installParams
    return $true
}

function Import-IntuneEndpointAuditPrereqs {
    [CmdletBinding()]
    param()

    Ensure-Module -Name "Microsoft.Graph.Authentication" | Out-Null
    Ensure-Module -Name "Microsoft.Graph" | Out-Null

    Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
    Import-Module Microsoft.Graph -ErrorAction Stop
}

function Ensure-OutputDirectory {
    [CmdletBinding()]
    param(
        [string]$Path
    )

    $root = Get-IntuneEndpointAuditRoot

    if (-not $Path) {
        $config = Get-IntuneEndpointAuditConfig
        $Path = $config.reportOutputPath
    }

    $resolvedPath = if ([System.IO.Path]::IsPathRooted($Path)) {
        $Path
    }
    else {
        Join-Path -Path $root -ChildPath $Path
    }

    if (-not (Test-Path -LiteralPath $resolvedPath)) {
        New-Item -Path $resolvedPath -ItemType Directory -Force | Out-Null
    }

    return (Resolve-Path -Path $resolvedPath).Path
}

function New-AuditRunDirectory {
    [CmdletBinding()]
    param(
        [string]$BaseOutputPath
    )

    $basePath = Ensure-OutputDirectory -Path $BaseOutputPath
    $runName = "run-{0}" -f (Get-Date -Format "yyyyMMdd-HHmmss")
    $runPath = Join-Path -Path $basePath -ChildPath $runName

    New-Item -Path $runPath -ItemType Directory -Force | Out-Null
    return (Resolve-Path -Path $runPath).Path
}

function Write-JsonFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [AllowNull()]
        $Data
    )

    $parent = Split-Path -Path $Path -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -Path $parent -ItemType Directory -Force | Out-Null
    }

    $json = $Data | ConvertTo-Json -Depth 20
    Set-Content -LiteralPath $Path -Value $json -Encoding utf8
}

function Write-CsvFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]]$Data
    )

    $parent = Split-Path -Path $Path -Parent
    if ($parent -and -not (Test-Path -LiteralPath $parent)) {
        New-Item -Path $parent -ItemType Directory -Force | Out-Null
    }

    if ($Data.Count -eq 0) {
        @() | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8
        return
    }

    $Data | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8
}

function Connect-GraphFromConfig {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        $Config
    )

    Import-IntuneEndpointAuditPrereqs

    $connectParams = @{
        Scopes    = @($Config.graphScopes)
        NoWelcome = $true
    }

    if ($Config.tenantId -and $Config.tenantId -ne "<TENANT_ID>") {
        $connectParams["TenantId"] = $Config.tenantId
    }

    Connect-MgGraph @connectParams | Out-Null
    return Get-MgContext
}

function Invoke-GraphRequestJson {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Uri,

        [ValidateSet("GET", "POST")]
        [string]$Method = "GET"
    )

    Invoke-MgGraphRequest -Method $Method -Uri $Uri -OutputType PSObject
}

function Get-GraphCollectionAll {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Uri
    )

    $results = New-Object System.Collections.Generic.List[object]
    $nextLink = $Uri

    while ($nextLink) {
        $response = Invoke-GraphRequestJson -Uri $nextLink
        if ($null -ne $response.value) {
            foreach ($item in $response.value) {
                $results.Add($item)
            }
        }
        elseif ($null -ne $response) {
            $results.Add($response)
        }

        $nextLink = $response.'@odata.nextLink'
    }

    return $results.ToArray()
}

function Test-ConfiguredWorkload {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        $Config,

        [Parameter(Mandatory)]
        [string]$WorkloadName
    )

    return @($Config.workloads) -contains $WorkloadName
}
