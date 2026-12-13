<#
.SYNOPSIS
    将 DevFlow 多模型身份工作流无损接入目标项目（零绝对路径：同步轻量准则至项目内 .devflow/ 并幂等合并 AGENTS.md / CLAUDE.md）。
.PARAMETER ProjectPath
    目标业务项目根目录路径（支持相对路径或绝对路径，文档内永远只写入纯相对路径 .devflow/...）。
.PARAMETER TrackInGit
    可选开关：默认将 /.devflow/ 加入目标项目的 .gitignore（不污染公开业务仓库）；若希望将 .devflow/ 随业务仓库一起提交共享，传入 -TrackInGit。
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File "./scripts/init-devflow.ps1" -ProjectPath "../jarvis"
#>
param(
    [Parameter(Mandatory = $false)]
    [string]$ProjectPath = (Get-Location).Path,

    [Parameter(Mandatory = $false)]
    [switch]$TrackInGit
)

$ErrorActionPreference = "Stop"
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$HubDir = (Resolve-Path (Join-Path $ScriptDir "..")).Path

if (-not (Test-Path -LiteralPath $ProjectPath)) {
    New-Item -ItemType Directory -Path $ProjectPath -Force | Out-Null
}
$TargetRoot = (Resolve-Path -LiteralPath $ProjectPath).Path

