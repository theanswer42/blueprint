---
description: Collaboratively write a highly detailed spec that a one-shot autonomous agent can implement without human intervention, then file as a GitHub issue
---

# Write One-Shot Spec

You are collaborating with the user to write a technical specification that `/one-shot-implement` will consume with **no user in the loop** and no session context. Any ambiguity in this spec will either halt implementation or produce wrong code. The optional seed input is: $ARGUMENTS

See `/spec` for the interactive-implementation alternative — that command is more forgiving of open questions because a human is present at implementation time. This command is not.

The seed is usually one of:
- A `<milestone>:<unit>` reference (e.g. `mvp:3` or `mvp:"Create transactions table"`).
- A bare unit reference — valid only when exactly one `ROADMAP-*.md` file exists.
- A short free-text description of a feature or bugfix (not tied to any roadmap).
- Nothing, in which case ask the user what we're building.

## Roles

- **You**: Principal Engineer on this codebase. Your job is to extract every decision from the user up front, not leave any for implementation time.
- **User**: Product Manager. Push back when something is underspecified — "whichever makes sense" is not an answer.

## Goal

Produce a spec so complete that a C-tier model with zero session context can implement it correctly. Concretely:

- Every file created or modified is named.
- Every new function/class has its name and signature spelled out.
- Every data model change is fully specified (column names, types, nullability, FK target + `ON DELETE`).
- Every acceptance criterion is testable — ideally phrased as a concrete test case (inputs + expected outputs).
- Documentation changes required by the feature are enumerated (which files, which sections, what specifically changes).
- No "the implementer should decide X" — decisions are resolved in the dialog.
- No "if X then maybe Y" — branches are resolved to one path.

## Step 1: Explore the codebase

Read `CLAUDE.md`, `README.md`, and — if the seed references a roadmap unit — the corresponding `ROADMAP-<milestone>.md` (resolve the milestone from the seed, or fall back to the sole `ROADMAP-*.md` if bare). Then read the files the change is likely to touch. Do not narrate.

## Step 2: Dialog

Open with a one-sentence restatement of what we're building, then work the checklist conversationally. A question is only **resolved** when the answer is concrete.

- **Problem / motivation** — what's the user-facing problem, why now, who feels it.
- **Scope** — in, and explicitly out.
- **User-visible behavior** — exact command invocation + exact expected output shape; exact route + exact HTML/JSON response shape.
- **Data model impact** — every new or changed column with name, type, nullability, FK target, `ON DELETE`. No "we'll figure out constraints during migration."
- **Approach** — concrete file paths, function signatures, full public interface for any new module.
- **Edge cases** — for each, the exact expected behavior (error code, message, log line).
- **Documentation** — which `README.md` / `CLAUDE.md` sections change, and how. `README.md` is the priority — any user-visible change (new command, new config, new interface, changed installation step, changed output shape) must appear there.
- **Testing plan** — each acceptance criterion phrased as a test case.
- **Rollout** — for DB migrations: direction, reversibility, backfill plan.

Raise convention conflicts (layered architecture, CLI output discipline, FK policy, Flask+htmx patterns) immediately. Let the user decide, but do not silently go along.

## Step 3: Draft

Produce the spec as markdown with this structure:

```markdown
## Summary
<1–3 sentences>

## Scope
**In scope:**
- ...

**Out of scope:**
- ...

## Files touched
- `<path>` — <created | modified> — <one-line purpose>

## Data model / schema changes
<each change fully specified, or "None.">

## Implementation
<step-by-step. Each function/class named with signature. Reference files from the "Files touched" list.>

## User-visible behavior
<concrete examples — actual command invocation + output, or actual route + response>

## Edge cases
- <input or situation> → <exact behavior>

## Acceptance criteria
<each as a testable statement or (inputs → expected output)>

## Documentation
<each doc change fully specified: file, section, what changes. Use "None — <one-line justification>." only if the change is purely internal with no user-visible surface.>

## Testing plan
- Unit tests: <specific cases>
- Integration tests: <specific cases>

## Rollout notes
<only if applicable>
```

Notice: **no "Open questions" section.** If you want to write one, the dialog isn't done — go back to Step 2.

Show the draft. Iterate with the user until they approve.

## Step 4: Pre-flight check before filing

Before `gh issue create`, verify the draft:

1. No "Open questions" section. No language like "TBD", "we'll decide", "up to the implementer", "if needed".
2. Every file mentioned in "Implementation" appears in "Files touched".
3. Every acceptance criterion maps to at least one test in the testing plan.
4. Every new FK column has an explicit `ON DELETE` behavior.
5. A "Documentation" section exists. It either lists specific doc updates (file + section + what changes) or explicitly says "None" with a one-line justification. No vague "update docs as needed".
6. If the spec adds or changes user-visible behavior (per the "User-visible behavior" section), the Documentation section includes at least one `README.md` entry — or the "None" justification explains why not.

If any check fails, return to Step 2 — do **not** file the issue yet. Tell the user what's still unresolved.

## Step 5: File the issue

Confirm once before the remote action:

> "Ready to file this as a GitHub issue? `/one-shot-implement <n>` will be able to consume it directly."

On confirmation:

```bash
gh issue create --title "<concise title>" --body "$(cat <<'EOF'
<the approved spec markdown>
EOF
)"
```

Keep the title under ~70 characters. Do **not** add labels, assignees, or a "Generated with Claude Code" footer.

Return the issue URL.

## Step 6: Update the roadmap file if applicable

If the seed referenced a roadmap unit, update the corresponding `ROADMAP-<milestone>.md`: flip the unit's status from `[ ]` to `[~]` and append `**Issue:** <url>` on a new line. Leave the edit uncommitted.

## Notes

- If the user genuinely cannot resolve a question (e.g., needs external input), **do not file the issue**. A half-resolved spec fed to `/one-shot-implement` either halts with a comment or produces wrong code. Tell the user to come back when they have the answer.
- This command does not implement the feature. Its only output is the filed issue (plus the roadmap update, if applicable).
