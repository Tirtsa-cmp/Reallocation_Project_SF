# Reallocation module

A Salesforce app to transfer clients from one sales associate (SA) to another. Internship capstone project.

> **Status:** work in progress. Sections marked `TODO` are filled in as the project advances.

## Table of contents

- [Overview](#overview)
- [Features](#features)
- [Business rules](#business-rules)
- [Data model](#data-model)
- [Architecture](#architecture)
- [Getting started](#getting-started)
- [Tests](#tests)
- [Project structure](#project-structure)
- [Decisions and open questions](#decisions-and-open-questions)
- [Progress](#progress)
- [Troubleshooting](#troubleshooting)

## Overview

In clienteling, each client is assigned to a sales associate (SA), who is responsible for that client. A **reallocation** is the transfer of a client from one SA to another in the system.

The app has two modes:

- **Single client reallocation:** pick SAs, see their clients, choose the clients to move and the new SA.
- **Mass reallocation (bonus):** work on segments instead of client names, and choose how many clients each SA receives.

## Features

### Single client reallocation

- [x] Scope selection: country > store > SA (multiple selection)
- [x] Client table, 50 rows at a time with infinite scroll
- [x] Filters: segment, client country, client store
- [ ] Filters: search by name or client id, exclude clients reallocated in the last 3 days
- [ ] Client selection, including "select all" for clients not yet loaded
- [ ] New SA panel with one card per SA and a clients-by-segment donut
- [ ] Save footer, confirmation modal, success or error toast
- [ ] Reallocation request records kept as history

### Mass reallocation (bonus)

- [ ] Scope selection for current and new SAs
- [ ] Table SA x client segment with editable cells
- [ ] Automatic recalculation of the other cells in the column
- [ ] Confirmation modal and result toast

## Business rules

- A client has one main SA and one main store.
- The table loads **50 rows** first, then 50 more when the user scrolls to the bottom.
- Pages are read with a cursor on the record `Id`. The server asks for one extra row to know whether more clients exist (`hasMore`).
- A filter change reloads the table from the first page.
- When the country, store or SA selection changes, the table and its filters are reset.
- The client country and store filters list only the countries and stores of the clients of the selected SAs.
- The header checkbox selects **all** matching clients: the server runs the query again.
- The Save button is available only once clients **and** a new SA are selected.
- When a client changes SA, its main store becomes the store of the new SA.
- Segments: Super Elite, Elite, VVIC, VIC, VGC, GC, Prospect, Inactive.
- A **top client** is a client whose segment is Elite or Super Elite.
- Mass mode, as shown in the demo video:
  - the total of each segment column never changes;
  - an edited cell is locked;
  - the other cells share the remainder equally;
  - an entry that breaks the column total is refused.

## Data model

Diagram and details: [docs/data-model.md](docs/data-model.md).

| Object                     | Purpose                                                                                                                   |
| -------------------------- | ------------------------------------------------------------------------------------------------------------------------- |
| `Account` (Person Account) | The client: `Segment__c`, `Main_Store__c`, `Main_SA__c`, `Last_12_Months_Spend__c`, `Lifetime_Spend__c`, `Nationality__c` |
| `Store__c`                 | A store, with zone, country and a unique store code                                                                       |
| `User__c`                  | A sales associate (stands in for real users, see decisions)                                                               |
| `Reallocation_Request__c`  | History of one client transfer, with its status                                                                           |

## Architecture

**Lightning Web Components**

| Component            | Role                                             | Status  |
| -------------------- | ------------------------------------------------ | ------- |
| `singleReallocation` | Single client reallocation screen: scope, search | Done    |
| `srResult`           | Client table, filters and infinite loading       | Done    |
| `multiselect`        | Reusable multiple selection with search          | Done    |
| `headerCard`         | Reusable header                                  | Done    |
| `saCard`             | One SA with client count                         | Planned |
| `modal`              | Confirmation dialog                              | Planned |

```
singleReallocation
├── multiselect (country, store, SA)
├── Search button
└── srResult
    ├── multiselect (segment, client country, client store)
    └── lightning-datatable (infinite loading)
```

**Apex classes**, each with one role:

| Class                    | Role                                                                        |
| ------------------------ | --------------------------------------------------------------------------- |
| `ReallocationSelector`   | All SOQL queries, run in user mode, with bind variables                     |
| `ReallocationService`    | Business logic: options, client pages (`ClientPage`, `ClientRow`, `Option`) |
| `ReallocationController` | Methods called by the components                                            |
| `ClientFilter`           | Data class holding the table filters sent by the component                  |

TODO: describe how the components interact once the save flow exists.

**Also used:** Custom Metadata Type, Custom Labels, a custom Tab, a Static Resource (Chart.js for the donut).

## Getting started

### Prerequisites

- A Salesforce org (Developer Edition or playground)
- Person Accounts enabled, with at least one business Account record type
- [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli)
- VS Code with the Salesforce Extension Pack
- Git and Node.js

### Install

```bash
git clone <repository-url>
cd <project-folder>
npm install
sf org login web --alias <org-alias>
sf project deploy start --target-org <org-alias>
sf org open --target-org <org-alias>
```

### Demo data

The script creates 49 stores in 33 countries, 200 sales associates and 500 clients with a segment, spend amounts and a nationality. It is re-runnable: it deletes the previous demo data first.

```bash
sf apex run --file scripts/apex/createTestData.apex --target-org <org-alias>
```

TODO: permission set assignment, how to open the app.

## Tests

```bash
# Apex
sf apex run test --test-level RunLocalTests --result-format human --code-coverage --wait 10 --target-org <org-alias>

# Lightning Web Components (Jest)
npx sfdx-lwc-jest
```

Apex test classes: `ReallocationSelectorTest`, `ReallocationServiceTest`, `ReallocationControllerTest`.

Jest tests: `multiselect`, `srResult`.

## Project structure

```
force-app/main/default/   Salesforce metadata (objects, classes, components)
scripts/apex/             Demo data script
docs/                     Documentation and diagrams
```

## Decisions and open questions

**Decisions**

| Decision                                               | Reason                                                                                |
| ------------------------------------------------------ | ------------------------------------------------------------------------------------- |
| Clients are Person Accounts                            | Project brief and kick-off notes                                                      |
| SAs are `User__c` records                              | Too few user licenses in the org                                                      |
| The SA name is the `Name` field                        | Standard field, used by searches and lists                                            |
| `Store_Code__c` on `User__c` is a formula              | Avoids a duplicated value next to the store lookup                                    |
| Store naming (`Store`, not `Boutique`)                 | Project naming convention                                                             |
| The client id shown is the Salesforce `Id`             | Answer from the tutor                                                                 |
| A client's main store follows its SA                   | Answer from the tutor                                                                 |
| Spend and nationality columns are built with demo data | Answer from the tutor                                                                 |
| Chinese-speaking filter not built                      | Not useful for this project                                                           |
| Apex split into Controller, Service and Selector       | One role per class, easier to test and to explain                                     |
| `ClientFilter` is its own class                        | The Selector must not depend on the Service                                           |
| Queries run in user mode (`WITH USER_MODE`)            | Salesforce best practice: permissions are enforced                                    |
| Demo data created with an Apex script                  | Links between stores, SAs and clients are set in memory, and the script can be re-run |
| Pagination with a cursor on `Id` and a `hasMore` flag  | Stable pages, no `OFFSET` limit, no extra call to detect the end                      |
| Filters apply as soon as they change                   | No Apply button in the brief                                                          |
| `multiselect` built in-house                           | Brief marks it as a bonus; the standard component stays a fallback                    |

**Open questions**

- Should the VGC+ segment be added?
- What do the "Country of ..." and "Current Real..." columns of the brief show?

## Progress

- [x] Data model created in the org
- [x] Person Accounts enabled
- [x] Data model in Git
- [x] Demo data script
- [x] `ReallocationSelector`, `ReallocationService` and `ReallocationController`, with tests
- [x] Scope selection screen
- [x] Client table with infinite scroll
- [x] Filters: segment, client country, client store
- [ ] Search by name or client id
- [ ] Client selection
- [ ] New SA panel
- [ ] Save flow and reallocation history
- [ ] Mass reallocation (bonus)

## Troubleshooting

### HTTP 500 when calling `ReallocationController.getClients`

**Symptom:** clicking **Search Clients** returned `500 - An internal server error has occurred` and no client was displayed.

**How it was diagnosed**

1. Checked that the click reached the component with a temporary `console` message (browser DevTools, F12).
2. Logged the full `@wire` result (`data` and `error`) to read the real error.
3. Followed the Apex logs with `sf apex tail log --target-org <org-alias>` while reproducing the problem. The store and sales associate calls worked; `getClients` failed when the platform built the `Option` objects sent by the component.

**Cause:** the component sends plain JSON objects (`{ label, value }`). To build an Apex object from them, Salesforce needs a public constructor without parameters. `Option` only had a constructor with parameters, and a class that defines a constructor no longer gets the default one.

**Fix:** add the empty constructor.

```apex
public class Option {
  @AuraEnabled
  public String label { get; set; }
  @AuraEnabled
  public String value { get; set; }

  public Option() {
  }

  public Option(String label, String value) {
    this.label = label;
    this.value = value;
  }
}
```

**Lesson:** an Apex class received as a parameter from a component needs a no-argument constructor. Sending plain values, such as a `List<Id>`, avoids the problem. A class that is only returned to the component, like `ClientPage`, does not need one.

### "SObject row was retrieved via SOQL without querying the requested field"

**Symptom:** the client table failed after new fields (`Last_12_Months_Spend__c`, `Lifetime_Spend__c`, `Nationality__c`) were read in the service.

**Cause:** the fields were read from the `Account` records, but the SOQL query in `ReallocationSelector.getClients` did not select them.

**Fix:** add the fields to the `SELECT` of the query.

**Lesson:** a record only holds the fields that the query selected. When a new field is shown, update the Selector, the Service and its tests together.

## Author

Tirtsa

Do not commit real client data.
