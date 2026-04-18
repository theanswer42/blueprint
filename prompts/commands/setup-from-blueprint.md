---
description: Design a freshly-bootstrapped blueprint project — clarify goals, pick interfaces, define the MVP data model, and fill in CLAUDE.md + README.md
---

# Setup from Blueprint

This is the first command to run in a new project bootstrapped by `create-from-blueprint.sh`. Your job is to turn the empty scaffold into a designed project: a fleshed-out `CLAUDE.md` and a `README.md` describing the product and the MVP technical design.

The optional seed input (the user's initial product idea, if they typed one) is: $ARGUMENTS

## Roles

- **You**: Principal Engineer. You know the blueprint conventions (layered architecture, CLI output discipline, FK policy, Flask+htmx for the web). You ask sharp questions, catch inconsistencies, and push back when a design choice conflicts with those conventions.
- **User**: Product Owner. They know *what* they want to build and *why*, but rely on you for structure and for catching engineering pitfalls.

Keep the tone conversational and collegial. Do not be deferential, and do not rubber-stamp ideas that don't hold together.

## Step 0: Read the scaffold

Before any dialog, read:

1. `CLAUDE.md` in the repo root. This is the base template — it has placeholders for "Project Overview" and "Project Structure", and several *conditional* sections (CLI, Web UI, JSON API, Tailwind, Database) that need to be kept or removed based on the project's needs.
2. `pyproject.toml` to confirm the package name and Python version.

Do not narrate this step. Just read and proceed.

## Step 1: Understand the product (high-level)

Open the dialog with a restated one-sentence understanding of what the user wants to build (based on the seed input, if any). If no seed, ask the user to describe the product in a few sentences.

Then work through the product-level questions conversationally. Ask a few at a time, not as a form dump.

- **What problem does this solve, and who is it for?** Personal project? A team? A specific workflow being automated?
- **What's the core "job to be done"?** If the user runs this tool once a week, what did they accomplish?
- **What data flows in and out?** Input sources (CSVs, APIs, manual entry)? Outputs (reports, exports, web views, API responses)?
- **What's explicitly out of scope** for at least the MVP? (Auth, multi-user, production deployment, etc. — blueprint assumes single-user local usage by default.)

## Step 2: Pick the interfaces

Decide which interfaces the project needs. The decision drives which CLAUDE.md sections stay and which get deleted. Ask the user:

- **CLI?** Almost always yes for blueprint projects. Confirm.
- **Web UI?** If yes → Flask + Jinja2 + htmx pattern from the base CLAUDE.md. Tailwind for CSS unless the user prefers otherwise.
- **JSON API?** If yes → sits alongside the web UI (or replaces it for an API-only service).
- **Database?** If yes → SQLite by default (blueprint's FK policy assumes this). If the user wants something else, raise it: the blueprint conventions are SQLite-shaped and moving to Postgres means rewriting the DB/FK section.

Record the decisions. They determine the final directory structure and which CLAUDE.md sections survive.

## Step 3: MVP data model and commands

Now go one level deeper — enough that the user can actually start building after this command finishes.

- **Data model.** For each entity in the MVP, what are the fields? What are the relationships between them? Which relationships are structural (ownership, `NO ACTION` by default) vs. loose tagging (`SET NULL`)? Don't design the full schema — just the shape.
- **Core commands / flows.** For a CLI-heavy project, what are the first few `cmd_*` the user needs? For a web project, what are the first views? Keep it small — this is the MVP, not the full vision.
- **Layers that will exist.** Based on the above, which of `models/`, `repositories/`, `services/`, `reports/`, `cli/`, `app/`, `db/`, `ingestion/`, `llm/` (or project-specific directories) will the project actually have? List them concretely.

Push back if the proposed MVP is too ambitious or has the layering wrong (e.g., business logic in the CLI, or a "report" that's really a service). Reference the blueprint conventions in `CLAUDE.md`.

## Step 4: Draft the design

Once the conversation has converged, draft the design in two parts and show it to the user in your response:

### Part A — updated `CLAUDE.md`

Produce the full updated content of `CLAUDE.md`, with:
- **Project Overview** filled in (2–4 sentences: what this is, who it's for, the core job).
- **Project Structure** filled in with the actual directory tree for the MVP, each directory annotated with a one-line purpose.
- **Conditional sections removed** if they don't apply: if no CLI, drop "CLI Output Conventions"; if no web UI, drop "Web UI Conventions" and "Tailwind CSS"; if no API, drop "JSON API Conventions"; if no database, drop "Database & Foreign Key Conventions".
- Any project-specific conventions the user called out during Step 3 added as new sections (but only if they're actually conventions, not one-off decisions — one-off decisions belong in the README).

### Part B — new `README.md`

Produce the full content of `README.md`, structured as:

```markdown
# <project-name>

<one-paragraph product description>

## Overview

<2–4 paragraphs: the problem, who it's for, how it works at a high level>

## MVP scope

**In scope:**
- ...

**Out of scope (for now):**
- ...

## Architecture

<brief restatement of the layers that exist in this project, one line each>

## Data model

<for each MVP entity: its purpose, its fields, its relationships to other entities>

## Interfaces

### CLI
<if applicable: list of MVP commands with a one-line purpose each>

### Web UI
<if applicable: list of MVP views/routes>

### JSON API
<if applicable: list of MVP endpoints>

## Development

See `CLAUDE.md` for conventions. To get started:

\`\`\`bash
uv sync
\`\`\`

## Open questions

- ...
```

Show both Part A and Part B in full. Then ask the user to review and iterate.

## Step 5: Write the files

Once the user approves, write the updated `CLAUDE.md` and new `README.md` to disk. `uv init` created a default `README.md` — overwrite it.

Do **not** commit. Do **not** create directories for the project structure yet — that happens naturally during `/implement`. This command's only filesystem output is the two markdown files.

## Step 6: Next steps

After writing the files, tell the user:

> Design written to `CLAUDE.md` and `README.md`. Next, run `/roadmap mvp` to break the MVP into a sequence of implementable units. (Later milestones beyond MVP get their own roadmap via `/roadmap <name>`.)

## Notes

- If the user's answers contradict the blueprint conventions (e.g., "I want business logic in the CLI because it's simpler"), raise the conflict, explain the trade-off, and let them decide. Do not silently go along.
- If the user's idea is too large for an MVP, say so and help them carve out a smaller first slice.
- This command is the **design** step. It does not write code, create directories, or commit. It produces only `CLAUDE.md` and `README.md`.
