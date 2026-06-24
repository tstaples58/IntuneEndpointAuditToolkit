# Known Limitations

- Some Microsoft Graph Intune endpoints can return different shapes across tenants.
- Certain detailed configuration or compliance relationships may require beta endpoints for richer reporting.
- Assignment target objects can vary significantly by app type and assignment model.
- Large tenants may experience longer runtimes due to pagination and per-item detail requests.
- Detailed compliance state collection can be slower because some data is only exposed through nested requests.
- This toolkit assumes delegated interactive authentication and does not include unattended credential flows.
- Summary reports are derived from data available at run time and may not match every portal visualization exactly.
- Live tenant validation is still required before relying on the toolkit for operational reporting.
