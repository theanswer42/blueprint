# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Blueprint is a **project generator**, not an application. It produces new Python services that follow a fixed set of conventions (layered architecture, CLI output discipline, SQLite FK policy, Flask+Jinja2+htmx for web UIs).

Everything here is distribution material:

- `create-from-blueprint.sh` — the installer a user puts on their `PATH`. It runs `uv init`, adds `ruff`+`pytest`, then downloads the latest GitHub release tarball and installs `prompts/CLAUDE.md` as the new project's `CLAUDE.md` and `prompts/commands/*.md` into `.claude/commands/`.
- `prompts/CLAUDE.md` — the **base** CLAUDE.md that gets copied into every generated project. It is a template: "Project Overview" and "Project Structure" are placeholders, and the CLI / Web UI / JSON API / Tailwind / Database sections are **conditional** (to be kept or deleted by `/setup-from-blueprint` depending on what the generated project needs).
- `prompts/commands/*.md` — the slash-command prompts shipped with every generated project.

There is no code to build, lint, or test in this repo itself. `ruff`/`pytest`/`uv` conventions apply to projects *produced* by blueprint, not to blueprint's own tree.

## The slash-command pipeline

The generated project's workflow is a pipeline of commands. The first two are always conversational; steps 3–6 come in two variants — **interactive** (human-in-the-loop) or **one-shot** (autonomous, designed to be triggered by a script or agent).

1. `/setup-from-blueprint` — fills in `CLAUDE.md` + writes `README.md`. Also **deletes conditional sections** from the base CLAUDE.md when they don't apply (no CLI → drop CLI Output; no DB → drop FK policy; etc.).
2. `/roadmap <milestone>` — produces `ROADMAP-<milestone>.md` (e.g. `ROADMAP-mvp.md`), an ordered list of units of work toward that milestone. Unit numbering is **stable within each roadmap** — re-runs never renumber; new units append. Different roadmaps restart numbering at 1 independently.
3. **Spec:** `/spec <unit>` (interactive) or `/one-shot-spec <unit>` (interactive dialog with the user, but produces a stricter artifact with every decision resolved upfront). Both file a GitHub issue and flip the roadmap unit to `[~]`.
4. **Implement:** `/implement <issue>` (interactive, plan-confirmed) or `/one-shot-implement <issue>` (no interaction; halts on ambiguity with a comment on the issue).
5. **Review:** `/review <pr>` (interactive, free-form) or `/one-shot-review <pr>` (interactive dialog OK, output is structured inline review comments via `gh pr review`).
6. **Address review:** `/address-review-comments <pr>` (interactive triage) or `/one-shot-address-review <pr>` (no interaction; halts if reviewer comments conflict with the spec or conventions).

The **interactive chain** is for when the user wants to shape each step. The **one-shot chain** (`/one-shot-spec` → `/one-shot-implement` → `/one-shot-review` → `/one-shot-address-review`) is designed to be driven by a non-interactive script or agent, with the downstream C-tier commands (`/one-shot-implement`, `/one-shot-address-review`) potentially running on a lighter-weight model.

When editing these prompts, preserve the contract each one advertises. The commands reference each other by name and behavior (e.g. `/spec` updates the roadmap in a way `/roadmap` relies on; `/one-shot-implement` assumes a `/one-shot-spec`-quality spec — i.e. zero open questions).

## Relationship to necker

Blueprint extracts the conventions used in [necker](https://github.com/theanswer42/necker) as a starting point. `/spec` and `/implement` are generalized copies of necker's versions; `/setup-from-blueprint`, `/roadmap`, and `/review` are new here.

Treat necker as the historical source, not an upstream to track. Blueprint evolves independently — the user maintains it directly, and changes here do not need to be reconciled back against necker.

## Release mechanism (this is how blueprint ships)

Blueprint is distributed **only** as a GitHub release tarball. The installer script re-fetches the release every time it runs — so a shell script installed months ago still produces projects with the latest prompts. Nothing in the user's install is versioned locally.

Implications:

- **Changes to `prompts/` have no effect until a release is cut.** The installer only reads from `https://github.com/theanswer42/blueprint/releases/latest/download/blueprint.tar.gz`.
- The tarball must contain `prompts/CLAUDE.md` and `prompts/commands/*.md`. The install script tolerates either flat layout or one level of nesting (see `create-from-blueprint.sh:67-71`).
- `REPO="theanswer42/blueprint"` is hard-coded at the top of `create-from-blueprint.sh`. If the repo ever moves, update that line.

To cut a release:

```bash
git tag v<version>
tar -czf blueprint.tar.gz create-from-blueprint.sh README.md prompts/
gh release create v<version> blueprint.tar.gz --title "v<version>" --notes "..."
```

## Conventions to preserve when editing prompts

These are non-obvious choices embedded in the prompt text — don't undo them without thinking:

- **Base `CLAUDE.md` carries conventions, not a file map.** It has placeholders (`Project Overview`, `Project Structure`) and conditional sections that `/setup-from-blueprint` edits. Do not bake a specific directory layout into `prompts/CLAUDE.md`.
- **`ROADMAP-<milestone>.md` files are the local source of truth; GitHub issues are derived from them.** `/spec` reads a unit (via `<milestone>:<unit>` seed), files the issue, and writes the URL back into the corresponding roadmap. Don't invert this (e.g., don't have `/roadmap` file issues directly).
- **Roadmap unit numbers never shift within a roadmap.** Re-running `/roadmap <milestone>` preserves numbers of existing units and appends new ones. Different roadmaps are independent — `mvp:3` and `v2:3` are unrelated.
- **The installer refuses to overwrite existing directories** rather than prompting. Keep it that way — destructive operations should not be one keystroke away.
- **Commands ask before remote actions.** `/spec` confirms before `gh issue create`; `/implement` confirms plan before code for non-trivial changes. Don't remove these confirmations.
