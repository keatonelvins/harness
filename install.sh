#!/bin/sh
set -eu
harness=$(cd "$(dirname "$0")" && pwd)

backup() {
  bak="$1.bak"
  if [ -e "$bak" ] || [ -L "$bak" ]; then
    bak="$1.bak.$(date +%Y%m%d%H%M%S)"
  fi
  mv "$1" "$bak"
  echo "moved aside: $bak"
}

link() {
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    backup "$2"
  fi
  mkdir -p "$(dirname "$2")"
  ln -sfn "$1" "$2"
}

stub() {
  line=$1
  dest=$2
  if [ -L "$dest" ]; then
    rm "$dest"
  elif [ -e "$dest" ]; then
    if grep -Fqx "$line" "$dest"; then
      return
    fi
    backup "$dest"
  fi
  mkdir -p "$(dirname "$dest")"
  printf '%s\n' "$line" >"$dest"
}

case "$harness" in
  "$HOME"/*) claude_ref="@~/${harness#"$HOME"/}/CLAUDE.md" ;;
  *) claude_ref="@$harness/CLAUDE.md" ;;
esac

stub "$claude_ref" ~/.claude/CLAUDE.md

for bin in "$harness"/*; do
  name=$(basename "$bin")
  [ "$name" != "install.sh" ] && [ -f "$bin" ] && [ -x "$bin" ] || continue
  link "$bin" "$HOME/.local/bin/$name"
done

for skill in "$harness"/skills/*; do
  [ -d "$skill" ] || continue
  link "$skill" "$HOME/.claude/skills/$(basename "$skill")"
done
