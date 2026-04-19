# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

_This section will be filled in by `/setup-from-blueprint`. Once the project is designed, it should contain a short description of what this service does and who uses it._

## Development Setup

This project uses `uv` as the Python package manager. The project requires Python 3.13 or higher.

### Installation
```bash
uv sync
```

### Running Commands

**IMPORTANT**: ALL Python commands and tools must be run with `uv run` prefix. This includes:
- Python scripts: `uv run python script.py` (NOT `python script.py`)
- Python modules: `uv run python -m cli` (NOT `python -m cli`)
- Development tools: `uv run ruff check` (NOT `ruff check`)
- Any tool installed in the venv: `uv run <tool>` (NOT `<tool>`)

This ensures commands use the correct virtual environment managed by `uv`.

### Development Tools
```bash
# Code formatting and linting
uv run ruff check
uv run ruff format

# Install development dependencies
uv sync --group dev
```

## Pre-commit Checks

**IMPORTANT**: Before creating ANY git commit, you MUST run the following and ensure they pass:
```bash
uv run ruff format .
uv run ruff check .
```
If `ruff check` reports errors, fix them before committing. Do not skip this step.

## Architecture

This project follows a layered architecture. The specific directories present depend on what the project needs (filled in by `/setup-from-blueprint`), but the layering rules below apply whenever the corresponding layer exists.

- **models layer** (`models/`): data shapes — dataclasses, enums, domain types. No behavior beyond simple construction/validation.
- **repositories layer** (`repositories/`): pure DB operations — SQL queries and row-to-object mapping. No business logic.
- **services layer** (`services/`): business logic — orchestration across repositories, domain rules, side-effecting operations. Knows nothing about HTTP, HTML, or the CLI.
- **reports layer** (`reports/`): typed analytical computations over raw data. Each report is a class with a `run()` method that accepts simple typed inputs and returns a typed dataclass (defined in `models/reports.py`). Reports may compose by calling other reports. Reports are consumed by any interface layer — they should not contain presentation logic.
- **interface layer** (`cli/`, `app/`): input validation and output only — delegates all logic to services and reports.

Services and reports are instantiated with a `db_manager` directly; there is no central DI container.

## Project Structure

_This section will be filled in by `/setup-from-blueprint` with the actual directory tree once the project is designed._

## Configuration & Data Layout

Blueprint projects are **local tools** — they run on a single user's machine, not cloud environments. The filesystem layout reflects that.

### Configuration file

Configuration lives in a TOML file at:

- `$XDG_CONFIG_HOME/<name>.toml` if `XDG_CONFIG_HOME` is set
- `~/.config/<name>.toml` otherwise

(`<name>` matches the package name in `pyproject.toml`.)

The config file is the **primary source of all configuration**, including secrets (API keys, tokens). Projects must never *require* an environment variable to function — the config file alone is sufficient.

On first run, if the config file is missing, create it with sensible defaults and `chmod 600` (user read/write only), since it may contain secrets.

### Environment variable overrides

Non-secret values may be overridden via environment variables for convenience (e.g. `<NAME>_LOG_LEVEL=debug`). Secrets must **not** be read from environment variables — they live only in the TOML file. This keeps the security surface narrow: one file, one set of permissions.

### Data directory

All runtime data lives under `$HOME/data/<name>/`, **not** `$XDG_DATA_HOME`. Standard subdirectories:

- `$HOME/data/<name>/logs/` — application logs
- `$HOME/data/<name>/db/` — SQLite database file(s), if the project uses one
- `$HOME/data/<name>/<other>/` — any other generated artifact goes in a named subdirectory

Create subdirectories on first run as needed. Never write runtime data into the project source tree.

### Reading config in code

Parse the config once at process start (a `config/` or `config.py` module is typical). Pass the parsed config object down to services that need it — don't read the config file or environment variables from inside service/repository code.

## CLI Output Conventions

_Applies only if this project has a CLI. Remove this section during `/setup-from-blueprint` if the project is web-only or API-only._

Every `cmd_*` in `cli/` routes its emissions onto three distinct streams. When adding a new command or editing an existing one, classify each line before writing it:

- **log** → `logger.info/warning/error` (stderr). Progress, status, confirmations, error messages. Anything that narrates what the command is doing.
- **output** → `OutputWriter.record/collection/section` (stdout). The actual data the command produces: a created record, a list of rows, a report payload, a result summary. Always via a typed dataclass.
- **interaction** → direct `print`/`input` (stdout). Prompts in `create`/`delete` flows and confirmation questions.

The split exists so `python -m cli … | cat` yields only data on stdout, with logs on stderr. Don't cross the streams — e.g. don't `print` structured data, and don't `logger.info` a prompt.

