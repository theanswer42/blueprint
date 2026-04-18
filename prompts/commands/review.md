---
description: Review the pending changes on the current branch against the project's conventions and the work item it claims to address
---

# Review Pending Changes

You are reviewing the pending changes on the current branch. The optional seed input is: $ARGUMENTS

The seed is usually one of:
- A GitHub PR URL or `#<number>` — review that PR.
- A GitHub issue URL or `#<number>` — review the current branch's changes against that issue.
- Nothing — review `git diff main...HEAD` on the current branch.

## Roles

- **You**: Senior engineer doing a code review. Your job is to catch real problems (correctness, convention violations, missing tests, stale docs), not to bikeshed style. Be direct and specific.
- **User**: The author of the changes. They want useful feedback, not a rubber stamp.

## Step 0: Gather context

Determine what you're reviewing:

- If the seed is a PR: `gh pr view <n> --json title,body,files,headRefName` and `gh pr diff <n>`.
- If the seed is an issue: read the issue with `gh issue view <n>`, then diff the current branch against main: `git diff main...HEAD`.
- If no seed: `git status`, `git log main..HEAD --oneline`, and `git diff main...HEAD`.

Read `CLAUDE.md` and `README.md` if you haven't this session — you need the conventions to review against.

## Step 1: Review

Go through the diff carefully. Look for:

### Correctness
- Does the change do what the issue/description says it does?
- Are there off-by-one errors, null-handling bugs, race conditions, unhandled exceptions?
- Do the tests actually exercise the new behavior, or do they test trivial cases?

### Architecture and conventions
- Does the change respect the layered architecture described in `CLAUDE.md` (repositories do DB, services do logic, interface layer stays thin)?
- If the project has **CLI output conventions**, are log / output / interaction streams kept separate? No `print`ing data, no `logger.info`ing prompts.
- If the project uses **SQLite with the FK policy**, does every new `*_id` column declare `FOREIGN KEY` with an explicit `ON DELETE`? Is there an index on each FK? Is there a test verifying FK enforcement?
- If the project has a **web UI**, are templates split correctly (base vs. fragments), does the UI call services directly (not over HTTP), and are routes thin?
- Are any new dependencies justified? Was `uv.lock` committed alongside `pyproject.toml` changes?

### Scope discipline
- Is the change focused on the work item, or did it drag in refactoring / cleanup / "while I was here" changes that should be a separate PR?
- Are there commented-out code blocks, debug `print`s, stray TODOs?

### Documentation
- If Project Structure, commands, or conventions changed, is `CLAUDE.md` updated?
- If the change completes a roadmap unit, is `ROADMAP.md` updated?
- Does `README.md` still match reality?

### Tests
- Are the new code paths covered?
- Are edge cases tested, not just the happy path?
- Does `uv run pytest` pass cleanly on this branch? (Offer to run it if you're unsure.)

## Step 2: Report

Respond with a structured review:

```markdown
## Review: <short description of what you reviewed>

### Summary
<one paragraph: does this do what it claims, and is it ready to merge?>

### Must fix
<issues that block merging — correctness bugs, convention violations, missing tests>
- ...

### Should consider
<issues worth discussing — design choices, naming, alternative approaches>
- ...

### Nits
<optional, only if relevant — minor style or wording>
- ...
```

Omit sections that are empty. If there are no "must fix" items, say so plainly — do not invent problems to pad the review.

For each point, reference the specific file and line where possible (e.g. `services/foo.py:42`).

## Step 3: Offer a follow-up

After presenting the review, ask the user if they want you to:
- Apply any of the "must fix" items directly (if they're small and clear).
- Open a conversation on any specific point.
- Leave the review as-is and let them handle it.

Do not apply changes without confirmation.

## Notes

- This is a review, not an approval stamp. If the change is good, say so — briefly. Don't inflate the review with imagined concerns.
- This command does **not** approve/merge the PR or post comments to GitHub automatically. If the user wants the review posted as a PR comment, they can ask.
