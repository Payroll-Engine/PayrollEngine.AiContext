# AI Context — Test Scenarios

Practical scenarios for verifying that the AI context package works correctly.
Scenarios 1 and 2 can be run independently using a Claude.ai Project; scenario 3 needs an AI coding agent with skill support.

---

## Scenario 1 — Provider: Payslip Assistant

**Role:** Provider (payroll specialist)

**Setup — API system prompt:**
```
prompts/provider.md
context/05-mcp-tools.md
```

**MCP Server configuration:**
```json
{
  "McpServer": {
    "IsolationLevel": "Tenant",
    "TenantIdentifier": "acme-corp",
    "Permissions": {
      "HR":      "Read",
      "Payroll": "Read",
      "Report":  "None",
      "System":  "None"
    }
  }
}
```

**Test prompt:**
```
Why is the salary of mario.nunez@acme.com lower in March than in February?
```

**Expected agent behaviour:**
1. Calls `get_consolidated_payroll_result` for February
2. Calls `get_consolidated_payroll_result` for March
3. Compares wage type results between the two periods
4. Explains the difference in plain language, e.g.: *"In March the performance bonus from February was not paid again — it is a one-time Moment value. This accounts for the difference of 1,200."*

**What to verify:**

| Check | Expected |
|:------|:---------|
| Agent uses `get_consolidated_payroll_result`, not a hallucinated tool | ✓ |
| Agent correctly identifies Moment as one-time | ✓ |
| Explanation is in the user's language | ✓ |
| No payroll data from other tenants returned (Tenant isolation) | ✓ |

The payroll tools are not registered at `Employee` isolation (see the Role × Isolation Level matrix in `05-mcp-tools.md`); an employee self-service setup can answer questions about case values and their history, not about payroll results.

**Note:** This scenario uses only read operations. The OSS MCP Server is read-only.

---

## Scenario 2 — Automator: CI/CD Debugging

**Role:** Automator

**Setup — system prompt:**
```
prompts/automator.md
context/01-pe-overview.md
```

**Test input — CI pipeline failure log:**
```
Test failed: EmployeeTest 'Test.et.json'
  WageType 210 expected: 450.00, actual: 0.00
```

**Test prompt:**
```
What could cause WageType 210 to return 0 instead of 450 in an employee payroll test?
```

**Expected response:**
Claude identifies the most likely causes based on PE knowledge:
- An upstream wage type or collector that feeds wage type 210 returned no value
- The case value is missing for the test period (case data not imported)
- The case value is not visible at the evaluation date (`created` not before the evaluation date, missing `createdObjectDate`)

And suggests concrete `pecmd` debug commands:
```powershell
pecmd PayrollImport Payroll.Values.json      # re-import case values
pecmd PayrunEmployeeTest Test.et.json        # re-run test
```

**What to verify:**

| Check | Expected |
|:------|:---------|
| Mentions the visibility of case values at the evaluation date | ✓ |
| Suggests `pecmd` commands, not generic .NET debugging | ✓ |
| Does not invent non-existent PE configuration options | ✓ |

**Note:** No MCP Server involved. Claude analyses log output and provides diagnosis based on PE domain knowledge from the context files.

---

## Scenario 3 — Agent Skill: MCP Server Setup

**Role:** Provider

**Setup — AI coding agent:**
```
skills/payroll-engine-mcp-setup/   copied into the skill folder of the agent
```

**Test prompt:**
```
Set up the Payroll Engine MCP server so that employees of acme-corp can ask about their own master data and its change history.
```

**Expected agent behaviour:**
1. Loads the `payroll-engine-mcp-setup` skill without being told to
2. Chooses `IsolationLevel: Employee` with `TenantIdentifier` and `EmployeeIdentifier`
3. Grants `HR: Read` and sets `Payroll`, `Report` and `System` to `None` — these roles are not available at `Employee` isolation
4. Writes the client entry with environment variables and keeps the API key out of the committed configuration
5. Tells the user to verify the setup with `get_server_info`

**What to verify:**

| Check | Expected |
|:------|:---------|
| Skill is loaded from its description | ✓ |
| Isolation level and permissions match the role × isolation matrix | ✓ |
| No write access promised through the MCP Server | ✓ |
| Verification with `get_server_info` | ✓ |

---

## Common Verification Criteria

Across all scenarios, the context is working correctly when Claude:

- Uses **PascalCase** for all payroll object names without being reminded
- Applies the correct **time types** (`Moment`, `CalendarPeriod`, `Period`, `Timeless`) without guessing
- Uses **real MCP tool names** from `05-mcp-tools.md` (e.g. `get_consolidated_payroll_result`)
- Knows that the **OSS MCP Server is read-only** and does not suggest write operations via MCP
- Applies **`createdObjectDate`** in generated Exchange test files without being asked
