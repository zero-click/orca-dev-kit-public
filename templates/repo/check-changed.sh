#!/usr/bin/env bash
# 秒级定向快检脚本模板（check-changed.sh · macOS Bash 3.2+ 兼容）
# 用法：./scripts/check-changed.sh [--base <git-ref>]
# 目标：准确收集相对基线、暂存区、工作区和未跟踪的变更文件（含删除与冲突检测），
#       完整日志落唯一临时文件，stdout 只回传状态与报错/尾部摘要，防止刷爆上下文。

set -uo pipefail

BASE_REF=""
EXPLICIT_BASE=0
LOG_DIR="${TMPDIR:-/tmp}/orca-check-logs"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base)
      if [[ $# -lt 2 || -z "${2:-}" ]]; then
        echo "ERROR: --base requires a non-empty git ref." >&2
        exit 2
      fi
      BASE_REF="$2"
      EXPLICIT_BASE=1
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--base <git-ref>]"
      echo "Runs fast targeted checks on changed files and prints a compact summary."
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

# 必须处于真实的 Git 工作树内（排除 .git 目录与非 Git 目录）
IN_WORKTREE="$(git rev-parse --is-inside-work-tree 2>/dev/null || true)"
if [[ "$IN_WORKTREE" != "true" ]]; then
  echo "FAIL: current directory is not inside a git working tree." >&2
  exit 2
fi

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "FAIL: could not determine git repository root." >&2
  exit 2
}
cd "$REPO_ROOT" || exit 2

# 校验或解析基线 commit
HAS_HEAD=0
if git rev-parse --verify --quiet HEAD >/dev/null 2>&1; then
  HAS_HEAD=1
fi

if [[ $EXPLICIT_BASE -eq 1 ]]; then
  if ! git rev-parse --verify --quiet "${BASE_REF}^{commit}" >/dev/null 2>&1; then
    echo "FAIL: invalid --base commit ref: $BASE_REF" >&2
    exit 2
  fi
  if [[ $HAS_HEAD -eq 1 ]] && ! git merge-base "$BASE_REF" HEAD >/dev/null 2>&1; then
    echo "FAIL: no merge-base between $BASE_REF and HEAD" >&2
    exit 2
  fi
else
  if git rev-parse --verify --quiet "origin/main^{commit}" >/dev/null 2>&1; then
    BASE_REF="origin/main"
  elif git rev-parse --verify --quiet "main^{commit}" >/dev/null 2>&1; then
    BASE_REF="main"
  elif [[ $HAS_HEAD -eq 1 ]]; then
    BASE_REF="HEAD"
  fi
fi

mkdir -p "$LOG_DIR" || {
  echo "FAIL: cannot create log directory: $LOG_DIR" >&2
  exit 2
}
LOG_FILE="$(mktemp "$LOG_DIR/check-changed-XXXXXX")" || {
  echo "FAIL: cannot create log file in $LOG_DIR" >&2
  exit 2
}

# 1. 先检查未解决的合并冲突（U）
UNMERGED_FILES=()
while IFS= read -r -d '' f; do
  [[ -n "$f" ]] && UNMERGED_FILES+=("$f")
