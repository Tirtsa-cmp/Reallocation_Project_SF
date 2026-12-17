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
 
## Overview
 
In clienteling, each client is assigned to a sales associate (SA), who is responsible for that client. A **reallocation** is the transfer of a client from one SA to another in the system.
 
The app has two modes:
 
- **Single client reallocation:** pick SAs, see their clients, choose the clients to move and the new SA.
- **Mass reallocation (bonus):** work on segments instead of client names, and choose how many clients each SA receives.
 
## Features
 
### Single client reallocation
 
- [ ] Scope selection: country > store > SA (multiple selection)
- [ ] Client search result table, 50 rows at a time with infinite scroll
- [ ] Filters: name or client id, country, main store, segment, exclude clients reallocated in the last 3 days
- [ ] New SA panel with one card per SA and a clients-by-segment donut
- [ ] Select all clients, including those not yet loaded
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
- The header checkbox selects **all** matching clients: the server runs the query again.
- The Save button is available only once clients **and** a new SA are selected.
- Segments: Super Elite, Elite, VVIC, VIC, VGC, GC, Prospect, Inactive.
- Project decision: a **top client** is a client whose segment is Elite or Super Elite.
- Mass mode, as shown in the demo video:
  - the total of each segment column never changes;
  - an edited cell is locked;
  - the other cells share the remainder equally;
  - an entry that breaks the column total is refused.
 
## Data model
 
Diagram and details: [docs/data-model.md](docs/data-model.md).
 
| Object | Purpose |
| --- | --- |
| `Account` (Person Account) | The client, with `Segment__c`, `Main_Store__c`, `Main_SA__c` |
| `Store__c` | A store, with zone, country and a unique store code |
| `User__c` | A sales associate (stands in for real users, see decisions) |
| `Reallocation_Request__c` | History of one client transfer, with its status |
 
## Architecture
 
**Planned Lightning Web Components** (from the project brief):
 
| Component | Role |
| --- | --- |
| `headerCard` | Reusable header |
| `multiselect` | Searchable multiple selection |
| `modal` | Confirmation dialog |
| `saCard` | One SA with client count |
 
**Apex classes**, each with one role:
 
| Class | Role |
| --- | --- |
| `ReallocationSelector` | All SOQL queries, run in user mode |
| `ReallocationService` | Business logic: turns records into options for the multiselect |
| `ReallocationController` | Methods called by the components (to do) |
 
TODO: complete with the final component tree and how the components interact.
 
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
sf org login web --alias <org-alias>
sf project deploy start --target-org <org-alias>
sf org open --target-org <org-alias>
```
 
### Demo data
 
The script creates 49 stores in 33 countries, 200 sales associates and 500 clients. It is re-runnable: it deletes the previous demo data first.
 
```bash
sf apex run --file scripts/apex/createTestData.apex --target-org <org-alias>
```
 
TODO: permission set assignment, how to open the app.
 
## Tests
 
```bash
sf apex run test --test-level RunLocalTests --result-format human --code-coverage --wait 10 --target-org 
```
 
Current coverage: 100% (org wide).
 
Test classes: `ReallocationSelectorTest`, `ReallocationServiceTest`,`ReallocationControllerTest`.
 
TODO: Jest tests if added.
 
## Project structure
 
```
force-app/main/default/   Salesforce metadata (objects, classes, components)
scripts/apex/             Demo data script
docs/                     Documentation and diagrams
```
 
## Decisions and open questions
 
**Decisions**
 
| Decision | Reason |
| --- | --- |
| Clients are Person Accounts | Project brief and kick-off notes |
| SAs are `User__c` records | Too few user licenses in the org |
| `Store_Code__c` on `User__c` is a formula | Avoids a duplicated value next to the store lookup |
| Store naming (`Store`, not `Boutique`) | Project naming convention |
| Chinese-speaking filter not built | Not useful for this project |
| Apex split into Controller, Service and Selector | One role per class, easier to test and to explain |
| Queries run in user mode (`WITH USER_MODE`) | Salesforce best practice: permissions are enforced |
| Demo data created with an Apex script | Links between stores, SAs and clients are set in memory, and the script can be re-run |
 
**Open questions**
 
- Which client identifier to show and search, now that `External Id` is removed?
- Should the VGC+ segment be added?
- Should the nationality and spend columns be built?
 
## Progress
 
- [x] Data model created in the org
- [x] Person Accounts enabled
- [x] Data model in Git
- [x] Demo data script
- [x] `ReallocationSelector` and `ReallocationService`, with tests
- [x] `ReallocationController`, with tests
- [ ] Scope selection screen
- [ ] Single reallocation
- [ ] Tests
- [ ] Mass reallocation (bonus)
 
## Author
 
Tirtsa
 
Do not commit real client data.
 