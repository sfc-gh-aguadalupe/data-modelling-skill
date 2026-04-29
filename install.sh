#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="data-modelling"
SKILLS_DIR="${SNOWFLAKE_HOME:-$HOME/.snowflake}/cortex/skills"
DEST="$SKILLS_DIR/$SKILL_NAME"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE="$SCRIPT_DIR/skill"

echo "Installing $SKILL_NAME skill..."

# Create destination directories
mkdir -p "$DEST/introspect"
mkdir -p "$DEST/design"
mkdir -p "$DEST/document"

# Copy skill files
cp "$SOURCE/SKILL.md"            "$DEST/SKILL.md"
cp "$SOURCE/introspect/SKILL.md" "$DEST/introspect/SKILL.md"
cp "$SOURCE/design/SKILL.md"     "$DEST/design/SKILL.md"
cp "$SOURCE/document/SKILL.md"   "$DEST/document/SKILL.md"

echo "✓ Installed to $DEST"
echo ""
echo "Restart Cortex Code and activate with: \$data-modelling"
