---
id: node-playwright-global-node-path
type: lesson
status: candidate
scope: global
domain: macos-tooling
tags: [playwright, node, NODE_PATH, headless, macos, npm-global, chrome]
triggers:
  - "macOS 上想用无头浏览器验证 HTML/截图，脚本硬编码 /Applications/Google Chrome.app（失败信号：No such file or directory）"
  - "python -c 'import playwright' 报 ModuleNotFoundError，但 which playwright 指向 /opt/homebrew/bin/playwright"
  - "node 脚本 require('playwright') 报 Cannot find module，页面验证脚本跑不起来"
  - "要在本机批量跑「加载页面 → 收集 console error → 截图/量溢出」的 node 脚本"
  - "想确认本机无头浏览器到底装在哪、node 脚本用哪条命令才跑得起来"
created: 2026-10-15
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:e4dfee51-d62d-4013-b7bf-31d5a58dbcd6
last_verified: 2026-10-15
superseded_by: null
schema_version: 1
related: [playwright-chromium-arm64-binary-path, headless-chromium-page-verify-console-overflow, epub-mathml-render-probe-via-headless-chrome]
---

# 本机没有 Chrome.app / python playwright，node 脚本走 `NODE_PATH=$(npm root -g)` 用全局 npm playwright

**主张**：这台 macOS 上 `/Applications/Google Chrome.app`、`google-chrome`、python 的 `playwright` 模块都不存在；可用的无头浏览器是全局 npm 装的 `playwright`（`/opt/homebrew/bin/playwright`），node 脚本用 `NODE_PATH=$(npm root -g) node ...` 才能 `require('playwright')` 成功并加载页面。

**为什么**：两个默认假设都会失败——硬编码 Chrome.app 路径的脚本报 `No such file or directory`；python 侧 `import playwright` 报 `ModuleNotFoundError`。全局 npm 包不在 node 默认解析路径上，得靠 `NODE_PATH` 指到 `npm root -g` 才能被 `require` 到。本会话后续所有页面取证脚本（over.js / over2.js / pcheck.js / pshot.js / chk.js）都靠这条路径跑通。

**证据（切片命令 ↔ 结果）**
- `CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"` → `ls: /Applications/Google Chrome.app/Contents/MacOS/Google Chrome: No such file or directory (eval):4: command not found:`（命令没有执行）。
- `ls /Applications | grep -iE "chrom|edge|brave|arc|firefox|vivaldi|opera" ; which chromium chromium-browser playwright google-chrome ; python…` → `chromium not found chromium-browser not found /opt/homebrew/bin/playwright google-chrome not found ModuleNotFoundError:`（Chrome 系浏览器缺失，playwright CLI 在 Homebrew bin 下，python import 失败）。
- `NODE_PATH=$(npm root -g) node -e "require(…"` → `pw ok {"n":10,"err":[]}`（require 成功且无错误）。
- 之后 `over.js`/`over2.js`/`pcheck.js`/`pshot.js`/`chk.js` 均用同一环境跑出页面数据（`MJX-CONTAINER.MathJax# right=496 w=431 …`、`d {"sw":1200,"cw":1200,...}`、`pf_d_1.png …` 等）。

**边界 / 反例**
- 这是本机（2026-10-15）的环境快照：装了 Chrome、或装了 python 版 playwright、或改用 `npx playwright` 的机器，结论不同。
- 只验证了 `require()`（CJS）路径；ESM `import` 是否同样吃 `NODE_PATH` 未验证。
- 全局包能被 require ≠ 浏览器二进制已装好；本次 launch 成功说明本机浏览器二进制在位，换机器仍要确认。
- `NODE_PATH=$(npm root -g)` 指到的是全局 node_modules 根；有多个 node 版本/管理器（nvm 等）时要确认 `npm root -g` 与 playwright 安装位置一致。

**失败信号（未来命中即该想起本条）**
- 无头验证脚本里出现 `/Applications/Google Chrome.app/...: No such file or directory`。
- `ModuleNotFoundError: No module named 'playwright'`，同时 `which playwright` 有输出。
- `Cannot find module 'playwright'`，但 `playwright --version` 能跑。
