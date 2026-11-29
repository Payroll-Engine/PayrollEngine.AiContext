# Payroll Engine — Overview

## What is Payroll Engine?

Payroll Engine (PE) is an open-source, regulation-based payroll calculation framework built on .NET. A single engine instance can run regulations for multiple countries simultaneously.

- License: MIT
- Runtime: .NET
- API: REST (OpenAPI / Swagger)
- Website: https://payrollengine.org

## Core Concepts

### Tenant
Top-level isolation unit. Each tenant has its own regulations, employees, payrolls, and data. Multi-tenant deployments share one backend instance.

### Employee
An employee belongs to a tenant and a division. Employee data (salary, address, tax class, etc.) is managed as **case values** — typed, time-aware fields with validity periods.

### Payroll
A payroll defines which regulation layers apply and in which order. Employees are assigned to a payroll via their division.

### Payrun
A payrun is the configuration for recurring payroll execution (monthly, weekly, etc.). A **Payrun Job** is a single execution instance — it calculates wage types and collectors for all assigned employees.

### Wage Type
A single payslip line item. Examples: `BaseSalary`, `IncomeTax`, `SocialSecurity`.

### Collector
Aggregation bucket accumulating wage type results. Examples: `GrossIncome`, `Deductions`, `NetPay`.

## User Roles (MCP Context)

| Role | Description | Primary Tools |
|:-----|:------------|:--------------|
| **Provider** | EOR, Bureau, PEO, HCM vendor integrating via REST API or MCP Server | REST API, MCP Server, WebApp |
| **Automator** | DevOps / integration engineer | `pecmd` CLI, Client SDK, MCP Server |
| **Regulator** | Payroll consultant maintaining data regulations; inspects the provenance manifests (`lex.json`) of statutory values | MCP Server (`Regulator` role, read-only), `pecmd` Lex commands |

## Architecture

```
REST API (PayrollEngine.Backend)
  ├── Payroll Engine Core (calculation)
  ├── Persistence (SQL Server / MySQL)
  └── Scripting Runtime (Roslyn)

WebApp (Blazor)
  └── Provider UI — case entry, payrun execution, reports

MCP Server OSS (Read-Only)
  ├── AI agent read access to payroll data via natural language
  └── Regulator role: provenance manifests of data regulations (file based, no backend)

pecmd CLI
  └── Exchange import, test execution, report export
```

## Case Data Entry

Cases and case fields are defined by the regulations of a payroll. A client discovers and fills them through the REST API, not through the MCP Server:

1. **Available cases** — `GET /api/tenants/{tenantId}/payrolls/{payrollId}/cases/available` with `caseType`, `employeeId` and `userId`
2. **Build** — `POST /api/tenants/{tenantId}/payrolls/{payrollId}/cases/build/{caseName}` returns the case fields with value type, mandatory flag and default values
3. **Submit** — `POST /api/tenants/{tenantId}/payrolls/{payrollId}/cases` with a case change: user, employee, division, case name and values

Case and case field names come from the regulation — discover them, never assume them. Available cases and case building accept an optional `clusterSetName` that restricts the result to a cluster set defined in the payroll.

## MCP Server Access Control

The MCP Server exposes tools filtered by two independent dimensions:

| Dimension | Controls |
|:----------|:---------|
| **Isolation Level** | Which records are accessible (`MultiTenant` / `Tenant` / `Division` / `Employee`) |
| **Permission** | Which tools are registered (`Read` / `Write` / `None`) per role |

The `Regulator` role is file based: its tools read only below the configured workspace roots and need no backend connection. Its permission defaults to `None`.

See `05-mcp-tools.md` for the full tool inventory, permission matrix, and isolation level behaviour.
