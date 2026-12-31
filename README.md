# Staff Leaver Automation

Removing access for staff who have left, using Microsoft Entra ID, PowerShell and Microsoft Graph.

## Problem
Small businesses often remove staff access by hand, so people who have left can keep getting into accounts. A [Proton survey of UK SMBs](https://www.itsecurityguru.org/2026/01/23/more-than-half-of-former-uk-employees-still-have-access-to-company-spreadsheets-study-finds/) reported this as a common gap.

Gyms and dental practices with regular staff turnover are my target example. I have not yet confirmed the problem with one.

## Status
Preview mode is tested. Making changes (disable, sign out, remove groups, log) is the next step.

## How it works

```mermaid
flowchart LR
    A[staff.csv] --> B[PowerShell script]
    B --> C{Leave date reached?}
    C -- No --> D[No action]
    C -- Yes --> E[Look up user in Entra ID]
    E --> F[Report: would disable]
```

## Prerequisites
- Windows PowerShell 5.1
- The `Microsoft.Graph.Authentication` module
- A Microsoft Entra ID tenant and permission to read users

## Setup and run

```powershell
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
Set-ExecutionPolicy -Scope Process RemoteSigned
.\Preview-Leavers.ps1 -Domain <tenant>.onmicrosoft.com
```

## Test cases

| User | Leave date | Expected | Result on 31 Dec 2026 |
|---|---|---|---|
| achen | 30 Dec 2026 | Would disable | Passed |
| jpatel | None | No action | Passed |
| mokafor | 31 Jan 2027 | No action | Passed |

![Preview results](01-preview.png)

## Decisions
- **Preview before changing anything**, so mistakes show up safely.
- **CSV as the staff list**, because a small business can edit it without technical skills.
- **Usernames without the domain**, to keep the tenant name out of the repo.
- **Signed-in account is skipped**, so I cannot lock myself out.

## Limitations
- Only covers accounts in Entra ID, not shared passwords or separate apps.
- Run by hand for now.
- Relies on the staff list being up to date.

## Roadmap
1. Disable accounts, revoke sessions, remove groups and log changes
2. Run daily in Azure Automation
3. Deploy with Terraform and GitHub Actions
4. Add new starters

All users and data are fictitious.
