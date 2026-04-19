---
description: Autonomously address inline review comments on a PR — reads the review, makes changes, pushes, no user interaction
---

# One-Shot Address Review

You are addressing review feedback on a GitHub PR with no user available. The input is a PR number or URL: $ARGUMENTS

If the input is missing or unparseable, print an error and stop.

See `/address-review-comments` for the interactive alternative with a triage-confirmation step.

## Step 0: Preflight

```bash
git status --porcelain
```

Halt if the working tree is dirty — the environment must be clean for a one-shot run.

## Step 1: Read the PR and review

```bash
gh pr view <n> --json number,title,body,state,headRefName,baseRefName,isCrossRepository
gh pr diff <n>
gh api repos/{owner}/{repo}/pulls/<n>/reviews
gh api repos/{owner}/{repo}/pulls/<n>/comments
```

Stop cleanly if:

- The PR is not `OPEN` (merged or closed).
- No `REQUEST_CHANGES` review exists and no inline review comments exist — there is nothing to address.

## Step 2: Read context

Read `CLAUDE.md` and `README.md`. If the PR body references an issue (`Fixes #N`), read that issue — it is the contract the PR promised to honor, and the authoritative reference when review feedback conflicts.

## Step 3: Conflict check

For each inline review comment, check whether the requested change conflicts with:

- The PR's linked issue/spec — e.g., the comment asks for behavior that contradicts the spec's acceptance criteria.
- A `CLAUDE.md` convention — e.g., the comment asks for a pattern that violates a documented rule (business logic in the interface layer, crossing CLI output streams, omitting `ON DELETE` behavior on a new FK).

If any comment is in genuine conflict, halt:

```bash
gh pr comment <n> --body "$(cat <<'EOF'
/one-shot-address-review halted: review feedback conflicts with the linked spec or project conventions.

<list: quoted comment → what it conflicts with → why>

Resolve the conflict (reviewer updates the comment, or the spec/CLAUDE.md is updated) before re-triggering.
EOF
)"
```

Exit without code changes or branch checkout.

If there are no conflicts: all comments are to be addressed. No further triage.

## Step 4: Check out the PR branch

```bash
gh pr checkout <n>
git pull
```

`gh pr checkout` handles fork PRs correctly.

## Step 5: Make the changes

Apply each review comment. Follow existing patterns and conventions. Keep changes tight — do not refactor surrounding code or add unrelated improvements.

If mid-implementation a comment turns out to be ambiguous (e.g., a rename applies to multiple symbols and the comment doesn't disambiguate), halt with a PR comment — do not guess.

## Step 6: Tests and lint

```bash
uv run pytest tests/ -x -v
uv run ruff format .
uv run ruff check .
```

Fix any failures. If tests cannot be made to pass while honoring the review, halt with a PR comment.

## Step 7: Commit and push

Single commit, or grouped commits if the changes span distinct concerns:

```bash
git add <files>
git commit -m "$(cat <<'EOF'
Address review feedback

- <what each commit addresses>
EOF
)"
git push
```

If `pyproject.toml` changed, include `uv.lock` in the commit.

## Step 8: Summary comment

```bash
gh pr comment <n> --body "$(cat <<'EOF'
Addressed review feedback in <commit-sha>:
- <item>
- <item>
EOF
)"
```

Return the PR URL.

## Notes

- This command **trusts the review**. It does not second-guess reviewer judgment except in the narrow "conflicts with spec/conventions" case handled in Step 3.
- No user interaction. If you would need to ask, halt with a PR comment instead.
- Does not resolve comment threads (reviewers do that on re-review) and does not merge.