if ($TargetRoot.TrimEnd('\','/') -ieq $HubDir.TrimEnd('\','/')) {
    throw "目标项目路径不能是 devflow-hub 母库自身，请指定业务项目目录。"
}

# 1. 同步核心准则资产至项目内 .devflow/（消除外部绝对路径依赖与跨工作区沙盒拦截）
$LocalDevFlowDir = Join-Path $TargetRoot ".devflow"
if (-not (Test-Path -LiteralPath $LocalDevFlowDir)) {
    New-Item -ItemType Directory -Path $LocalDevFlowDir -Force | Out-Null
}

foreach ($file in @("PROTOCOL.md", "README.md", "CHANGELOG.md")) {
    $src = Join-Path $HubDir $file
    if (Test-Path -LiteralPath $src) {
        Copy-Item -LiteralPath $src -Destination (Join-Path $LocalDevFlowDir $file) -Force
    }
}
foreach ($folder in @("roles", "playbooks", "templates")) {
    $srcDir = Join-Path $HubDir $folder
    $dstDir = Join-Path $LocalDevFlowDir $folder
    if (Test-Path -LiteralPath $dstDir) {
        Remove-Item -LiteralPath $dstDir -Recurse -Force
    }
    Copy-Item -LiteralPath $srcDir -Destination $dstDir -Recurse -Force
}
Write-Host "[SYNC] 已同步准则镜像至项目内相对目录: .devflow/" -ForegroundColor Cyan

# 2. 默认在 .gitignore 中忽略 /.devflow/（除非显式指定 -TrackInGit）
if (-not $TrackInGit) {
    $GitIgnorePath = Join-Path $TargetRoot ".gitignore"
    if (Test-Path -LiteralPath $GitIgnorePath) {
        $giRaw = [System.IO.File]::ReadAllText($GitIgnorePath, $Utf8NoBom) -replace "`r`n", "`n"
        if ($giRaw -notmatch "(?m)^/?\.devflow/?\s*$") {
            $giUpdated = $giRaw.TrimEnd() + "`n`n# DevFlow 本地工作流准则镜像`n/.devflow/`n"
            [System.IO.File]::WriteAllText($GitIgnorePath, $giUpdated, $Utf8NoBom)
            Write-Host "[MERGE] 已在 .gitignore 末尾追加 /.devflow/ 忽略规则" -ForegroundColor Green
        }
    } else {
        [System.IO.File]::WriteAllText($GitIgnorePath, "# DevFlow 本地工作流准则镜像`n/.devflow/`n", $Utf8NoBom)
        Write-Host "[CREATE] 已创建 .gitignore 并忽略 /.devflow/" -ForegroundColor Green
    }
}

# 3. 构造 100% 纯相对路径的协议挂载块（绝不包含任何本机绝对路径）
$StartMarker = "<!-- DEVFLOW-HUB:START -->"
$EndMarker   = "<!-- DEVFLOW-HUB:END -->"

$DevFlowBlock = @"
$StartMarker
## DevFlow 多模型身份工作流协议

本项目开发型任务接入 **DevFlow 岗位契约协议**（本地协议目录：``.devflow/``，项目任务归档：``docs/devflow/``）。
> 若当前环境未挂载 ``.devflow/`` 目录（如外部克隆仓库），请忽略本节，直接遵循项目常规规范。

- **触发方式**：当用户指明身份（``Analyst`` / ``Architect`` / ``Planner`` / ``Builder`` / ``Auditor`` / ``Evolver``，或 ``Analyst + Architect 连走``）时生效；日常普通问答不受限。
- **上岗必读**：
  1. 先读总纲 ``.devflow/PROTOCOL.md``（同会话已读且未变可免重读，遵守冷/热会话增量装载规范）；
  2. 按被指派的身份读取对应岗位准则：
     - ``Analyst``（需求官）→ ``.devflow/roles/01-analyst.md``
     - ``Architect``（架构师）→ ``.devflow/roles/02-architect.md``
     - ``Planner``（规划师）→ ``.devflow/roles/03-planner.md``
     - ``Builder``（执行官）→ ``.devflow/roles/04-builder.md``
     - ``Auditor``（审查官）→ ``.devflow/roles/05-auditor.md``
     - ``Evolver``（进化官）→ ``.devflow/roles/06-evolver.md``
  3. 读取 ``docs/devflow/project-profile.md`` 及当前任务的 ``00-state.md``，**回复首行必须输出含分支状态的握手回执**；按 ``.devflow/playbooks/git-delivery.md`` 在独立分支作业，严禁越界抢跑或私自合并/推送！
- **存量规则收编**：若本项目存在既有规范或 ``project-profile.md`` 待完善，按 ``.devflow/playbooks/brownfield-onboard.md`` 执行无损融合。
$EndMarker
"@ -replace "`r`n", "`n"

function Resolve-ExistingFile([string]$Dir, [string]$PreferredName) {
    $items = Get-ChildItem -LiteralPath $Dir -File -Force -ErrorAction SilentlyContinue
    foreach ($item in $items) {
        if ($item.Name.Equals($PreferredName, [System.StringComparison]::OrdinalIgnoreCase)) {
            return $item.FullName
        }
    }
    return $null
}

function Merge-DevFlowBlock([string]$FilePath, [string]$Block) {
    $raw = [System.IO.File]::ReadAllText($FilePath, $Utf8NoBom)
    $normalized = $raw -replace "`r`n", "`n"
    $pattern = "(?s)$([regex]::Escape($StartMarker)).*?$([regex]::Escape($EndMarker))"

    if ($normalized -match $pattern) {
        $safeBlock = $Block.Replace('$', '$$')
        $updated = [regex]::Replace($normalized, $pattern, $safeBlock)
        [System.IO.File]::WriteAllText($FilePath, $updated, $Utf8NoBom)
        Write-Host "[UPDATE] 已幂等更新协议锚点块（纯相对路径，保留原文）: $FilePath" -ForegroundColor Cyan
    } else {
        $trimmed = $normalized.TrimEnd()
        $updated = if ([string]::IsNullOrWhiteSpace($trimmed)) { "$Block`n" } else { "$trimmed`n`n$Block`n" }
        [System.IO.File]::WriteAllText($FilePath, $updated, $Utf8NoBom)
        Write-Host "[MERGE] 已在原文件末尾无损追加协议块: $FilePath" -ForegroundColor Green
    }
}

$AgentsFile = Resolve-ExistingFile $TargetRoot "AGENTS.md"
$ClaudeFile = Resolve-ExistingFile $TargetRoot "CLAUDE.md"
$HadExistingRules = ($null -ne $AgentsFile) -or ($null -ne $ClaudeFile)

