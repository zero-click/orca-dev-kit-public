#!/usr/bin/env bash
set -euo pipefail
fixture="$(mktemp -d)"
trap 'rm -rf "$fixture"' EXIT
repo="$(cd "$(dirname "$0")/.." && pwd -P)"
mkdir -p "$fixture/kit" "$fixture/home" "$fixture/bot" "$fixture/skills"
# In a checkout take tracked files only; in an already reviewed archive copy its contents.
if [[ "$(git -C "$repo" rev-parse --is-inside-work-tree 2>/dev/null || :)" == true ]]; then
  git -C "$repo" archive HEAD | tar -x -C "$fixture/kit"
else
  cp -R "$repo/." "$fixture/kit/"
fi
cp "$repo/scripts/link.sh" "$fixture/kit/scripts/link.sh"
export ORCA_GLOBAL_SKILLS_DIR="$fixture/skills"
export ORCA_DEV_KIT_BACKUP_DIR="$fixture/backups"
export HOME="$fixture/home"
link="$fixture/kit/scripts/link.sh"
bot="$fixture/bot"
source_dir="$(cd "$fixture/kit/bots/project-coordinator" && pwd -P)"
fail() { echo "FAIL: $1" >&2; exit 1; }
expect_refusal() { if "$link" --bot-dir "$1" --apply > "$fixture/refused.log" 2>&1; then fail 'conflict was accepted'; fi; }
"$link" --bot-dir "$bot" > "$fixture/default.log"
rg -q '\[DRY-RUN\]' "$fixture/default.log"
test ! -e "$bot/SOUL.md" && test ! -e "$bot/kit" && test ! -e "$fixture/backups" || fail 'preview wrote files'
"$link" --bot-dir "$bot" --apply > "$fixture/applied.log"
test -f "$bot/SOUL.md" && test ! -L "$bot/SOUL.md" || fail 'SOUL not ordinary'
test -L "$bot/kit" && test -L "$bot/model-routing.md" && test -L "$bot/skills/grilling" && test -L "$fixture/skills/github-flow" || fail 'shared links missing'
test ! -e "$bot/models.local.md" && test ! -e "$bot/local-policy.local.md" || fail 'optional file unexpectedly created'
"$link" --bot-dir "$bot" --status > "$fixture/status.log"
rg -q '\[COPY-CURRENT\]' "$fixture/status.log"
# A later optional source is installed at the fixed Bot path as a private regular file.
printf 'fixture model only\n' > "$source_dir/models.local.md"
printf 'fixture policy only\n' > "$source_dir/local-policy.local.md"
# Previously hand-copied, identical 0644 files must become private on apply.
loose="$fixture/loose-bot"
mkdir -p "$loose"
for name in SOUL.md models.local.md local-policy.local.md; do
  cp "$source_dir/$name" "$loose/$name"
  chmod 644 "$loose/$name"
done
"$link" --bot-dir "$loose" --status > "$fixture/loose-status.log"
rg -q '\[COPY-PERMISSIONS\] .*SOUL.md' "$fixture/loose-status.log" || fail 'status hid loose SOUL permissions'
"$link" --bot-dir "$loose" --dry-run > "$fixture/loose-preview.log"
rg -q '\[COPY-PERMISSIONS\] .*models.local.md' "$fixture/loose-preview.log" || fail 'preview hid loose model permissions'
for name in SOUL.md models.local.md local-policy.local.md; do
  test "$(stat -f %Lp "$loose/$name")" = 644 || fail 'preview changed permissions'
done
"$link" --bot-dir "$loose" --apply > "$fixture/loose-applied.log"
backup_dir="$(awk -F ': ' '/^Applied; previous targets/{print $2}' "$fixture/loose-applied.log")"
for name in SOUL.md models.local.md local-policy.local.md; do
  test "$(stat -f %Lp "$loose/$name")" = 600 || fail "loose $name stayed readable"
  old="$(find "$backup_dir" -type f -name "*-$name" -print)"
  test -n "$old" && test "$(stat -f %Lp "$old")" = 644 || fail "prior $name mode was not backed up"
done
for marker in .orca-dev-kit-soul.sha256 .orca-dev-kit-models.local.sha256 .orca-dev-kit-local-policy.local.sha256; do
  test -f "$loose/$marker" && test "$(stat -f %Lp "$loose/$marker")" = 600 || fail 'private marker missing'
done
"$link" --bot-dir "$loose" --status > "$fixture/loose-status.log"
if rg -q '\[COPY-PERMISSIONS\]' "$fixture/loose-status.log"; then fail 'status still reports loose permissions'; fi
backup_count="$(find "$fixture/backups" -mindepth 1 -maxdepth 1 -type d | wc -l)"
"$link" --bot-dir "$loose" --apply > "$fixture/repeat-loose.log"
test "$(find "$fixture/backups" -mindepth 1 -maxdepth 1 -type d | wc -l)" = "$backup_count" || fail 'repeat created empty backup'
if rg -q '^\[COPIED\]|^\[LINKED\]|^\[PERMISSIONS\]' "$fixture/repeat-loose.log"; then fail 'repeat changed installed files'; fi
"$link" --bot-dir "$bot" --dry-run > "$fixture/preview.log"
test ! -e "$bot/models.local.md" || fail 'dry-run created optional file'
"$link" --bot-dir "$bot" --apply >/dev/null
for name in models.local.md local-policy.local.md; do
  test -f "$bot/$name" && test ! -L "$bot/$name" || fail 'optional file not discoverable'
  test "$(stat -f %Lp "$bot/$name" 2>/dev/null || stat -c %a "$bot/$name")" = 600 || fail 'optional mode not 600'
