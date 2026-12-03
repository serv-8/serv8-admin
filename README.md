# Serv8:Admin - Definition & Governance Console

**Website: [serv.sentin8.dev](https://serv.sentin8.dev/)** - the product pages, the design of record per service, and the security model.

## Summary

Serv8:Admin is the console where an operator sets the serv8 vertical's rules:
the service catalogue and its commitments, the timing targets and calendars a
deadline resolves against, the process owners, and the agent-autonomy ladder. It
writes the definition plane (`serv8-catalog`) and the governance plane
(`serv8-agent`) and works no operational record.

## Motivation

The definition plane is where an ITSM system's behaviour is actually set: which
service levels apply, which calendar computes a deadline, which human owns which
process, and how much autonomy an agent has earned. If those edits live in
per-field admin forms scattered across services, nobody can see the definition
as a whole, and a governance gap (an ownerless process) is found by an agent's
failed write rather than by a report. The console exists to make the definition
reviewable and the governance gap visible before it bites.

## Architecture & High-Level Design

```mermaid
graph TD
    subgraph app["Serv8:Admin (Flutter web)"]
        SHELL["AdminShell"]
        CAT["CatalogPage"]
        GOV["GovernancePage"]
        CLIENT["AdminClient"]
    end
    BFF["Sentin8:BFF"]
    CATS["serv8-catalog"]
    AGT["serv8-agent"]
    SHELL --> CAT & GOV --> CLIENT --> BFF
    BFF --> CATS & AGT
```

## Key Traits and Data Structures

- `AdminClient` - catalogue item CRUD, target/calendar reads with wholesale
  target replacement, process owner writes, and binding create/promote/demote/
  suspend.
- Models: `CatalogItem`, `ServiceTarget`, `CalendarDoc`, `Process`,
  `CoverageReport`, `Binding` (with the `ladder` and `canPromote`/`canDemote`).
- `AdminContext` / `AdminScope` - runtime, auth and the typed client.

## Rationale, Trade-offs, and Alternatives

**Why targets are replaced wholesale.** The timing plane is metric × request
type × priority. A partial write leaves a cell undefined, which is a contract
with a hole a ticket could fall through. Replacing the set makes the write
all-or-nothing.

**Why the console refuses to offer a rung it cannot take.** The ladder is
rendered as pips and Promote is only shown below the top rung. The service still
enforces the rule; the console just does not invite a refusal.

**Why governance and not operations.** A definition edit and a ticket triage are
done by different people with different accountability. One app that does both
invites the wrong person into the wrong record.

## Security & Compliance

- Admin scopes only; the console requests the widest scope set of the serv8 apps
  because it writes definitions and governance, and no token is held client-side.
- An owner must resolve to a human identity; the service refuses a machine
  owner, and the coverage report surfaces an unresolvable one.
- No binding may be created above `shadow` at enrollment; promotion is one rung
  and the process owner's decision.

## Run it

```bash
make start   # backend deps up, then the Flutter web dev server on :3200
make test    # widget + client tests
make build   # the web bundle
```
