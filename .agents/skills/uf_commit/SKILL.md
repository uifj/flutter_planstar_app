---
name: uf_commit
description: 'Use this skill when the user wants to make a Git commit or split changes into more than one commit. Also use it when the user types "/commit" or asks for a conventional commit. The skill examines the diff, stages related files, writes a Conventional Commits message, and runs git commit. Do not use it when the user wants only a commit message and no commit, nor to push, open a pull request, rebase, or change history.'
license: MIT
compatibility: 'Requires Git. The `--resolved` option of `git add` requires Git 2.56 or later; older versions use the `git diff --check` fallback in step 3.'
allowed-tools: shell(git:*)
---

# Git Commit with Conventional Commits

提交格式遵循 [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)。
本技能与项目无关：语言、scope 命名、提交前检查命令等仓库口径以根目录 `AGENTS.md` 为准；
不一致时用仓库规则。

## Message Format

```text
<type>(<scope>): <summary>

<body>

<footer>
```

- scope / body / footer 可选；无 scope 写 `<type>: <summary>`。
- summary 用祈使句（"add" 而非 "added"），首行 ≤72 字符，句末不加句号。
- body 写「改了什么 + 为什么」。
- footer 每条 `Token: value` 或 `Token #value`，token 内空格用 `-`。

## Types

`feat` / `fix` / `docs` / `style` / `refactor` / `perf` / `test` / `build` / `ci` / `chore` / `revert`。
仓库自带列表时用仓库的。

## Breaking Changes

冒号前加 `!`，或加 `BREAKING CHANGE:` footer（大写）。

```text
feat(api)!: remove the v1 endpoints

BREAKING CHANGE: Clients must use the v2 endpoints.
```

## Workflow

### 1. Read the repository rules

- `AGENTS.md` 的提交规范（语言、scope、提交前必须通过的检查）。
- commitlint 配置 / `CONTRIBUTING.md`。
- 最近提交风格：`git log --oneline -10`。

仓库规则与本技能冲突时，用仓库规则。

### 2. Examine the changes

```bash
git status --porcelain
git diff --staged
git diff
```

没有变更时先做第 3 步开头的检查：发现 `MERGE_HEAD` 才继续，否则把 `git status --long` 给用户看，
**不造空提交**。

### 3. Stage the files

先查是否有进行中的操作，逐条单独执行，不要用 `&&` 串联：

```bash
git rev-parse -q --verify --symbolic-full-name MERGE_HEAD
git rev-parse -q --verify --symbolic-full-name CHERRY_PICK_HEAD
git rev-parse -q --verify --symbolic-full-name REVERT_HEAD
git diff --name-only --diff-filter=U --no-relative
git status --long
```

**有进行中的操作或未合并文件**：不取消暂存、不拆提交（索引就是该操作的结果）。

- 报 rebase / am / cherry-pick / revert 进行中的，停下告知用户。
- 未合并文件只在其为普通文本冲突（`u UU N...` / `u AA N...`，模式 `100644`/`100755`/`000000`，
  且 diff 不含 `Binary files differ`）时自行解决；其余交用户裁决。
- Git ≥ 2.56 用 `git add --resolved -- <paths>`；旧版本逐个
  `git diff --check -- <path>` 后 `git add -- <path>`，出现 leftover conflict marker 就不暂存。
- 之后仍要列出其他改动与未跟踪文件，问用户是否属于本次提交，只暂存获批路径。

**无进行中操作**：一个逻辑改动一个提交。已暂存内容包含多个改动时，先
`git reset -q -- <其它文件>` 再暂存本组：

```bash
git add -- <path>
git add -- '*.test.*'
git add -- <dir>/
```

- glob 要加引号；不用 `git add -p` / `git add -i`（需要人工输入）。
- 严禁 `git add -A` / `git add .`；用 `git diff --staged --name-only` 复核。
- 不提交 `.env`、`credentials.json`、私钥等敏感文件；发现即停并提醒用户。

### 4. Write the message

从 diff 归纳：type（改动性质）、scope（受影响模块/区域）、summary（一行说清改了什么）。
按仓库 `AGENTS.md` 决定摘要语言（例如中文）。

### 5. Commit

存在 `MERGE_HEAD` / `CHERRY_PICK_HEAD` / `REVERT_HEAD` 时，执行 `git commit --no-edit`，
不带路径、不带 `--cleanup`，保留 Git 生成的消息。

其余情况一段一个 `-m`（Git 自动加空行）：

```bash
git commit -m "feat(auth): add token refresh"
git commit -m "fix(parser): accept empty input" -m "An empty file caused a crash." -m "Closes: #123"
```

长消息先写入临时文件（UTF-8 无 BOM），再 `git commit -F <file>`。

### 6. Make sure that the commit is correct

```bash
git log -1 --stat --first-parent
git status --porcelain
```

输出 commit hash 与 message；若本次修复登记了决策记录，提示回填 commit 号。

## Safety Rules

- 不改 Git 配置。
- 用户没明确要求就不用 `--no-verify`。
- 钩子失败 ⇒ 提交没发生：修问题、重新暂存、重跑同一条 `git commit`；**不要 `--amend`**。
- 用户没明确要求就不改写历史、不 push、不 force push 到默认分支。
