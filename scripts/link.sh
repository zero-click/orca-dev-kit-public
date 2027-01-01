#!/usr/bin/env bash
# macOS Bash 3.2+: read-only by default; apply only to explicit targets.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BOT_DIR="${ORCA_COORDINATOR_BOT_DIR:-}"
GLOBAL_SKILLS_DIR="${ORCA_GLOBAL_SKILLS_DIR:-$HOME/.agents/skills}"
GEMINI_SKILLS_DIR="${GEMINI_SKILLS_DIR:-$HOME/.gemini/config/skills}"
BACKUP_ROOT="${ORCA_DEV_KIT_BACKUP_DIR:-$HOME/.orca-dev-kit-backups}"
MODE=--dry-run
mode_set=0
usage() {
  echo 'Usage: link.sh [--bot-dir PATH] [--dry-run | --status | --apply]'
  echo '       link.sh --retire-superpowers-preview'
  echo 'SOUL.md and optional *.local.md are checked ordinary copies; shared resources are symlinks.'
  echo 'Optional Bot path: ORCA_COORDINATOR_BOT_DIR; skill path: ORCA_GLOBAL_SKILLS_DIR; backups: ORCA_DEV_KIT_BACKUP_DIR.'
}
while [[ $# -gt 0 ]]; do
  case "$1" in
    --bot-dir) [[ $# -ge 2 && -n "$2" ]] || { echo 'Missing --bot-dir path' >&2; exit 2; }; BOT_DIR="$2"; shift 2 ;;
    --dry-run|--status|--apply|--retire-superpowers-preview)
      [[ $mode_set -eq 0 ]] || { echo 'Choose one mode' >&2; exit 2; }
      MODE="$1"; mode_set=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
if [[ "$MODE" == --retire-superpowers-preview ]]; then
  names=(using-superpowers using-git-worktrees finishing-a-development-branch subagent-driven-development dispatching-parallel-agents executing-plans brainstorming writing-plans requesting-code-review receiving-code-review diagnosing-superpowers writing-skills systematic-debugging test-driven-development verification-before-completion)
  for dir in "$GEMINI_SKILLS_DIR" "$GLOBAL_SKILLS_DIR"; do
    echo "Directory: $dir"
    for name in "${names[@]}"; do
      path="$dir/$name"
      if [[ -L "$path" ]]; then printf 'symlink (verify ownership before removal): %s -> %s\n' "$path" "$(readlink "$path")"
      elif [[ -e "$path" ]]; then printf 'manual check (real file/directory): %s\n' "$path"; fi
    done
  done
  exit 0
fi

SOURCES=("$REPO_DIR/skills/arch-shape" "$REPO_DIR/skills/worker-craft" "$REPO_DIR/skills/evidence-review" "$REPO_DIR/skills/github-flow")
TARGETS=("$GLOBAL_SKILLS_DIR/arch-shape" "$GLOBAL_SKILLS_DIR/worker-craft" "$GLOBAL_SKILLS_DIR/evidence-review" "$GLOBAL_SKILLS_DIR/github-flow")
COPIES=()
COPY_TARGETS=()
MARKERS=()
if [[ -n "$BOT_DIR" ]]; then
  while [[ "$BOT_DIR" == */ ]]; do BOT_DIR="${BOT_DIR%/}"; done
  [[ -n "$BOT_DIR" ]] || { echo 'REFUSED: root is not a Bot directory' >&2; exit 2; }
  if [[ -d "$BOT_DIR" && "$(cd "$BOT_DIR" && pwd -P)" == / ]]; then
    echo 'REFUSED: root is not a Bot directory' >&2; exit 2
  fi
  SOURCES=("$REPO_DIR" "$REPO_DIR/bots/project-coordinator/model-routing.md" "$REPO_DIR/skills/grilling" "$REPO_DIR/skills/domain-modeling" "${SOURCES[@]}")
  TARGETS=("$BOT_DIR/kit" "$BOT_DIR/model-routing.md" "$BOT_DIR/skills/grilling" "$BOT_DIR/skills/domain-modeling" "${TARGETS[@]}")
  COPIES+=("$REPO_DIR/bots/project-coordinator/SOUL.md")
  COPY_TARGETS+=("$BOT_DIR/SOUL.md")
  MARKERS+=("$BOT_DIR/.orca-dev-kit-soul.sha256")
  for opt in models.local.md local-policy.local.md; do
    src="$REPO_DIR/bots/project-coordinator/$opt"
    if [[ -e "$src" || -L "$src" ]]; then
      [[ -f "$src" && ! -L "$src" ]] || { echo "REFUSED: optional source must be an ordinary file: $src" >&2; exit 1; }
      COPIES+=("$src")
      COPY_TARGETS+=("$BOT_DIR/$opt")
      MARKERS+=("$BOT_DIR/.orca-dev-kit-${opt%.md}.sha256")
    fi
  done
else
  echo 'INFO: no Bot directory specified; global skills only.'
fi
hash_file() { shasum -a 256 "$1" | awk '{print $1}'; }
file_mode() { stat -f %Lp "$1"; }
# A marker records the last installed bytes, never permission to replace local edits.
copy_state() {
  local src="$1" dst="$2" marker="$3" current
  if [[ -L "$dst" ]]; then
    if [[ "$(readlink "$dst")" == "$src" ]]; then echo '[COPY-OWN-LINK]'; else echo '[COPY-CONFLICT]'; fi
  elif [[ -e "$dst" ]]; then
    if [[ ! -f "$dst" ]]; then echo '[COPY-CONFLICT]'
    else
      current="$(hash_file "$dst")"
      if [[ "$current" == "$(hash_file "$src")" ]]; then
        if [[ "$(file_mode "$dst")" == 600 ]]; then echo '[COPY-CURRENT]'; else echo '[COPY-PERMISSIONS]'; fi
      elif [[ -f "$marker" && ! -L "$marker" && "$(<"$marker")" == "$current" ]]; then echo '[COPY-DRIFT]'
      else echo '[COPY-LOCAL-EDIT]'; fi
    fi
  else echo '[COPY-MISSING]'; fi
}
link_state() {
  local src="$1" dst="$2"
  if [[ -L "$dst" ]]; then
    if [[ "$(readlink "$dst")" == "$src" && -e "$dst" ]]; then echo '[LINKED]'; else echo '[LINK-CONFLICT]'; fi
  elif [[ -e "$dst" ]]; then echo '[LINK-CONFLICT]'
  else echo '[MISSING]'; fi
}
STATES=()
for ((i=0;i<${#COPIES[@]};i++)); do
  STATES+=("$(copy_state "${COPIES[$i]}" "${COPY_TARGETS[$i]}" "${MARKERS[$i]}")")
done
if [[ "$MODE" == --status ]]; then
  for ((i=0;i<${#COPIES[@]};i++)); do echo "${STATES[$i]} ${COPY_TARGETS[$i]}"; done
  for ((i=0;i<${#SOURCES[@]};i++)); do echo "$(link_state "${SOURCES[$i]}" "${TARGETS[$i]}") ${TARGETS[$i]}"; done
  exit 0
fi
# Check the entire operation before making any changes, including marker and link conflicts.
for ((i=0;i<${#SOURCES[@]};i++)); do
  src="${SOURCES[$i]}"; dst="${TARGETS[$i]}"
  [[ -e "$src" ]] || { echo "Missing source: $src" >&2; exit 1; }
  parent="$(dirname "$dst")"
  if [[ -d "$parent" ]]; then dst="$(cd "$parent" && pwd -P)/$(basename "$dst")"; fi
  [[ "$src" != "$dst" ]] || { echo "REFUSED: source equals target: $src" >&2; exit 1; }
  [[ "$(link_state "$src" "${TARGETS[$i]}")" != '[LINK-CONFLICT]' ]] || { echo "REFUSED: existing link target conflicts: ${TARGETS[$i]}" >&2; exit 1; }
done
for ((i=0;i<${#COPIES[@]};i++)); do
  src="${COPIES[$i]}"; dst="${COPY_TARGETS[$i]}"; marker="${MARKERS[$i]}"
  parent="$(dirname "$dst")"
  if [[ -d "$parent" ]]; then dst="$(cd "$parent" && pwd -P)/$(basename "$dst")"; fi
  [[ "$src" != "$dst" ]] || { echo "REFUSED: source equals target: $src" >&2; exit 1; }
  [[ ! -L "$marker" && ( ! -e "$marker" || -f "$marker" ) ]] || { echo "REFUSED: marker conflict: $marker" >&2; exit 1; }
  case "${STATES[$i]}" in
    '[COPY-CONFLICT]'|'[COPY-LOCAL-EDIT]') echo "REFUSED: local copy or foreign link at ${COPY_TARGETS[$i]}; reconcile manually." >&2; exit 1 ;;
  esac
done
if [[ "$MODE" == --dry-run ]]; then
  for ((i=0;i<${#COPIES[@]};i++)); do
    case "${STATES[$i]}" in
      '[COPY-PERMISSIONS]') echo "[DRY-RUN] [COPY-PERMISSIONS] secure ${COPY_TARGETS[$i]} (mode 600)" ;;
      '[COPY-CURRENT]') echo "[DRY-RUN] [COPY-CURRENT] no copy change: ${COPY_TARGETS[$i]}" ;;
      *) echo "[DRY-RUN] ${STATES[$i]} copy ${COPIES[$i]} -> ${COPY_TARGETS[$i]} (mode 600)" ;;
    esac
  done
  for ((i=0;i<${#SOURCES[@]};i++)); do echo "[DRY-RUN] link ${TARGETS[$i]} -> ${SOURCES[$i]}"; done
  exit 0
fi

changes=0
for ((i=0;i<${#SOURCES[@]};i++)); do
  [[ "$(link_state "${SOURCES[$i]}" "${TARGETS[$i]}")" == '[LINKED]' ]] || changes=1
done
for ((i=0;i<${#COPIES[@]};i++)); do
  [[ "${STATES[$i]}" == '[COPY-CURRENT]' && -f "${MARKERS[$i]}" && "$(<"${MARKERS[$i]}")" == "$(hash_file "${COPIES[$i]}")" ]] || changes=1
done
if [[ $changes -eq 0 ]]; then echo 'Already current; no files changed.'; exit 0; fi

# Private backups and copies; retain backups for manual recovery after success.
umask 077
mkdir -p "$BACKUP_ROOT"
RUN_BACKUP_DIR="$(mktemp -d "$BACKUP_ROOT/link-XXXXXXXX")"
TOUCHED=()
BACKUPS=()
rollback() {
  local rc=$? j
  if [[ $rc -ne 0 ]]; then
    for ((j=${#TOUCHED[@]}-1;j>=0;j--)); do
      rm -f "${TOUCHED[$j]}"
      if [[ -n "${BACKUPS[$j]}" ]]; then mv "${BACKUPS[$j]}" "${TOUCHED[$j]}"; fi
    done
    echo "Rollback complete; backup directory: $RUN_BACKUP_DIR" >&2
  fi
}
trap rollback EXIT
save_target() {
  local dst="$1" backup=""
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" || -L "$dst" ]]; then
    backup="$RUN_BACKUP_DIR/${#TOUCHED[@]}-$(basename "$dst")"
    mv "$dst" "$backup"
  fi
  TOUCHED+=("$dst"); BACKUPS+=("$backup")
}
for ((i=0;i<${#SOURCES[@]};i++)); do
  src="${SOURCES[$i]}"; dst="${TARGETS[$i]}"
  [[ "$(link_state "$src" "$dst")" == '[LINKED]' ]] && continue
  save_target "$dst"
  ln -s "$src" "$dst"
  echo "[LINKED] $dst"
done
for ((i=0;i<${#COPIES[@]};i++)); do
  src="${COPIES[$i]}"; dst="${COPY_TARGETS[$i]}"; marker="${MARKERS[$i]}"
  if [[ "${STATES[$i]}" == '[COPY-PERMISSIONS]' ]]; then
    save_target "$dst"
    cp "${BACKUPS[${#BACKUPS[@]}-1]}" "$dst"
    chmod 600 "$dst"
    echo "[PERMISSIONS] $dst"
  elif [[ "${STATES[$i]}" != '[COPY-CURRENT]' ]]; then
    save_target "$dst"
    cp "$src" "$dst"
    chmod 600 "$dst"
    echo "[COPIED] $dst"
  fi
  if [[ ! -f "$marker" || "$(<"$marker")" != "$(hash_file "$src")" ]]; then
    save_target "$marker"
    hash_file "$src" > "$marker"
    chmod 600 "$marker"
  fi
done
trap - EXIT
echo "Applied; previous targets (if any): $RUN_BACKUP_DIR"