done < <(git diff --name-only --diff-filter=U -z)
if [[ ${#UNMERGED_FILES[@]} -gt 0 ]]; then
  echo "FAIL: unresolved git merge conflicts detected:"
  for f in "${UNMERGED_FILES[@]}"; do
    echo "  - $f"
  done
  rm -f "$LOG_FILE"
  exit 1
fi

# 2. 安全收集变更文件（ACMR）与删除文件（D），保留空格与特殊字符
CHANGED_FILES=()
DELETED_FILES=()

add_unique() {
  local arr_name="$1"
  local item="$2"
  [[ -z "$item" ]] && return 0
  local existing
  if [[ "$arr_name" == "CHANGED" ]]; then
    for existing in "${CHANGED_FILES[@]+"${CHANGED_FILES[@]}"}"; do
      [[ "$existing" == "$item" ]] && return 0
    done
    CHANGED_FILES+=("$item")
  else
    for existing in "${DELETED_FILES[@]+"${DELETED_FILES[@]}"}"; do
      [[ "$existing" == "$item" ]] && return 0
    done
    DELETED_FILES+=("$item")
  fi
}

collect_git_nul() {
  local bucket="$1"
  shift
  local tmp_list
  tmp_list="$(mktemp)" || exit 2
  if ! "$@" >"$tmp_list" 2>>"$LOG_FILE"; then
    rm -f "$tmp_list"
    echo "FAIL: git command failed: $* (see $LOG_FILE)" >&2
    exit 2
  fi
  local item
  while IFS= read -r -d '' item; do
    add_unique "$bucket" "$item"
  done <"$tmp_list"
  rm -f "$tmp_list"
}

if [[ -n "$BASE_REF" && $HAS_HEAD -eq 1 ]]; then
  collect_git_nul CHANGED git diff --name-only --diff-filter=ACMR -z "${BASE_REF}...HEAD"
  collect_git_nul DELETED git diff --name-only --diff-filter=D -z "${BASE_REF}...HEAD"
fi
collect_git_nul CHANGED git diff --cached --name-only --diff-filter=ACMR -z
collect_git_nul DELETED git diff --cached --name-only --diff-filter=D -z
collect_git_nul CHANGED git diff --name-only --diff-filter=ACMR -z
collect_git_nul DELETED git diff --name-only --diff-filter=D -z
collect_git_nul CHANGED git ls-files --others --exclude-standard -z

CHANGED_COUNT=${#CHANGED_FILES[@]}
DELETED_COUNT=${#DELETED_FILES[@]}

if [[ $CHANGED_COUNT -eq 0 && $DELETED_COUNT -eq 0 ]]; then
  rm -f "$LOG_FILE"
  echo "PASS: no changed or deleted files detected (base=${BASE_REF:-working-tree})."
  exit 0
fi

echo "INFO: checking ${CHANGED_COUNT} changed, ${DELETED_COUNT} deleted file(s) (base=${BASE_REF:-working-tree})"

FAILED=0

run_step() {
  local label="$1"
  shift
  {
    echo "===== STEP: ${label} ====="
    echo "CMD: $*"
  } >>"$LOG_FILE" || {
    echo "FAIL: cannot write to log file: $LOG_FILE" >&2
    exit 2
  }

  local step_out
  step_out="$(mktemp)" || exit 2
  "$@" >"$step_out" 2>&1
  local rc=$?
  cat "$step_out" >>"$LOG_FILE" || {
    rm -f "$step_out"
    echo "FAIL: cannot append to log file: $LOG_FILE" >&2
    exit 2
  }

  if [[ $rc -eq 0 ]]; then
    echo "PASS [${label}]"
  else
    FAILED=1
    echo "FAIL [${label}] (exit=${rc})"
    local err_lines
    err_lines="$(grep -nE 'FAIL|ERROR|Error|✗|✖|Exception' "$step_out" | head -n 15 || true)"
    if [[ -n "$err_lines" ]]; then
      echo "--- matched errors ---"
      printf '%s\n' "$err_lines"
    fi
    echo "--- tail (last 20 lines) ---"
    tail -n 20 "$step_out"
  fi
  rm -f "$step_out"
}

# --- 按项目技术栈取消注释或替换为真实快检命令（所有数组均安全带引号与 ./ 前缀）---

# 示例 1：Node / TypeScript 项目
# TS_FILES=()
# for f in "${CHANGED_FILES[@]+"${CHANGED_FILES[@]}"}"; do
#   case "$f" in
#     *.ts|*.tsx|*.js|*.jsx|*.mjs|*.cjs) [[ -f "./$f" ]] && TS_FILES+=("./$f") ;;
#   esac
# done
# if [[ ${#TS_FILES[@]} -gt 0 || $DELETED_COUNT -gt 0 ]]; then
#   run_step "typecheck" pnpm typecheck
# fi
# if [[ ${#TS_FILES[@]} -gt 0 ]]; then
#   run_step "lint-changed" pnpm eslint -- "${TS_FILES[@]}"
#   run_step "test-related" pnpm vitest related --run "${TS_FILES[@]}"
# fi

# 示例 2：Python 项目
# PY_FILES=()
# for f in "${CHANGED_FILES[@]+"${CHANGED_FILES[@]}"}"; do
#   case "$f" in *.py) [[ -f "./$f" ]] && PY_FILES+=("./$f") ;; esac
# done
# if [[ ${#PY_FILES[@]} -gt 0 ]]; then
#   run_step "ruff" ruff check -- "${PY_FILES[@]}"
#   run_step "pytest" pytest -q --maxfail=3
# fi

# 3. 冲突标记成组检查（需同时出现 <<<<<<<、=======、>>>>>>>，避免误报 Markdown 二级标题 =======）
check_conflict_markers() {
  local found=0
  local f rc1 rc2 rc3
  for f in "${CHANGED_FILES[@]+"${CHANGED_FILES[@]}"}"; do
    [[ -f "./$f" ]] || continue
    grep -qE '^<<<<<<<' "./$f" 2>/dev/null; rc1=$?
    if [[ $rc1 -ge 2 ]]; then
      echo "ERROR reading ./$f (grep exit=$rc1)"
      return 2
    fi
    [[ $rc1 -ne 0 ]] && continue
    grep -qE '^=======$' "./$f" 2>/dev/null; rc2=$?
    grep -qE '^>>>>>>>' "./$f" 2>/dev/null; rc3=$?
    if [[ $rc2 -ge 2 || $rc3 -ge 2 ]]; then
      echo "ERROR reading ./$f"
      return 2
    fi
    if [[ $rc2 -eq 0 && $rc3 -eq 0 ]]; then
      echo "Conflict marker block in ./$f"
      found=1
    fi
  done
  return $found
}

if [[ $CHANGED_COUNT -gt 0 ]]; then
  run_step "conflict-markers" check_conflict_markers
fi

if [[ $DELETED_COUNT -gt 0 ]]; then
  echo "INFO: ${DELETED_COUNT} file(s) deleted; ensure dependent tests/typecheck are enabled above."
fi

if [[ $FAILED -ne 0 ]]; then
  echo "RESULT: FAILED (full log: ${LOG_FILE})"
  exit 1
fi

rm -f "$LOG_FILE"
echo "RESULT: PASS (${CHANGED_COUNT} changed, ${DELETED_COUNT} deleted)"
exit 0
