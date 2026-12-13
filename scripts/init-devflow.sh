#!/usr/bin/env bash
# 将 DevFlow 多模型身份工作流无损接入目标项目（零绝对路径：同步轻量准则至项目内 .devflow/ 并幂等合并 AGENTS.md / CLAUDE.md）
set -euo pipefail

PROJECT_PATH="${1:-$(pwd)}"
TRACK_IN_GIT="${2:-}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HUB_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

mkdir -p "$PROJECT_PATH"
TARGET_ROOT="$(cd "$PROJECT_PATH" && pwd)"

if [ "$TARGET_ROOT" = "$HUB_DIR" ]; then
  echo "错误：目标项目路径不能是 devflow-hub 母库自身！" >&2
  exit 1
fi

# 1. 同步核心准则资产至项目内 .devflow/
LOCAL_DEVFLOW="$TARGET_ROOT/.devflow"
mkdir -p "$LOCAL_DEVFLOW"
for f in PROTOCOL.md README.md CHANGELOG.md; do
  [ -f "$HUB_DIR/$f" ] && cp "$HUB_DIR/$f" "$LOCAL_DEVFLOW/$f"
done
for d in roles playbooks templates; do
  rm -rf "$LOCAL_DEVFLOW/$d"
  cp -R "$HUB_DIR/$d" "$LOCAL_DEVFLOW/$d"
done
echo "[SYNC] 已同步准则镜像至项目内相对目录: .devflow/"

# 2. 默认将 /.devflow/ 加入 .gitignore（除非第二个参数传入 --track-in-git）
if [ "$TRACK_IN_GIT" != "--track-in-git" ]; then
  GITIGNORE="$TARGET_ROOT/.gitignore"
  if [ -f "$GITIGNORE" ]; then
    if ! grep -Eq '^/?\.devflow/?[[:space:]]*$' "$GITIGNORE"; then
      printf '\n# DevFlow 本地工作流准则镜像\n/.devflow/\n' >> "$GITIGNORE"
      echo "[MERGE] 已在 .gitignore 末尾追加 /.devflow/ 忽略规则"
    fi
  else
    printf '# DevFlow 本地工作流准则镜像\n/.devflow/\n' > "$GITIGNORE"
    echo "[CREATE] 已创建 .gitignore 并忽略 /.devflow/"
  fi
fi

START_MARKER="<!-- DEVFLOW-HUB:START -->"
END_MARKER="<!-- DEVFLOW-HUB:END -->"

read -r -d '' DEVFLOW_BLOCK <<'EOF' || true
<!-- DEVFLOW-HUB:START -->
## DevFlow 多模型身份工作流协议

本项目开发型任务接入 **DevFlow 岗位契约协议**（本地协议目录：`.devflow/`，项目任务归档：`docs/devflow/`）。
> 若当前环境未挂载 `.devflow/` 目录（如外部克隆仓库），请忽略本节，直接遵循项目常规规范。

- **触发方式**：当用户指明身份（`Analyst` / `Architect` / `Planner` / `Builder` / `Auditor` / `Evolver`，或 `Analyst + Architect 连走`）时生效；日常普通问答不受限。
- **上岗必读**：
  1. 先读总纲 `.devflow/PROTOCOL.md`（同会话已读且未变可免重读，遵守冷/热会话增量装载规范）；
  2. 按被指派的身份读取对应岗位准则：
     - `Analyst`（需求官）→ `.devflow/roles/01-analyst.md`
     - `Architect`（架构师）→ `.devflow/roles/02-architect.md`
     - `Planner`（规划师）→ `.devflow/roles/03-planner.md`
     - `Builder`（执行官）→ `.devflow/roles/04-builder.md`
     - `Auditor`（审查官）→ `.devflow/roles/05-auditor.md`
     - `Evolver`（进化官）→ `.devflow/roles/06-evolver.md`
  3. 读取 `docs/devflow/project-profile.md` 及当前任务的 `00-state.md`，**回复首行必须输出含分支状态的握手回执**；按 `.devflow/playbooks/git-delivery.md` 在独立分支作业，严禁越界抢跑或私自合并/推送！
