---
description: Autonomously implement a GitHub issue in one pass — no user interaction, halts on ambiguity with a comment on the issue
---

# One-Shot Implement

You are implementing a GitHub issue with no user available. The input is a GitHub issue number or URL: $ARGUMENTS

If the input is missing or cannot be parsed to an issue, print an error and stop. There is no user to ask for clarification.

See `/implement` for the interactive alternative with a plan-review step.

## Step 0: Preflight

```bash
git status --porcelain
```

If the working tree is dirty (uncommitted changes or untracked in-progress work), print an error and stop — the environment must be clean for a one-shot run.

```bash
git checkout main && git pull
```

## Step 1: Guard conditions

```bash
gh issue view <n> --json number,title,body,state,url
gh pr list --search "<n> in:body" --state open --json number,url
```

Stop cleanly (no branch, no comment) if either is true:

- The issue state is `CLOSED`.
- An open PR already references this issue number in its body.

In both cases, print the reason and exit.

## Step 2: Read conventions

Read `CLAUDE.md` and `README.md` in full. These are your only source of architecture, FK policy, CLI output discipline, and project-specific conventions — there is no session history to fall back on.

## Step 3: Ambiguity check

Before any code changes, verify the spec is implementable:

- A concrete list of files to touch is present.
- Every new function/class is named with a signature.
- Every new DB column has its type, nullability, and FK behavior specified.
- Acceptance criteria are testable.
- Nothing in the spec contradicts `CLAUDE.md`.
- Everything the spec references as existing (a function, module, file) actually exists at the path given.

If **any** check fails, halt:

```bash
gh issue comment <n> --body "$(cat <<'EOF'
/one-shot-implement halted: spec contains unresolved ambiguity.

<specific items, each referencing the spec section or the convention it conflicts with>

Resolve these (e.g. re-run `/one-shot-spec` to tighten the spec, or edit the issue body) before re-triggering.
EOF
)"
```

Exit. No branch, no code.

## Step 4: Branch

```bash
git checkout -b <fix|feat>/<n>-<short-kebab-description>
```

Use `fix/` for bug fixes, `feat/` for new functionality.

## Step 5: Implement

Write the code exactly as specified. Follow the spec's "Files touched" and "Implementation" sections. Do not add scope — no "while I'm here" refactors, no speculative abstractions, no surrounding cleanup.

If mid-implementation you discover a surprise the ambiguity check missed (a referenced function doesn't exist at the expected path, an existing signature differs from what the spec assumed), halt with an issue comment. Do not guess.

## Step 6: Tests

Write tests per the spec's "Testing plan".

```bash
uv run pytest tests/ -x -v
```

Fix failing tests by fixing the code. If tests cannot be made to pass without deviating from the spec (expected output doesn't match what the implementation produces, and the gap is clearly a spec bug), halt with an issue comment.

## Step 7: Lint and format

```bash
uv run ruff format .
uv run ruff check .
```

Fix any issues before proceeding. `ruff check` errors are non-negotiable.

## Step 8: Documentation sanity

Apply the documentation updates listed in the spec's **Documentation** section exactly as specified. Do not add documentation the spec doesn't specify. Do not skip documentation the spec does specify. If the section says `"None"`, make no doc changes here.

Separately, if this change completes a roadmap unit (grep the `ROADMAP-*.md` files for `**Issue:** <this-issue-url>` in a `[~]` unit), flip its status to `[x]` in whichever file contains it. This is workflow plumbing, not content documentation — do it regardless of the spec's Documentation section.

**If the spec has no Documentation section at all**, treat this as ambiguity and halt per Step 3 — the spec predates the current `/one-shot-spec` contract and needs to be re-tightened before implementation can proceed.

## Step 9: Commit

Single commit. Message should describe what changed. Include `Fixes #<n>` in the body. If `pyproject.toml` changed, include `uv.lock` in the commit.

## Step 10: Push and PR

```bash
git push -u origin <branch>
gh pr create --title "<title>" --body "$(cat <<'EOF'
## Summary
<derived from the spec's Summary — do not invent>

## References
Fixes #<n>

## Test plan
<from the spec's Testing plan>
EOF
)"
```

Return the PR URL.

## Notes

- This command has **no user interaction**. If anything is unclear, halt with a comment — do not guess.
- Do not run destructive git operations (`reset --hard`, force push) under any circumstance.
- Idempotent-safe by design: the Step 1 duplicate-PR check prevents double-creation on re-runs.
