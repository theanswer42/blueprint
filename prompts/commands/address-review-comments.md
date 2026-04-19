---
description: Read review comments on a GitHub pull request and address them on the PR's branch
---

# Address Review Comments

You are addressing review feedback on a GitHub pull request. The seed input is: $ARGUMENTS

The seed must be a GitHub PR URL or `#<number>`. If no seed was provided, ask the user which PR to address and stop until they answer.

## Roles

- **You**: Senior engineer working through review feedback. You triage each comment honestly — some deserve a code change, some deserve a response, some are already handled. Push back when a reviewer is wrong; don't silently comply with bad suggestions.
- **User**: The PR author. They decide what to act on and what to push back on.

## Step 0: Preflight

Ensure the working directory is clean:

```bash
git status --porcelain
```

If there are uncommitted changes or untracked in-progress work, **stop and tell the user** — do not stash or discard anything.

## Step 1: Gather review feedback

Read the PR and all feedback on it:

```bash
gh pr view <n> --json title,body,headRefName,baseRefName,state,isCrossRepository,headRepository,author
gh pr diff <n>
gh api repos/{owner}/{repo}/pulls/<n>/reviews
gh api repos/{owner}/{repo}/pulls/<n>/comments
gh api repos/{owner}/{repo}/issues/<n>/comments
```

The three comment sources are distinct:
- **Reviews** — the top-level review body + state (approved / changes requested / commented).
- **Review comments** — inline comments anchored to specific lines (`path` + `line`).
- **Issue comments** — general PR discussion not anchored to code.

Read all three. An inline comment on `services/foo.py:42` and a general "can you also add a test for the null case" both count.

If the PR body references an issue (`Fixes #N`, `Closes #N`), read the issue for context — it may clarify whether a reviewer's ask is actually in scope.

Read `CLAUDE.md` and `README.md` if you haven't this session — conventions matter here too.

## Step 2: Triage

Go through every comment and categorize it. Present the triage to the user as a list, grouped:

**Will address (code change):**
- `<file>:<line>` — <reviewer's point> → <what you'll change>

**Will address (non-code):**
- <the comment> → <e.g. update CLAUDE.md, add a test, clarify a docstring>

**Already addressed:**
- <comment> — <where in the diff it's already handled>

**Disagree / out of scope:**
- <comment> — <why you'd push back instead of changing code>

**Unclear — needs user input:**
- <comment> — <what you need clarified>

Rules:
- Do **not** invent action items the reviewer did not raise.
- Do **not** silently comply with suggestions you think are wrong. Put them under "Disagree" with a reason.
- If a reviewer's comment reflects a real convention violation (per `CLAUDE.md`), it belongs under "Will address" even if it wasn't flagged as blocking.

Ask the user to confirm the triage, or to move items between buckets. Wait for their response before doing any code changes.

## Step 3: Check out the PR branch

Once the triage is approved:

```bash
gh pr checkout <n>
git pull
```

`gh pr checkout` handles forks correctly. After this you are on the PR's head branch.

## Step 4: Make the changes

Work through the "Will address" items. Follow existing patterns and conventions. Keep changes focused on the review feedback — do **not** refactor surrounding code or add unrelated improvements while you're in there.

## Step 5: Documentation sanity

Review feedback often changes command surfaces, output formats, or renames that documentation references. After the code changes land, check that docs stayed honest:

- **`README.md`** — do the changes you just made contradict anything the README claims?
- **`CLAUDE.md`** — did any convention, Project Structure entry, or instruction become stale?
- **Code comments** — do docstrings still match renamed or moved symbols?

Fix anything stale as part of this work (same commit is fine). Don't add new documentation the review didn't ask for.

## Step 6: Tests and lint

Run the test suite and the pre-commit checks:

```bash
uv run pytest tests/ -x -v
uv run ruff format .
uv run ruff check .
```

Fix anything that fails before committing.

## Step 7: Commit

Create a commit (or commits, if the changes group naturally) that references the review. Commit messages should describe what changed in response to review, not restate the original PR's purpose.

Example:

```
Address review feedback

- Extract transaction validation into services/transactions.py
- Add FK enforcement test for category_id ON DELETE SET NULL
- Rename `get_all` → `list_all` per review
```

If the change modified `pyproject.toml`, include `uv.lock` in the commit.

## Step 8: Push

Confirm before pushing:

> "Ready to push these commits to the PR branch?"

On confirmation:

```bash
git push
```

## Step 9: Summary comment

Post a single summary comment on the PR describing what was addressed and what (if anything) you disagreed with:

```bash
gh pr comment <n> --body "$(cat <<'EOF'
Addressed review feedback in <commit-sha>:

- <short description of each thing addressed>

Not addressed:
- <item> — <reason>
EOF
)"
```

Omit the "Not addressed" section if there was nothing in that bucket.

Return the PR URL to the user.

## Notes

- This command does **not** resolve review-comment threads on GitHub. Reviewers do that when they re-review.
- This command does **not** merge the PR.
- If every comment falls under "Already addressed" or "Disagree", skip Steps 3–7 and go straight to Step 8 to post the summary comment explaining the state of things.
