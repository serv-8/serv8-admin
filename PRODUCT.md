# Serv8:Admin - the definition and governance console

The operator who sets the rules, not the operator who works the queue.

## What it demonstrates

- **The definition plane.** Catalogue items and their lifecycle; the target
  plane (metric × request type × priority) that a commitment resolves against;
  calendars with segments and holidays. A target set is replaced wholesale,
  because a half-written target set is a contract with a hole in it.
- **The governance plane.** Every process has a named human owner, and the
  coverage report proves it. A process with no owner refuses agent bindings, so
  the console surfaces the gap before anyone tries to bind.
- **Autonomy is earned one rung at a time.** The ladder is rendered as pips;
  Promote moves one step, Demote any number down, Suspend blocks every write.
  The service enforces the ladder; the console only refuses to offer a step it
  would reject.

## Who it serves

| Role | What they do |
|---|---|
| Environment administrator | Create and retire catalogue items, set owners |
| Service owner | Define SLAs, targets and calendars |
| Process owner | Promote, demote or suspend the process's agents |

## What it never does

- It never works a ticket, a change or a security case. A definition edit and a
  record triage are different jobs done by different people.
- It never grants an autonomy level directly; promotion is one rung and it is
  the process owner's decision.
- It never holds a token.

## Full documentation

- `DESIGN.md` - the architecture and the BFF contract
- `BUSINESS.md` - the requirements and the governance traceability
- `SECURITY.md` - the platform security model this app inherits
