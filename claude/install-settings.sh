#!/usr/bin/env bash
# Merges claude/settings.hooks.json into ~/.claude/settings.json.
# With --remove, takes the fragment's hooks out again and keeps the rest.
#
# settings.json is not symlinked: Claude Code and tools (plugins, orca, rex)
# rewrite it, which would replace the link or leak machine state into git.
# The merge is idempotent: an existing entry that runs one of the fragment's
# commands is replaced, never duplicated; everything else is kept.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
frag="$here/settings.hooks.json"
dst="${DST_BASE_DIR:-$HOME}/.claude/settings.json"

command -v jq >/dev/null || { echo "jq is required: brew install jq" >&2; exit 1; }
mkdir -p "$(dirname "$dst")"
existed=true
[ -f "$dst" ] || { echo '{}' > "$dst"; existed=false; }

remove=false
[ "${1:-}" = "--remove" ] && remove=true

tmp="$(mktemp "$dst.XXXXXX")"
jq --slurpfile frag "$frag" --argjson remove "$remove" '
  $frag[0].hooks as $fh
  | .hooks = (.hooks // {})
  | reduce ($fh | keys[]) as $ev (.;
      ([$fh[$ev][].hooks[].command]) as $cmds
      | .hooks[$ev] = (
          ((.hooks[$ev] // [])
            | map(select(any(.hooks[]?.command; . as $c | $cmds | index($c) != null) | not)))
          + (if $remove then [] else $fh[$ev] end))
      | if .hooks[$ev] == [] then del(.hooks[$ev]) else . end)
' "$dst" > "$tmp"

if cmp -s "$tmp" "$dst"; then
  rm -f "$tmp"
  echo "claude: $dst already up to date"
else
  if $existed; then
    cp -f "$dst" "$dst.bak"
    note=" (previous copy: $dst.bak)"
  fi
  mv -f "$tmp" "$dst"
  if $remove; then
    echo "claude: removed hooks from $dst${note:-}"
  else
    echo "claude: merged hooks into $dst${note:-}"
  fi
fi