- **存量规则收编**：若本项目存在既有规范或 `project-profile.md` 待完善，按 `.devflow/playbooks/brownfield-onboard.md` 执行无损融合。
<!-- DEVFLOW-HUB:END -->
EOF

resolve_existing_file() {
  local dir="$1" preferred="$2" f base
  for f in "$dir"/*; do
    [ -f "$f" ] || continue
    base="$(basename "$f")"
    if [ "$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]')" = "$(printf '%s' "$preferred" | tr '[:upper:]' '[:lower:]')" ]; then
      printf '%s' "$f"
      return 0
    fi
  done
  return 1
}

merge_block() {
  local file="$1"
  if grep -qF "$START_MARKER" "$file"; then
    DEVFLOW_BLOCK="$DEVFLOW_BLOCK" START_M="$START_MARKER" END_M="$END_MARKER" python3 - "$file" <<'PY'
import os, re, sys
p = sys.argv[1]
txt = open(p, "r", encoding="utf-8").read()
pat = re.escape(os.environ["START_M"]) + r".*?" + re.escape(os.environ["END_M"])
out = re.sub(pat, lambda _: os.environ["DEVFLOW_BLOCK"], txt, flags=re.S)
open(p, "w", encoding="utf-8", newline="\n").write(out)
PY
    echo "[UPDATE] 已幂等更新协议锚点块（纯相对路径，保留原文）: $file"
  else
    printf '\n\n%s\n' "$DEVFLOW_BLOCK" >> "$file"
    echo "[MERGE] 已在原文件末尾无损追加协议块: $file"
  fi
}

AGENTS_FILE="$(resolve_existing_file "$TARGET_ROOT" "AGENTS.md" || true)"
CLAUDE_FILE="$(resolve_existing_file "$TARGET_ROOT" "CLAUDE.md" || true)"

if [ -z "$AGENTS_FILE" ] && [ -z "$CLAUDE_FILE" ]; then
  printf '# Project Agent Guidelines\n\n%s\n' "$DEVFLOW_BLOCK" > "$TARGET_ROOT/AGENTS.md"
  printf '@AGENTS.md\n' > "$TARGET_ROOT/CLAUDE.md"
  echo "[CREATE] 已生成 AGENTS.md 与 CLAUDE.md (@AGENTS.md 引用)"
elif [ -n "$AGENTS_FILE" ] && [ -z "$CLAUDE_FILE" ]; then
  merge_block "$AGENTS_FILE"
  printf '@%s\n' "$(basename "$AGENTS_FILE")" > "$TARGET_ROOT/CLAUDE.md"
elif [ -z "$AGENTS_FILE" ] && [ -n "$CLAUDE_FILE" ]; then
  merge_block "$CLAUDE_FILE"
  printf '> 项目既有工程与业务规范请同步遵循同目录下的 @%s\n\n%s\n' "$(basename "$CLAUDE_FILE")" "$DEVFLOW_BLOCK" > "$TARGET_ROOT/AGENTS.md"
else
  AGENTS_BASE="$(basename "$AGENTS_FILE")"
  CLAUDE_BASE="$(basename "$CLAUDE_FILE")"
  if [ "$(tr -d '[:space:]' < "$CLAUDE_FILE")" = "@$AGENTS_BASE" ]; then
    merge_block "$AGENTS_FILE"
  elif [ "$(tr -d '[:space:]' < "$AGENTS_FILE")" = "@$CLAUDE_BASE" ]; then
    merge_block "$CLAUDE_FILE"
  else
    merge_block "$AGENTS_FILE"
    merge_block "$CLAUDE_FILE"
  fi
fi

mkdir -p "$TARGET_ROOT/docs/devflow"
PROFILE_PATH="$TARGET_ROOT/docs/devflow/project-profile.md"
if [ ! -f "$PROFILE_PATH" ]; then
  cp "$HUB_DIR/templates/project-profile.template.md" "$PROFILE_PATH"
  echo "[CREATE] 已创建项目工程底座模板: docs/devflow/project-profile.md"
fi

echo ""
echo "✅ DevFlow 接入/同步完成（文档零绝对路径）！"