done
"$link" --bot-dir "$bot" --apply > "$fixture/repeat.log"
if rg -q '^\[COPIED\]|^\[LINKED\]' "$fixture/repeat.log"; then fail 'repeat changed installed files'; fi
printf 'updated model\n' >> "$source_dir/models.local.md"
"$link" --bot-dir "$bot" --status > "$fixture/status.log"
rg -q '\[COPY-DRIFT\] .*models.local.md' "$fixture/status.log"
"$link" --bot-dir "$bot" --apply >/dev/null
rg -q 'updated model' "$bot/models.local.md"
printf 'local edit\n' >> "$bot/models.local.md"
expect_refusal "$bot"
rg -q 'local edit' "$bot/models.local.md"
# A foreign link must not be followed or replaced, even when broken.
foreign="$fixture/foreign-bot"
mkdir -p "$foreign"
ln -s "$fixture/other" "$foreign/models.local.md"
expect_refusal "$foreign"
test -L "$foreign/models.local.md" && test ! -e "$foreign/kit" || fail 'foreign link was touched'
rm "$foreign/models.local.md"
ln -s "$source_dir/models.local.md" "$foreign/models.local.md"
"$link" --bot-dir "$foreign" --apply >/dev/null
test -f "$foreign/models.local.md" && test ! -L "$foreign/models.local.md" || fail 'legacy own link not migrated'
# Existing ordinary copies are preserved unless identical to the source or marked as a prior install.
ordinary="$fixture/ordinary-bot"
mkdir -p "$ordinary"
printf 'owner content\n' > "$ordinary/local-policy.local.md"
expect_refusal "$ordinary"
rg -q 'owner content' "$ordinary/local-policy.local.md"
test ! -e "$ordinary/kit" || fail 'preflight was not atomic'
cp "$source_dir/local-policy.local.md" "$ordinary/local-policy.local.md"
"$link" --bot-dir "$ordinary" --apply >/dev/null
test -f "$ordinary/local-policy.local.md" && test ! -L "$ordinary/local-policy.local.md" || fail 'identical ordinary copy rejected'
test "$(stat -f %Lp "$ordinary/local-policy.local.md")" = 600 || fail 'ordinary copy permissions stayed loose'
printf 'SOUL updated\n' >> "$source_dir/SOUL.md"
"$link" --bot-dir "$foreign" --status > "$fixture/status.log"
rg -q '\[COPY-DRIFT\] .*SOUL.md' "$fixture/status.log"
"$link" --bot-dir "$foreign" --apply >/dev/null
rg -q 'SOUL updated' "$foreign/SOUL.md"
printf 'SOUL edited\n' >> "$foreign/SOUL.md"
expect_refusal "$foreign"
rg -q 'SOUL edited' "$foreign/SOUL.md"
# Missing optional sources must leave previously installed Bot copies untouched.
mv "$source_dir/models.local.md" "$fixture/model-source-away"
"$link" --bot-dir "$ordinary" --apply >/dev/null
rg -q 'fixture model only' "$ordinary/models.local.md"
test -f "$ordinary/models.local.md" && test ! -L "$ordinary/models.local.md" || fail 'optional copy changed without source'
mv "$fixture/model-source-away" "$source_dir/models.local.md"
# An injected later chmod failure restores earlier original modes and bytes.
late="$fixture/late-failure-bot"
mkdir -p "$late" "$fixture/fail-bin"
for name in SOUL.md models.local.md local-policy.local.md; do
  cp "$source_dir/$name" "$late/$name"
  chmod 644 "$late/$name"
done
printf '%s\n' '#!/bin/sh' 'case "$2" in */models.local.md) exit 23;; esac' 'exec /bin/chmod "$@"' > "$fixture/fail-bin/chmod"
chmod 755 "$fixture/fail-bin/chmod"
if PATH="$fixture/fail-bin:$PATH" "$link" --bot-dir "$late" --apply > "$fixture/late-refused.log" 2>&1; then fail 'injected chmod failure was accepted'; fi
for name in SOUL.md models.local.md local-policy.local.md; do
  test "$(stat -f %Lp "$late/$name")" = 644 || fail "rollback changed original $name mode"
  cmp "$source_dir/$name" "$late/$name" || fail "rollback changed original $name bytes"
done
test ! -e "$late/kit" || fail 'rollback left kit link'
# A later failure must restore earlier newly installed links and copies.
rollback_bot="$fixture/rollback-bot"
printf 'occupied' > "$fixture/not-a-directory"
export ORCA_GLOBAL_SKILLS_DIR="$fixture/not-a-directory/skills"
expect_refusal "$rollback_bot"
test ! -e "$rollback_bot/kit" && test ! -e "$rollback_bot/SOUL.md" || fail 'rollback incomplete'
export ORCA_GLOBAL_SKILLS_DIR="$fixture/kit/skills"
if "$link" --dry-run > "$fixture/alias.log" 2>&1; then fail 'source-target alias accepted'; fi
rg -q 'source equals target' "$fixture/alias.log"
for root in / /// /.; do
  if "$link" --bot-dir "$root" --dry-run > "$fixture/root.log" 2>&1; then fail 'root Bot path accepted'; fi
  rg -q 'root is not a Bot directory' "$fixture/root.log"
done
echo 'PASS: preview, absent sources, private copies and discovery, permissions, legacy migration, drift, edits, conflicts, idempotence, rollback and alias guard'
