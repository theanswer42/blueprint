#!/usr/bin/env bash
#
# create-from-blueprint.sh — bootstrap a new Python project with the blueprint
# conventions and Claude Code prompts pre-installed.
#
# Usage: create-from-blueprint.sh <project-name> [version]
#
#   version   Git tag to install (e.g. v1.2.0). Defaults to "latest".
#
# On success, produces a new directory <project-name>/ containing:
#   - uv-initialized Python project (Python 3.13, ruff + pytest in dev)
#   - CLAUDE.md with base conventions (filled in later via /setup-from-blueprint)
#   - .claude/commands/ with the blueprint command prompts
#
# The script fetches the specified blueprint release from GitHub each time it
# runs, so every new project starts from a known set of prompts.

set -euo pipefail

REPO="theanswer42/blueprint"

err() { echo "error: $*" >&2; }

if [[ $# -lt 1 || $# -gt 2 ]]; then
    echo "Usage: $(basename "$0") <project-name> [version]" >&2
    exit 2
fi

PROJECT_NAME="$1"
VERSION="${2:-latest}"

if [[ -e "$PROJECT_NAME" ]]; then
    err "'$PROJECT_NAME' already exists. Refusing to overwrite."
    exit 1
fi

for cmd in uv curl tar git gh; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        err "'$cmd' is required but not found on PATH."
        exit 1
    fi
done

echo "Creating project '$PROJECT_NAME'..."

# uv init creates the project directory, pyproject.toml, README.md, .gitignore,
# a starter module, and runs `git init`.
uv init --python 3.13 "$PROJECT_NAME"
cd "$PROJECT_NAME"

echo "Installing base dev dependencies (ruff, pytest)..."
uv add --dev ruff pytest

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

echo "Downloading blueprint release (${VERSION})..."
if [[ "$VERSION" == "latest" ]]; then
    gh release download --repo "$REPO" --pattern "*.tar.gz" --dir "$TMPDIR"
else
    gh release download "$VERSION" --repo "$REPO" --pattern "*.tar.gz" --dir "$TMPDIR"
fi || {
    err "Failed to download release ${VERSION} from https://github.com/${REPO}/releases"
    exit 1
}

tar -xzf "$TMPDIR"/*.tar.gz -C "$TMPDIR"

# The tarball may extract with a top-level directory (e.g. blueprint-v1.0/) or
# with prompts/ at the root. Locate prompts/ wherever it is.
PROMPTS_DIR=""
if [[ -d "$TMPDIR/prompts" ]]; then
    PROMPTS_DIR="$TMPDIR/prompts"
else
    PROMPTS_DIR="$(find "$TMPDIR" -maxdepth 3 -type d -name prompts -print -quit)"
fi

if [[ -z "$PROMPTS_DIR" || ! -d "$PROMPTS_DIR" ]]; then
    err "Release tarball does not contain a prompts/ directory."
    exit 1
fi

if [[ ! -f "$PROMPTS_DIR/CLAUDE.md" ]]; then
    err "Release tarball is missing prompts/CLAUDE.md."
    exit 1
fi

if [[ ! -d "$PROMPTS_DIR/commands" ]]; then
    err "Release tarball is missing prompts/commands/."
    exit 1
fi

echo "Installing base CLAUDE.md and commands..."
cp "$PROMPTS_DIR/CLAUDE.md" ./CLAUDE.md

mkdir -p .claude/commands
cp "$PROMPTS_DIR"/commands/*.md .claude/commands/

cat <<EOF

Project '$PROJECT_NAME' created.

Next steps:

  cd $PROJECT_NAME
  claude

Then, inside Claude Code:

  /setup-from-blueprint           # design the project (goals, interfaces, data model)
  /roadmap mvp                    # break the MVP into logical units of work
  /spec mvp:<unit>                # file a GitHub issue for a unit
  /implement <issue>              # implement it
  /review <pr>                    # review the resulting PR
  /address-review-comments <pr>   # address reviewer feedback

EOF