# 4. 智能融合 AGENTS.md 与 CLAUDE.md
if (-not $AgentsFile -and -not $ClaudeFile) {
    $NewAgents = Join-Path $TargetRoot "AGENTS.md"
    $NewClaude = Join-Path $TargetRoot "CLAUDE.md"
    [System.IO.File]::WriteAllText($NewAgents, "# Project Agent Guidelines`n`n$DevFlowBlock`n", $Utf8NoBom)
    [System.IO.File]::WriteAllText($NewClaude, "@AGENTS.md`n", $Utf8NoBom)
    Write-Host "[CREATE] 已生成 AGENTS.md 与 CLAUDE.md (@AGENTS.md 引用)" -ForegroundColor Green
}
elseif ($AgentsFile -and -not $ClaudeFile) {
    Merge-DevFlowBlock $AgentsFile $DevFlowBlock
    $AgentsBaseName = Split-Path -Leaf $AgentsFile
    $NewClaude = Join-Path $TargetRoot "CLAUDE.md"
    [System.IO.File]::WriteAllText($NewClaude, "@$AgentsBaseName`n", $Utf8NoBom)
    Write-Host "[CREATE] 已生成 CLAUDE.md -> @$AgentsBaseName" -ForegroundColor Green
}
elseif (-not $AgentsFile -and $ClaudeFile) {
    Merge-DevFlowBlock $ClaudeFile $DevFlowBlock
    $ClaudeBaseName = Split-Path -Leaf $ClaudeFile
    $NewAgents = Join-Path $TargetRoot "AGENTS.md"
    $AgentsContent = "> 项目既有工程与业务规范请同步遵循同目录下的 @$ClaudeBaseName`n`n$DevFlowBlock`n"
    [System.IO.File]::WriteAllText($NewAgents, $AgentsContent, $Utf8NoBom)
    Write-Host "[CREATE] 已生成 AGENTS.md（关联既有 @$ClaudeBaseName 并挂载 DevFlow）" -ForegroundColor Green
}
else {
    $AgentsText = [System.IO.File]::ReadAllText($AgentsFile, $Utf8NoBom)
    $ClaudeText = [System.IO.File]::ReadAllText($ClaudeFile, $Utf8NoBom)
    $AgentsBase = Split-Path -Leaf $AgentsFile
    $ClaudeBase = Split-Path -Leaf $ClaudeFile

    if ($ClaudeText.Trim() -eq "@$AgentsBase") {
        Merge-DevFlowBlock $AgentsFile $DevFlowBlock
        Write-Host "[SKIP] $ClaudeBase 已引用 @$AgentsBase，无需重复写入" -ForegroundColor DarkGray
    }
    elseif ($AgentsText.Trim() -eq "@$ClaudeBase") {
        Merge-DevFlowBlock $ClaudeFile $DevFlowBlock
        Write-Host "[SKIP] $AgentsBase 已引用 @$ClaudeBase，无需重复写入" -ForegroundColor DarkGray
    }
    else {
        Merge-DevFlowBlock $AgentsFile $DevFlowBlock
        Merge-DevFlowBlock $ClaudeFile $DevFlowBlock
    }
}

# 5. 初始化 docs/devflow/project-profile.md（若已存在绝不覆盖）
$DevFlowDocsDir = Join-Path $TargetRoot "docs\devflow"
if (-not (Test-Path -LiteralPath $DevFlowDocsDir)) {
    New-Item -ItemType Directory -Path $DevFlowDocsDir -Force | Out-Null
}
$ProfilePath = Join-Path $DevFlowDocsDir "project-profile.md"
$TemplateProfile = Join-Path $HubDir "templates\project-profile.template.md"

if (Test-Path -LiteralPath $ProfilePath) {
    Write-Host "[SKIP] docs/devflow/project-profile.md 已存在，保留原文件不覆盖" -ForegroundColor DarkGray
} else {
    $tpl = [System.IO.File]::ReadAllText($TemplateProfile, $Utf8NoBom) -replace "`r`n", "`n"
    [System.IO.File]::WriteAllText($ProfilePath, $tpl, $Utf8NoBom)
    Write-Host "[CREATE] 已创建项目工程底座模板: docs/devflow/project-profile.md" -ForegroundColor Green
}

$OtherRuleFiles = @("GEMINI.md", ".cursorrules", ".github/copilot-instructions.md") | Where-Object {
    Test-Path -LiteralPath (Join-Path $TargetRoot $_)
}

Write-Host "`n✅ DevFlow 接入/同步完成（文档零绝对路径）！" -ForegroundColor Green
if ($HadExistingRules -or $OtherRuleFiles.Count -gt 0) {
    Write-Host "💡 若首次接入存量项目，可发送以下收编口令：" -ForegroundColor Yellow
    Write-Host "   按 AGENTS.md 挂载的 DevFlow 协议，请读取 .devflow/playbooks/brownfield-onboard.md，扫描本项目现有配置与规则，完成无损收编并补全 docs/devflow/project-profile.md。" -ForegroundColor White
}