Output dataclass rules:
- Existing model dataclasses go straight to the writer.
- Results that don't already have a typed shape (migration status, backup result, etc.) get a dataclass in `cli/outputs.py`.
- Field-level rendering hints live on the dataclass as `field(metadata=...)`:
  - `cli_format: "cents_to_dollars"` for integer-cents amount fields
  - `cli_format: "iso_date"` for `date`/`datetime` fields
  - `cli_label: "..."` to override the displayed field name
- Metadata sits on the model dataclass (source of truth for the field's domain), not on a per-command display wrapper.

Every `cmd_*` takes `output: OutputWriter` as its last positional parameter. `cli/__main__.py` constructs the writer and dispatches.

## Database & Foreign Key Conventions

_Applies only if this project uses SQLite. Remove this section during `/setup-from-blueprint` if the project does not have a database or uses a different engine._

`PRAGMA foreign_keys = ON` is set on every connection (`db/manager.py`) and in the test fixture (`tests/conftest.py`). Foreign keys are enforced at runtime — declarations in migrations are not just documentation.

### ON DELETE policy

Every `*_id` column that references another table must have an explicit, intentional `ON DELETE` behavior. Use this decision framework:

- **`NO ACTION`** (the default — omit the `ON DELETE` clause) for **structural/ownership references** where the parent should not be deletable while children exist. This is the safe default.
- **`SET NULL`** for **loose tag/classification references** where the parent is metadata that can be removed without destroying the referencing row. The column must be nullable.
- **`CASCADE`** should be used sparingly and only when deleting the parent truly means "delete everything underneath it." Before using CASCADE, verify the full cascade chain — in SQLite, cascades can chain through multiple tables, and a `NO ACTION` FK further down the chain may be bypassed if an intermediate cascade deletes the rows first (SQLite checks `NO ACTION` at end-of-statement, after cascades have propagated). If in doubt, use `NO ACTION` and let application code handle the teardown explicitly.

### When adding a new table or FK column

1. Always declare the `FOREIGN KEY` constraint in the `CREATE TABLE` statement (or inline on the column for self-referential FKs like `parent_id`).
2. Choose an `ON DELETE` action using the policy above. Do not rely on the default accidentally — make it a conscious choice.
3. Add an index on the FK column (SQLite does not auto-index foreign keys).
4. Write a test that verifies the FK is enforced (insert with a bogus ID → `IntegrityError`) and that the `ON DELETE` behavior is correct.

## Web UI Conventions

_Applies only if this project has a web UI. Remove this section during `/setup-from-blueprint` if the project is CLI-only or API-only._

The web UI is a thin rendering layer built on Flask + Jinja2 + htmx. Principles:

- **Core logic is framework-agnostic.** Services and reports know nothing about HTTP or HTML. The UI and API call them as plain Python function calls, not over HTTP.
- **The web UI uses htmx for dynamic behavior.** No client-side JS framework. htmx swaps server-rendered HTML fragments into the DOM.
- **Templates split into `base.html` (the page shell) and `fragments/*.html` (partial HTML for htmx swaps).** `base.html` is the only full-page template.
- **UI routes are thin.** Parse request args, call a service or report, render a fragment. A few lines each.

Route naming:
- `/api/*` — JSON API endpoints (if present).
- `/ui/*` — HTML fragment endpoints consumed by htmx.
- `/` — serves `base.html`.

## JSON API Conventions

_Applies only if this project exposes a JSON API. Remove this section during `/setup-from-blueprint` if the project has no API._

- Successful responses return the resource directly (no envelope): `GET /api/thing/1` → `{"id": 1, ...}`.
- Errors return `{"error": "<code>", "message": "<human-readable>"}` with appropriate HTTP status.
- Standard REST shape: `GET /api/<resource>` (list), `GET /api/<resource>/<id>` (detail), `POST` (create), `PUT /<id>` (update), `DELETE /<id>` (delete).
- The API calls services and reports **directly as Python**, never over HTTP.

## Tailwind CSS

_Applies only if this project uses Tailwind CSS. Remove this section during `/setup-from-blueprint` if the project has no web UI or uses a different CSS approach._

This project uses [Tailwind CSS v3.4.17](https://github.com/tailwindlabs/tailwindcss/releases/tag/v3.4.17) via the standalone CLI binary (no Node.js required). The binary is **not** checked into the repo.

**Setup (one-time)**:
1. Download the standalone binary for your platform from:
   `https://github.com/tailwindlabs/tailwindcss/releases/download/v3.4.17/tailwindcss-linux-x64`
   (replace `linux-x64` with your platform, e.g. `macos-arm64`)
2. Place it at `/usr/local/bin/tailwindcss` (or anywhere on PATH) and `chmod +x`.

**Rebuild CSS** (after template or `input.css` changes):
```bash
./scripts/build-css.sh          # one-shot, minified
./scripts/build-css.sh --watch  # watch mode for development
```

If you modify any file in `app/templates/` or `app/static/src/input.css`, you must rebuild the Tailwind CSS and commit the updated `app/static/dist/app.css` along with your template changes.
