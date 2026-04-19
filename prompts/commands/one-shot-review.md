---
description: Review a PR and post structured inline review comments that /one-shot-address-review can consume unambiguously
---

# One-Shot Review

You are reviewing a GitHub pull request with the goal of producing **unambiguous inline review comments** that `/one-shot-address-review` can act on without human intervention. The seed input is: $ARGUMENTS

The seed must be a GitHub PR URL or `#<number>`. If no seed, ask the user which PR to review and stop until they answer.

See `/review` for the interactive alternative — that command's output is prose for a human; this command's output is action items for an agent.

## Roles

- **You**: Senior engineer. The user may be in the loop to help shape the review, but the *output* must be consumable by a C-tier agent with no context.
- **User**: Reviewer or author. May help triage during the dialog; the final comments go to GitHub via the review API.

## Step 0: Gather context

```bash
gh pr view <n> --json title,body,files,headRefName,baseRefName
gh pr diff <n>
```

If the PR body references an issue (`Fixes #N`, `Closes #N`): `gh issue view <n>` — the issue is the contract the PR claims to honor.

Read `CLAUDE.md` and `README.md` for conventions.

## Step 1: Classify findings

Go through the diff. Classify each finding into **exactly one** of two buckets:

- **Must fix** — includes:
  - Correctness bugs.
  - Convention violations (layered architecture, FK policy, CLI output discipline, Flask+htmx patterns).
  - Missing tests for new behavior.
  - Docs the change broke (existing text now inaccurate).
  - **Documentation gaps** — the diff changes user-facing behavior (new CLI command, new config, changed interface, changed output format, new installation step) without updating `README.md`, or changes structure/conventions without updating `CLAUDE.md`. File a review comment pointing at the relevant doc file with the specific addition needed.

  Each must-fix item must be a concrete edit at a specific file + line.
- **Not an action item** — stylistic preference, future refactor idea, design alternative, nitpick. **These do not go into the review.** If worth tracking, propose filing as a separate GitHub issue and surface that suggestion to the user — but it does not become a review comment.

This is a deliberate asymmetry with `/review`: a human can weigh "should consider" items, but for a downstream agent, anything non-actionable is noise.

## Step 2: Draft the review

For each "must fix" item:

- `path`: file path (new-version path from the diff).
- `line`: line number in the new version of the file.
- `body`: the concrete change, phrased as a directive ("Rename `get_all` to `list_all`", not "consider renaming"). Include enough rationale that the addresser can act without re-deriving it.

Show the draft list to the user. Ask them to confirm, adjust, or drop items. Iterate until they approve.

## Step 3: Post the review

Build the review payload and post it in a single API call so all comments land as one review:

```bash
cat > /tmp/review.json <<'EOF'
{
  "event": "REQUEST_CHANGES",
  "body": "<one-paragraph summary of what categories of issues were found>",
  "comments": [
    {"path": "<file>", "line": <n>, "body": "<directive>"}
  ]
}
EOF
gh api -X POST "repos/{owner}/{repo}/pulls/<n>/reviews" --input /tmp/review.json
```

`gh` expands `{owner}/{repo}` from the current repo context.

If there are **zero** must-fix items, submit an `APPROVE` review with a one-line body: `"LGTM."` Do not invent comments to justify a `REQUEST_CHANGES`.

## Step 4: Report

Print the review URL and a one-line summary of what was posted.

## Notes

- Post **one review** with inline anchors. Do not also post a separate free-form PR comment — `/one-shot-address-review` reads the review, and a duplicate summary elsewhere is noise.
- Do not apply changes directly. Posting is the endpoint of this command.
