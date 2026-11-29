---
name: payroll-engine-mcp-setup
description: Configure the read-only Payroll Engine MCP server for an AI client — isolation level, role permissions, backend connection, offline Regulator profile, and the client entry for Claude Desktop, Cursor or Docker. Use when the user wants to connect an AI assistant to Payroll Engine, restrict MCP access to a tenant, division or employee, or find out why MCP tools are missing or the server does not start.
metadata:
  version: "1.3.1"
---

# Payroll Engine MCP Server Setup

The MCP server gives an AI client read-only access to Payroll Engine over stdio. Access is controlled by two independent settings:

- **Isolation level** — which records are returned (`MultiTenant`, `Tenant`, `Division`, `Employee`)
- **Permissions** — which tools are registered, per role (`HR`, `Payroll`, `Report`, `System`, `Regulator`), each `Read` or `None`

The full tool inventory, the role × isolation matrix and the persona table are in [references/mcp-tools.md](references/mcp-tools.md).

## Workflow

1. **Clarify the audience.** Who talks to the assistant: an employee (self-service), HR, a payroll specialist, an analyst, an administrator, or a regulation author working with lex manifests?
2. **Choose the narrowest isolation level** that serves the audience:

   | Audience | Isolation level | Required settings |
   |:---|:---|:---|
   | Employee self-service — master data and its history only, no payroll results | `Employee` | `TenantIdentifier`, `EmployeeIdentifier` |
   | Team or department | `Division` | `TenantIdentifier`, `DivisionName` |
   | One company | `Tenant` | `TenantIdentifier` |
   | Operator of several tenants | `MultiTenant` | — |

3. **Grant only the roles the audience needs.** Start from the persona table in the reference; set every other role to `None` explicitly, because the backend roles default to `Read`. A role cannot be granted where the matrix shows `✗` (e.g. `Payroll` at `Employee` level).
4. **Write the settings** to `appsettings.json` or as environment variables (`__` separator):

   ```json
   {
     "McpServer": {
       "IsolationLevel": "Tenant",
       "TenantIdentifier": "acme-corp",
       "Permissions": { "HR": "Read", "Payroll": "Read", "Report": "None", "System": "None" }
     },
     "ApiSettings": { "BaseUrl": "https://localhost", "Port": 443 }
   }
   ```

   ```
   McpServer__IsolationLevel=Tenant
   McpServer__TenantIdentifier=acme-corp
   McpServer__Permissions__System=None
   ApiSettings__BaseUrl=https://your-backend
   ```

5. **Add the client entry** (see below).
6. **Verify** by asking the assistant to call `get_server_info`. It reports version, isolation level, scope, role permissions and backend mode (`connected` or `offline`) and works without a backend. Compare the result with the intended configuration before handing the setup over.

## Client entries

Claude Desktop (`%APPDATA%\Claude\claude_desktop_config.json`) and Cursor (`.cursor/mcp.json`) use the same `mcpServers` shape:

```json
{
  "mcpServers": {
    "payroll-engine": {
      "command": "dotnet",
      "args": [ "run", "--project", "path/to/Server/PayrollEngine.Mcp.Server.csproj", "--no-launch-profile", "--no-build" ],
      "env": {
        "ApiSettings__BaseUrl": "https://localhost",
        "ApiSettings__Port": "443",
        "McpServer__IsolationLevel": "Tenant",
        "McpServer__TenantIdentifier": "acme-corp"
      }
    }
  }
}
```

Docker — keep stdin open with `-i`:

```bash
docker run --rm -i \
  -e ApiSettings__BaseUrl=https://your-backend \
  -e ApiSettings__Port=443 \
  ghcr.io/payroll-engine/payrollengine.mcp.server
```

## Regulator profile (offline)

The `Regulator` role reads `lex.json` provenance manifests of data regulations from disk and needs no backend. It is `None` by default.

```json
{
  "McpServer": {
    "Permissions": { "HR": "None", "Payroll": "None", "Report": "None", "System": "None", "Regulator": "Read" },
    "Regulator": { "Roots": [ "C:/Workspace/Repos" ], "RepoMask": "Repo.*", "Backend": "None" }
  }
}
```

- `Regulator:Roots` must list at least one existing, fully qualified folder; every path argument of a tool resolves below a root.
- In Docker, mount the workspace read-only (`-v /srv/repos:/workspace/repos:ro`) and list the **container** path in `McpServer__Regulator__Roots`.
- `Regulator:Backend` accepts only `None` or `Read`; any other value stops the start.

## Rules

- Keep the API key out of source control: `apisettings.json` (excluded) or an environment variable — never in the client config that is committed.
- `get_employee_pay_preview` and `execute_payroll_report` need `McpServer:PreviewUserIdentifier`, a user that exists in the target tenant.
- stdout carries the MCP protocol; logging goes to the file sink configured under `Serilog:WriteTo` only.
- The OSS server never writes. Do not promise the user write access (case changes, payrun start) through this server — that goes through the REST API.

## Troubleshooting

| Symptom | Check |
|:---|:---|
| A tool is not offered to the assistant | Its role is `None`, or the tool is not registered at this isolation level (`✗` in the reference matrix) |
| The server ends at start with exit code 1 | Read stderr: missing `TenantIdentifier`/`DivisionName`/`EmployeeIdentifier`, a `Regulator:Roots` folder that does not exist, an invalid `Regulator:Backend` |
| Preview or report calls fail | `PreviewUserIdentifier` missing or not a user of the tenant |
| Backend calls fail although only the Regulator role is wanted | The backend roles are still `Read` by default — set them to `None` |
| Records of other employees are missing | Expected at `Division`/`Employee` isolation: records outside the scope are filtered or denied |
