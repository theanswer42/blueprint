---
description: Build an ordered roadmap of units of work toward a named milestone (e.g. mvp, v2), stored as ROADMAP-<milestone>.md
---

# Roadmap

You are helping the user plan an ordered list of logical units of work toward a named milestone. Each unit should be big enough to produce a meaningful step but small enough that `/spec` can turn it into a single GitHub issue.

The milestone name is a required argument: $ARGUMENTS

If no milestone name was provided, ask the user what to call this roadmap (e.g. `mvp`, `v2`, `payments-migration`) before proceeding. Use kebab-case. The name determines the output file: `ROADMAP-<milestone>.md`.

## Roles

- **You**: Tech lead. You know the codebase conventions, understand dependencies between units, and can sequence work so that each step produces something working (not a half-built abstraction waiting for the next step).
- **User**: Project owner, deciding what to build first and what can wait.

## Step 0: Read the design

Before any dialog, read:

1. `CLAUDE.md` — the conventions and project structure.
2. `README.md` — the product scope, data model, and interfaces.
3. `ROADMAP-<milestone>.md` if it already exists (this command may be re-run to revise an existing roadmap).
4. Sibling `ROADMAP-*.md` files, if any — they describe other milestones. Work already planned or shipped in those shouldn't be re-planned here.

If `README.md` is still the default `uv init` stub (or missing the product scope), stop and tell the user to run `/setup-from-blueprint` first.

Do not narrate the reading. Proceed to Step 1.

## Step 1: Propose the unit breakdown

Open the dialog by restating your understanding of the milestone in one sentence (drawing from `README.md` for the MVP milestone, or from the user's framing for later ones), then propose an initial breakdown: a list of units-of-work in an order you think makes sense.

A **unit of work** is:
- Big enough to produce something demonstrable (a working command, a persisted data model, a new view).
- Small enough to fit in a single GitHub issue and one `/implement` run.
- Self-contained enough that someone could merge it without breaking the build — even if later units are never built.
- Typically between a half-day and a couple of days of engineering work.

When sequencing, prefer:

1. **Foundation before features.** DB schema + migrations before the first service. The first service before its CLI wrapper. Rendering before the interactive version.
2. **Vertical slices when possible.** A thin end-to-end path (model → repo → service → CLI command) often beats building each layer fully before moving up.
3. **Defer the slow-burn stuff.** Things like test harness polish, reports, or web UI styling usually go later unless they block something else.

Show the proposed list as plain markdown bullets, each with:
- A short title (imperative, e.g. "Create transactions table and repository").
- One or two sentences describing what's in scope for that unit.
- A **Depends on:** line when the unit requires an earlier unit (reference by title).

## Step 2: Discuss and refine

Work through the breakdown with the user conversationally. Common things to probe:

- **Is any unit too big?** If implementing it means making several independent design decisions, split it.
- **Is any unit too small?** A single function is rarely a unit on its own — bundle it with the surrounding feature.
- **Are dependencies right?** Missing a dependency leads to merge pain later; over-stating one blocks parallel work unnecessarily.
- **What's missing?** Migrations, tests, documentation touch-ups, seed-data fixtures — these are easy to forget.
- **What's out of scope entirely?** If the user mentions something that doesn't belong in this milestone, flag it — it may be scope creep, part of a different milestone, or a sign that the project's scope definition is stale.

If the user's roadmap ordering would produce a non-working intermediate state (e.g. "build all the UI views, then the services they call"), push back and suggest a vertical-slice reorder.

## Step 3: Write the roadmap file

Once the breakdown is stable, write `ROADMAP-<milestone>.md` at the repo root. Use this structure:

```markdown
# Roadmap: <milestone>

_An ordered list of units of work toward <milestone>. Each unit becomes a GitHub issue via `/spec <milestone>:<unit-title>`._

## Status legend

- [ ] not started
- [~] spec filed (issue open)
- [x] implemented (issue closed)

## Units

### 1. <Unit title>

<1–2 sentence description of what's in scope.>

**Depends on:** none
**Status:** [ ]

### 2. <Unit title>

<description>

**Depends on:** Unit 1
**Status:** [ ]

...
```

Rules:
- Number the units. Numbering is stable — do not renumber if units are added or removed later; append new ones at the end with the next number.
- Keep descriptions short. The full spec is produced later by `/spec`.
- The `Depends on:` line references units by number (e.g. `Units 1, 3`) or says `none`.

## Step 4: Next steps

After writing the file, tell the user:

> Roadmap written to `ROADMAP-<milestone>.md`. Next, run `/spec <milestone>:<unit-title>` on the first unit to file it as a GitHub issue.

## Notes

- Re-running this command on a project with an existing `ROADMAP-<milestone>.md` is legal. Read it, use it as the starting point for the dialog, and preserve the numbering + status markers of units that are unchanged. Only append new units or edit unit descriptions in place.
- Unit numbering is stable **within each roadmap**. Different roadmaps (different `ROADMAP-*.md` files) restart numbering at 1 — that's fine, because the spec seed always includes the milestone (`<milestone>:<unit>`).
- This command does **not** file GitHub issues. `/spec` does that.
- This command does not create code or directories.
