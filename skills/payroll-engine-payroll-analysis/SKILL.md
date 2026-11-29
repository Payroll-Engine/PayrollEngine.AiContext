---
name: payroll-engine-payroll-analysis
description: Answer questions about payroll data in Payroll Engine with the read-only MCP tools — explain a payslip, compare two pay periods, find who changed employee data and when, show values valid at a point in time, preview a payrun or run a report. Use when the user asks about salaries, wage types, collectors, payrun results, case values or the audit trail of a Payroll Engine tenant.
metadata:
  version: "1.3.1"
---

# Payroll Engine Payroll Analysis

Answers come from the Payroll Engine MCP server, which is read-only. Concepts are in [references/pe-overview.md](references/pe-overview.md); every tool, its role and its isolation behaviour are in [references/mcp-tools.md](references/mcp-tools.md).

## Workflow

1. **Know your scope.** Call `get_server_info` first. Its isolation level, scope and role permissions decide which tools exist and which records you may see. Do not ask for data outside that scope.
2. **Resolve the identifiers.** Find tenant, employee, payroll and payrun names with `list_tenants`, `list_employees` (OData filter, e.g. `lastName eq 'Smith'`), `list_payrolls`, `list_payruns`. Never guess an identifier.
3. **Pick the tool for the question:**

   | Question | Tool |
   |:---|:---|
   | What is on the payslip of one employee for one period? | `get_consolidated_payroll_result` |
   | How do results differ across employees or periods? | `list_payroll_result_values` (filter by employee or payroll, OData) |
   | Which wage types does the payroll calculate? | `list_payroll_wage_types` |
   | What is the current and historical master data? | `list_employee_case_values`, `list_company_case_values` |
   | Who changed what and when? | `list_employee_case_changes`, `list_company_case_changes` |
   | What was valid on a given date? | `get_case_time_values` |
   | Which value does a lookup return for a key or amount? | `get_payroll_lookup_value` (`lookupKey` or `rangeValue`) |
   | What would the payroll look like now, without saving? | `get_employee_pay_preview` |
   | Was the payrun executed, and with which status? | `list_payrun_jobs` |
   | A prepared evaluation | `execute_payroll_report` |

4. **Compare, then explain.** For "why is X different" questions, load both periods, line up wage types and collectors by number and name, and attribute each difference to a cause (a case value change, a one-time value, a new or ended wage type, a retro correction).
5. **Answer with the figures from the tool results.** Name period, wage type number and name, collector and amount. State what you could not determine.

## Reading the data

- **Wage types** are payslip lines; **collectors** aggregate them (e.g. gross, deductions, net). A difference in a collector is explained by the wage types that feed it.
- **Time types** of case values:

  | Time type | Meaning | Typical example |
  |:---|:---|:---|
  | `Timeless` | No time reference | Pension obligation |
  | `Moment` | Assigned to a point in time — affects only the period it falls into | Bonus |
  | `Period` | Valid for a period | Working hours |
  | `CalendarPeriod` | Distributed over the calendar period — prorated on a mid-period change | Monthly wage |

  A one-time `Moment` value explains a drop in the following period; a mid-month `CalendarPeriod` change explains a prorated amount.
- **Two date axes:** `start` is when a value becomes effective in the payroll; `created` is when it was entered and therefore from which evaluation date it is visible. A value entered late for a past period shows up as a retro correction.
- **Point-in-time views with `get_case_time_values`:**
  - *Historical* — `valueDate` = `evaluationDate`: the data exactly as known on that date, without later corrections
  - *Current knowledge* — only `valueDate`: later retro corrections included
  - *Forecast* — a `forecast` name and `evaluationDate` = `valueDate`: planned future values included

## Rules

- **Read-only.** Never claim to change data, start a payrun or correct a value. When the user wants a change, describe the change and point to the REST API or the WebApp.
- **No invented tools or fields.** Use only tool names from the reference. If a needed tool is not registered, say which role is missing instead of working around it.
- **No figures from memory.** Tax rates, contribution rates and thresholds come from the tool results (wage type results, `get_payroll_lookup_value`), never from general knowledge.
- **Respect isolation.** At `Employee` isolation, talk only about that employee. Do not infer or reveal data of other employees from aggregates.
- **Empty results are a finding, not zero.** Check that a payrun job exists for the period and has status `Complete` (`list_payrun_jobs`); the results of a job left in `Draft` or `Abort` are not final. Then check the period, the employee identifier and the scope.
- Answer in the user's language and keep amounts with their currency and precision.
