# Required Microsoft Graph Permissions

This toolkit is intended for delegated, read-only audit usage.

## Requested Scopes

- `DeviceManagementManagedDevices.Read.All`
  - Reads Intune managed device inventory and status.
- `DeviceManagementConfiguration.Read.All`
  - Reads device configuration and compliance policy information.
- `DeviceManagementApps.Read.All`
  - Reads mobile apps, detected apps, and app assignment metadata.
- `Device.Read.All`
  - Supports device-related directory lookups.
- `Directory.Read.All`
  - Supports broader directory-backed read scenarios.
- `User.Read.All`
  - Helps resolve user-related device ownership context.

## Notes

- Actual consent requirements depend on your tenant configuration and admin consent model.
- Some report details may require additional roles or may return partial results even when scopes are present.
- Use the minimum permissions approved by your organization.
- This toolkit does not attempt to write, patch, delete, or assign tenant resources.
