#!/usr/bin/env bash
# Tests scripts/cloud-bootstrap.sh offline: a throwaway HOME, this repo as the Cursor source, a
# stand-in claude-code-harness whose cloud-components.sh records its call and links skills, and a
# throwaway project checkout. The shared components are tested in claude-code-harness.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }
commit_all() { git -C "$1" -c user.email=test@example.invalid -c user.name=test commit -q "${@:2}"; }

cursor_src="$tmp/cursor-harness"
mkdir -p "$cursor_src/examples"
cp "$repo/examples/rule-header.mdc" "$cursor_src/examples/"
git -C "$cursor_src" init -q -b main
git -C "$cursor_src" add -A
commit_all "$cursor_src" -m cursor

shared="$tmp/claude-code-harness"
mkdir -p "$shared/scripts" "$shared/examples"
printf '# Global Claude instructions\nCurrent harness workflow\n' > "$shared/examples/CLAUDE.md.global.example"
cat > "$shared/scripts/cloud-components.sh" <<'SH'
#!/usr/bin/env bash
echo "$*" >> "$HOME/components.log"
for name in consult operational-lessons "${@:2}"; do
  mkdir -p "$HOME/.cursor/skills/$name"
done
SH
git -C "$shared" init -q -b main
git -C "$shared" add -A
commit_all "$shared" -m shared

project="$tmp/project"
mkdir -p "$project"
git -C "$project" init -q -b main
printf 'x\n' > "$project/README.md"
git -C "$project" add -A
commit_all "$project" -m init

export HOME="$tmp/home"
mkdir -p "$HOME"
export CURSOR_HARNESS_REPO="$cursor_src" CLOUD_SKILLS_REPO="$shared" CURSOR_HARNESS_CHECKOUTS="$project"

bash "$repo/scripts/cloud-bootstrap.sh" madr >"$tmp/out" 2>&1 || fail "bootstrap failed: $(cat "$tmp/out")"
user_rule="$HOME/.cursor/rules/harness-global.mdc"
head -1 "$user_rule" | grep -qx -- '---' || fail "user rule has no frontmatter"
grep -q 'alwaysApply: true' "$user_rule" || fail "user rule not always applied"
grep -q 'Current harness workflow' "$user_rule" || fail "global instructions missing from the rule"
grep -qx 'cursor madr' "$HOME/components.log" || fail "components not run as cursor with the extra skill"

cmp -s "$user_rule" "$project/.cursor/rules/harness-global.mdc" || fail "project rule differs from the user rule"
for name in consult operational-lessons madr; do
  [ -L "$project/.cursor/skills/$name" ] || fail "$name not linked into the project"
done
[ -z "$(git -C "$project" status --porcelain)" ] || fail "harness files show in git status: $(git -C "$project" status --porcelain)"

# A second run adds no duplicate exclude lines.
bash "$repo/scripts/cloud-bootstrap.sh" madr >/dev/null 2>&1 || fail "second run failed"
[ "$(grep -c 'harness-global.mdc' "$project/.git/info/exclude")" -eq 1 ] || fail "exclude line doubled"

# A rule or skill folder the project already has is left alone.
other="$tmp/other"
mkdir -p "$other/.cursor/rules" "$other/.cursor/skills/consult"
git -C "$other" init -q -b main
printf 'team rule\n' > "$other/.cursor/rules/harness-global.mdc"
printf 'team skill\n' > "$other/.cursor/skills/consult/SKILL.md"
CURSOR_HARNESS_CHECKOUTS="$other" bash "$repo/scripts/cloud-bootstrap.sh" >/dev/null 2>&1 || fail "run on other failed"
grep -qx 'team rule' "$other/.cursor/rules/harness-global.mdc" || fail "project's own rule was overwritten"
[ ! -L "$other/.cursor/skills/consult" ] || fail "project's own skill was replaced"

# A failing components step fails the bootstrap.
printf '#!/usr/bin/env bash\nexit 1\n' > "$shared/scripts/cloud-components.sh"
commit_all "$shared" -am broken
if bash "$repo/scripts/cloud-bootstrap.sh" >/dev/null 2>&1; then
  fail "components failure was hidden"
fi

echo "OK test-cloud-bootstrap"
