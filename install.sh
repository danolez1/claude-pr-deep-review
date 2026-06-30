#!/bin/bash
# claude-pr-deep-review installer
# Usage: curl -fsSL <raw-url>/install.sh | bash
# Or:    ./install.sh (from cloned repo)

set -euo pipefail

CLAUDE_DIR="$HOME/.claude"
SKILLS_DIR="$CLAUDE_DIR/skills/pr-deep-review"
COMMANDS_DIR="$CLAUDE_DIR/commands"
REPO_URL="https://raw.githubusercontent.com/danolez1/claude-pr-deep-review/main"

if [ -f "$(dirname "$0")/skills/pr-deep-review/SKILL.md" ] 2>/dev/null; then
  SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
  SOURCE="local"
else
  SCRIPT_DIR=$(mktemp -d)
  SOURCE="remote"
  echo "Downloading claude-pr-deep-review..."
  mkdir -p "$SCRIPT_DIR/skills/pr-deep-review" "$SCRIPT_DIR/commands"
  curl -fsSL "$REPO_URL/skills/pr-deep-review/SKILL.md" -o "$SCRIPT_DIR/skills/pr-deep-review/SKILL.md"
  curl -fsSL "$REPO_URL/commands/pr-deep-review.md" -o "$SCRIPT_DIR/commands/pr-deep-review.md"
  echo ""
fi

echo "Installing claude-pr-deep-review..."
echo ""

mkdir -p "$SKILLS_DIR"
cp "$SCRIPT_DIR/skills/pr-deep-review/SKILL.md" "$SKILLS_DIR/"
echo "[1/2] Skill installed (/pr-deep-review)"

mkdir -p "$COMMANDS_DIR"
cp "$SCRIPT_DIR/commands/pr-deep-review.md" "$COMMANDS_DIR/"
echo "[2/2] Command installed (/pr-deep-review)"

if [ "$SOURCE" = "remote" ]; then
  rm -rf "$SCRIPT_DIR"
fi

echo ""
echo "=== claude-pr-deep-review installed ==="
echo ""
echo "Usage: invoke /pr-deep-review in any Claude Code session."
echo "Pass: branch name, base branch (optional), task details, reference doc path."
