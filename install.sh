#!/bin/sh
set -eu
harness=$(cd "$(dirname "$0")" && pwd)

link() {
  mkdir -p "$(dirname "$2")"
  ln -sfn "$1" "$2"
}

link "$harness/AGENTS.md" ~/.claude/CLAUDE.md
link "$harness/AGENTS.md" ~/.gemini/AGENTS.md

for bin in "$harness"/*; do
  name=$(basename "$bin")
  [ "$name" != "install.sh" ] && [ -f "$bin" ] && [ -x "$bin" ] || continue
  link "$bin" "$HOME/.local/bin/$name"
done

for skill in "$harness"/skills/*; do
  [ -d "$skill" ] || continue
  name=$(basename "$skill")
  link "$skill" "$HOME/.claude/skills/$name"
  link "$skill" "$HOME/.gemini/config/skills/$name"
done
