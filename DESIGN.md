# Serv8:Admin - Detailed Design Document

## 1. Scope & Context

**Owned by the console:** the definition-plane UX (catalogue, targets, calendars)
and the governance-plane UX (owners, coverage, autonomy ladder), the client
contract layer (`lib/models.dart`), and the BFF call surface
(`lib/admin_client.dart`).

**Explicitly NOT owned:**

| Concern | Owner |
|---|---|
| Catalogue item lifecycle, target resolution, calendar arithmetic | `serv8-catalog` |
| Owner validity, autonomy ladder enforcement, binding rules | `serv8-agent` |
| Gate decisions | `serv8-agent` + Serv8:Approvals |
| Token custody, proxy | Sentin8:BFF |

## 2. Runtime Architecture

```mermaid
graph TD
    RC["fetchRuntimeContext"] --> AUTH["BffAuthProvider.init"] --> CTX["AdminContext"]
    CTX --> SHELL["AdminShell"]
    SHELL --> CAT["CatalogPage"] & GOV["GovernancePage"]
    CAT & GOV --> CLIENT["AdminClient"] --> TRANS["BffTransport"]
    TRANS -->|"/proxy/{service}/v1/..."| BFF["Sentin8:BFF"]
```

## 3. Data Model

The console owns no tables. It reads definitions and governance records and
writes them back through the owning service; nothing is cached, so a definition
change made here is the definition the desk and the ticket service see next.

## 4. API Surface

| Method | Proxy path | Purpose |
|---|---|---|
| GET/POST | `/proxy/catalog/v1/items` | catalogue |
| POST | `/proxy/catalog/v1/items/{id}/retire` | retire |
| GET/PUT | `/proxy/catalog/v1/service-levels/{id}/targets` | target plane |
| GET | `/proxy/catalog/v1/service-levels/{id}/calendar` | calendar |
| GET | `/proxy/agent/v1/processes` | processes |
| PUT | `/proxy/agent/v1/processes/{id}/owner` | set owner |
| GET | `/proxy/agent/v1/owners/coverage` | coverage report |
| GET/POST | `/proxy/agent/v1/bindings` | bindings |
| POST | `/proxy/agent/v1/bindings/{id}/{promote,demote,suspend}` | ladder |

## 5. Cross-Cutting Concerns

- **Authentication.** Cookie-only on the browser; CSRF rides mutations.
- **Platform seam.** Sign-in redirect via `web_redirect.dart` (conditional
  import) so widget tests run on the VM.
- **Errors.** `AdminApiException` names the admin scope on a 403.

## 6. Failure Modes & Recovery

| Failure | Behaviour |
|---|---|
| Unknown instance host | Fail-closed scaffold |
| Owner does not resolve | Coverage shows `identity_reachable=false`; binding creation is refused |
| Retire with references | The service refuses; the console shows the refusal |
| Promote at the ceiling | The button is not offered |

## 7. Concurrency & Performance Model

Governance reads three resources (processes, coverage, bindings) in parallel,
each its own `AsyncView`. A mutation refreshes the page's futures, so the ladder
and the coverage report always agree after a write.

## 8. Invariants

1. A target set is replaced wholesale.
2. The ladder moves one rung up and any number down.
3. An owner is a human identity.
4. No client-held token.
5. Bootstrap fails closed.

## 9. Testing Strategy

- **Widget:** fail-closed scaffold.
- **Client:** promote is one POST; targets are a `PUT` replacement; coverage
  decodes; the ladder's `canPromote`/`canDemote` are unit tested.

## 10. Open Questions

- **Definition import/export.** The catalogue service exposes a portable
  document export/import (`S8-V-12`); wiring it into the console is a later
  story.
- **Policy-set editing.** The Shield admin API is shared and available; the
  console does not yet surface it.
