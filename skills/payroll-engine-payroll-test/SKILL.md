---
name: payroll-engine-payroll-test
description: Write, review and debug Payroll Engine payroll tests — employee payrun tests (.et.json/.et.yaml), payrun tests (.pt.json) and case tests (.ct.json) with case data, payrun job invocations and expected wage type and collector results. Use when the user creates a payroll test, a test fails with wrong or missing values, an import reports a duplicate entry, or test data dates need to be set.
metadata:
  version: "1.3.1"
---

# Payroll Engine Payroll Tests

A payroll test is an Exchange file that sets up case data, runs payrun jobs and declares the expected results. The console compares actual and expected values.

## Test kinds

| Test | Scope | File | Command |
|:---|:---|:---|:---|
| Case test | Case availability, build, input validation | `.ct.json` | `CaseTest` |
| Payrun test | Payrun of a tenant that exists only during the test | `.pt.json` | `PayrunTest` |
| Employee test | Payrun on a temporary copy of an employee | `.et.json` | `PayrunEmployeeTest` |
| Employee preview test | Payrun via preview, nothing persisted | `.et.json` | `PayrunEmployeePreviewTest` |
| Report test | Report build and execution | `.rt.json` | `ReportTest` |

## Workflow

1. **Derive the expected values first** — from the rule, the input values and a hand calculation. Never copy a value from an engine result into the expectation: the test would then confirm whatever the engine computes.
2. **Design complementary pairs** — one scenario triggers the condition, the other does not, so every branch runs.
3. **Write the test file** (structure below), anchored in the past with `createdObjectDate`.
4. **Assert collectors as well as wage types**; for retro scenarios assert the recalculated values of the earlier periods.
5. **Run it** with the console command of the test kind (see the `payroll-engine-pecmd` skill).

## Employee test structure

```yaml
# yaml-language-server: $schema=PayrollEngine.Exchange.schema.json
createdObjectDate: "2025-01-01T00:00:00.0Z"
tenants:
- identifier: AcmeTenant
  payrolls:
  - name: AcmePayroll
    cases:
    - userIdentifier: hr.user@acme.test
      employeeIdentifier: test.employee@acme.test
      divisionName: AcmeDivision
      case:
        caseName: Salary
        values:
        - caseFieldName: Salary
          value: "5000"
          start: 2025-01-01T00:00:00Z
          created: 2024-12-15T00:00:00Z
    updateMode: NoUpdate
  payrunJobInvocations:
  - name: AcmePayrunJob.Jan25
    payrunName: AcmePayrun
    userIdentifier: hr.user@acme.test
    jobStatus: Complete
    periodStart: 2025-01-01T00:00:00Z
    evaluationDate: 2025-02-01T00:00:00Z
    employeeIdentifiers:
    - test.employee@acme.test
  payrollResults:
  - payrunJobName: AcmePayrunJob.Jan25
    employeeIdentifier: test.employee@acme.test
    wageTypeResults:
    - wageTypeNumber: 100
      value: 5000
    collectorResults:
    - collectorName: Income
      value: 5000
    - collectorName: Deduction
updateMode: NoUpdate
```

- **Case data** — case changes with a user, the employee and the division
- **Payrun job invocations** — one per period; `jobStatus: Complete` completes the job; `evaluationDate` lies after the period end
- **Expected results** — `payrollResults` at tenant level, linked to the invocation by `payrunJobName`; an entry without `value` expects 0
- `updateMode: NoUpdate` lets the test reference an existing tenant and payroll without overwriting their definitions

## Dates — the most common cause of failing tests

| Field | Controls |
|:---|:---|
| `start` | From when the value is effective in the payroll calculation |
| `created` | When the value was entered — from which evaluation date it is visible |
| `createdObjectDate` (root) | `created` of every imported object without its own `created` |

- An object created **after** the evaluation date is invisible to the payrun. Without `createdObjectDate` the import uses today, and a test of a past period finds nothing.
- Case values are visible when `created < evaluationDate` (strict); wage types and lookups when `created <= evaluationDate`. A case value with `created` equal to the evaluation date is **not** visible.
- A change during a period gets its own explicit `created` after the period start and before the evaluation date.
- `end` of `Period` and `CalendarPeriod` values is inclusive: end a value on the last day of the month, not on the successor's `start`.
- For overlapping open-ended `CalendarPeriod` values, the latest `created` wins; on equal `created`, the latest `start`.

## Debugging

| Symptom | Likely cause |
|:---|:---|
| Import fails with *Duplicate entry* | Two changes of the same case field with the same `created` — give the later change its own `created`; do not move `start` or `createdObjectDate` |
| A wage type returns 0 or no result | Case value not visible (`created` ≥ evaluation date, missing `createdObjectDate`), or the value is not valid in the period |
| A prorated amount where a full month was expected | `CalendarPeriod` value with `end` on the first day of the next month (inclusive end) |
| A later salary does not win | A value with a later `created` overrides one with a later `start` |
| Preview test finds no prior-period results | Preview invocations do not persist — use `PayrunEmployeeTest` for multi-period tests |
| Preview test returns HTTP 422 | A retro calculation was triggered during the preview invocation |

Inspect a failing test with the read-only MCP tools (`get_consolidated_payroll_result`, `list_payrun_jobs`, `get_case_time_values`) before changing expected values — see the `payroll-engine-payroll-analysis` skill.

## Case test

```yaml
testName: Test.Salary
tenantIdentifier: AcmeTenant
userIdentifier: hr.user@acme.test
employeeIdentifier: test.employee@acme.test
payrollName: AcmePayroll
validateTests:
- testName: Salary.BelowMinimum
  input:
    userIdentifier: hr.user@acme.test
    employeeIdentifier: test.employee@acme.test
    divisionName: AcmeDivision
    case:
      caseName: Salary
      values:
      - caseFieldName: Salary
        value: "499"
        start: 2025-02-01T00:00:00.0Z
        created: 2025-02-15T00:00:00.0Z
  output:
    issues:
    - caseFieldName: Salary
      issueType: CaseInvalid
      number: 400
```

Test every validation in pairs: one input that is rejected, one at the boundary that is accepted.
