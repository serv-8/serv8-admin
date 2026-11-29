# Serv8:Admin - Business Requirements & Functionality

> Audience: environment administrators, service owners, and process owners.

## 1. Business Purpose

- Make the service definition reviewable in one place: catalogue items, their
  lifecycle and owners, and the targets a commitment resolves against.
- Make the governance gap visible before it bites: every process's human owner,
  and whether that owner resolves.
- Make autonomy an earned, auditable ladder rather than a switch.

## 2. Scope

**In scope:** catalogue item create/retire; target-set and calendar reads;
process owner assignment; the owner-coverage report; agent binding
create/promote/demote/suspend.

**Out of scope:** any operational record (tickets, changes, cases); approving a
gate (Serv8:Approvals).

## 3. Users and What They Need

| Role | Need | Console capability |
|---|---|---|
| Environment administrator | Maintain the catalogue | Create/retire items |
| Service owner | Define commitments and targets | Target plane, calendar view |
| Process owner | Own a process, govern its agents | Owner assignment, ladder controls |
| Auditor | Prove every process has a resolvable owner | Coverage report |

## 4. Functional Requirements

| ID | Requirement |
|---|---|
| BR-ADMIN-01 | The catalogue lists items with lifecycle and owner group; an item can be created and retired. |
| BR-ADMIN-02 | A service-level target set is replaced wholesale, never patched cell by cell. |
| BR-ADMIN-03 | Every process shows its owner and whether one is set; an ownerless process is flagged. |
| BR-ADMIN-04 | The coverage report shows owned/unowned, without-backup, and whether identities resolve. |
| BR-ADMIN-05 | A binding's autonomy is shown as a four-rung ladder; Promote is offered only below the top rung. |
| BR-ADMIN-06 | A binding can be suspended, which blocks every write until reinstated. |
| BR-ADMIN-07 | A refused write names the admin scope that would allow it. |

## 5. Non-Functional Requirements

| ID | Requirement |
|---|---|
| NFR-ADMIN-01 | Bootstrap fails closed on an unknown host. |
| NFR-ADMIN-02 | No client-held token. |
| NFR-ADMIN-03 | Widget and client tests cover the fail-closed path and the governance contracts. |

## 6. Traceability

| Requirement | FitSM process / serv8 service |
|---|---|
| BR-ADMIN-01..02 | SPM, SLM / `serv8-catalog` |
| BR-ADMIN-03..06 | Governance (BR-GOV-01/03/05) / `serv8-agent` |
| BR-ADMIN-07 | Cross-cutting (Shield) |

## 7. Success Criteria

| KPI | Target |
|---|---|
| Processes with a resolvable human owner | 100 percent before any binding is enabled |
| Bindings created above shadow at enrollment | zero |
| Autonomy changes that skip a rung | zero |
