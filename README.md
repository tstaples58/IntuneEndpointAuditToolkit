# IntuneEndpointAuditToolkit

`IntuneEndpointAuditToolkit` is a PowerShell 7 audit toolkit for exporting and reviewing Microsoft Intune / Endpoint Manager data through Microsoft Graph. It is designed for read-only use, public portfolio sharing, and repeatable tenant assessments without making configuration changes.

## What It Does

The toolkit exports data and summaries for:

- Managed devices
- Device compliance posture
- Configuration profiles
- Detected apps
- Mobile app assignments
- Stale devices
- Enrollment trends
- High-level endpoint summary metrics

Exports are written to timestamped folders under `output/` as JSON and CSV where practical.

## Included Audit Scripts

- `scripts/00-Install-Prereqs.ps1`
- `scripts/01-Connect-Graph.ps1`
- `scripts/Invoke-IntuneEndpointAudit.ps1`
- `scripts/02-Export-ManagedDevices.ps1`
- `scripts/03-Export-DeviceCompliance.ps1`
- `scripts/04-Export-ConfigurationProfiles.ps1`
- `scripts/05-Export-DetectedApps.ps1`
- `scripts/06-Export-AppAssignments.ps1`
- `scripts/07-Export-StaleDevicesReport.ps1`
- `scripts/08-Export-EnrollmentReport.ps1`
- `scripts/09-Export-EndpointSummary.ps1`

## Prerequisites

- PowerShell 7
- Permission to sign in to Microsoft Graph
- Microsoft Graph PowerShell modules

Install prerequisites:

```powershell
pwsh ./scripts/00-Install-Prereqs.ps1
```

## Required Graph Permissions

The sample config requests these delegated scopes:

- `DeviceManagementManagedDevices.Read.All`
- `DeviceManagementConfiguration.Read.All`
- `DeviceManagementApps.Read.All`
- `Device.Read.All`
- `Directory.Read.All`
- `User.Read.All`

See [docs/permissions.md](docs/permissions.md) for details.

## Getting Started

1. Copy `config/tenant.sample.json` to `config/tenant.json`.
2. Replace the placeholder values with your tenant-safe settings.
3. Install prerequisites.
4. Connect to Graph.
5. Run the full audit or individual reports.

Connect to Graph:

```powershell
pwsh ./scripts/01-Connect-Graph.ps1
```

Run the full audit:

```powershell
pwsh ./scripts/Invoke-IntuneEndpointAudit.ps1
```

## Running Individual Reports

Examples:

```powershell
pwsh ./scripts/02-Export-ManagedDevices.ps1
pwsh ./scripts/03-Export-DeviceCompliance.ps1
pwsh ./scripts/07-Export-StaleDevicesReport.ps1
```

You can also pass a custom config or output path:

```powershell
pwsh ./scripts/02-Export-ManagedDevices.ps1 -ConfigPath ./config/tenant.json -OutputPath ./output/manual-run
```

## Safety Defaults

- Read-only Graph operations only
- No AzureAD or MSOnline dependencies
- No tenant mutations
- Sample values only in tracked config
- Output is ignored by git
- Orchestrated runs continue if one workload fails

## Known Limitations

Some Graph endpoints vary by license, role, or API maturity. Review [docs/known-limitations.md](docs/known-limitations.md) before using the toolkit in production-like assessments.

## Portfolio / Resume Summary

This project demonstrates:

- PowerShell 7 automation design
- Microsoft Graph reporting patterns
- Error-tolerant orchestration
- Public-safe configuration management
- Endpoint governance and audit reporting
