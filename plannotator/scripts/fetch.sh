#!/usr/bin/env bash
# Download the plannotator binary into ./bin (local to this playground; nothing global).
# Usage: scripts/fetch.sh [vX.Y.Z]     (default: latest release)
set -euo pipefail

repo="backnotprop/plannotator"
here="$(cd "$(dirname "$0")/.." && pwd)"
bin_dir="$here/bin"

tag="${1:-}"
if [[ -z "$tag" ]]; then
  tag="$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest" \
    | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"])')"
fi

case "$(uname -s)" in
  Darwin) os=darwin ;;
  Linux) os=linux ;;
  *) echo "unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac
case "$(uname -m)" in
  x86_64 | amd64) arch=x64 ;;
  arm64 | aarch64) arch=arm64 ;;
  *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;;
esac

asset="plannotator-$os-$arch"
base="https://github.com/$repo/releases/download/$tag"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "Fetching $asset ($tag)..."
curl -fsSL -o "$tmp/$asset" "$base/$asset"
curl -fsSL -o "$tmp/$asset.sha256" "$base/$asset.sha256"

expected="$(awk '{print $1}' "$tmp/$asset.sha256")"
actual="$(shasum -a 256 "$tmp/$asset" | awk '{print $1}')"
if [[ "$expected" != "$actual" ]]; then
  echo "checksum mismatch: expected $expected, got $actual" >&2
  exit 1
fi
echo "Checksum OK ($actual)"

mkdir -p "$bin_dir"
install -m 0755 "$tmp/$asset" "$bin_dir/plannotator"
echo "$tag" > "$bin_dir/VERSION"
echo "Installed $bin_dir/plannotator ($tag)"

# Slash-command skills (/plannotator-review, -annotate, -last, -inbox) are not in the plugin;
# the full installer writes them globally. Instead, wrap them in a tiny session-only plugin
# loaded via --plugin-dir by scripts/claude.sh. Source: the marketplace clone, else a shallow clone.
skills_src="$HOME/.claude/plugins/marketplaces/plannotator/apps/skills/claude"
if [[ ! -d "$skills_src" ]]; then
  git clone -q --depth 1 --branch "$tag" "https://github.com/$repo.git" "$tmp/repo"
  skills_src="$tmp/repo/apps/skills/claude"
fi
cmds="$here/plugin-cmds"
rm -rf "$cmds"
mkdir -p "$cmds/.claude-plugin" "$cmds/skills"
cp -R "$skills_src"/. "$cmds/skills/"
cat > "$cmds/.claude-plugin/plugin.json" <<JSON
{ "name": "pn", "version": "${tag#v}", "description": "Plannotator slash commands (local)" }
JSON
echo "Assembled $cmds ($(ls "$cmds/skills" | tr '\n' ' '))"
