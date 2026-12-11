---
id: onefile-exe-verify-bundled-deps-from-build-log
type: lesson
status: validated
scope: global
domain: packaging
tags: [pyinstaller, onefile, build-log, dependencies, verification]
triggers:
  - "PyInstaller 单文件 EXE 构建成功，准备只凭退出码 0 和 dist/ 里有产物就宣布打包可用"
  - "冻结包在目标机上启动报缺 Qt 插件 / 缺 cv2 / 缺 av，但构建日志从头到尾没被读回来看过（失败信号）"
  - "远端 Windows 打包日志几千行，只想确认关键运行时依赖（PyQt5 / PyAV / OpenCV）有没有真的被收进包"
  - "构建日志里出现 'Optional ... absent; excluding ...' 这类静默排除行，拿不准该不该算阻塞"
  - "onefile EXE 体积比预期小一截，怀疑漏打了依赖但构建没报错（失败信号）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235b2-ef8a-774c-89d3-4206318f14c9
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [pyinstaller-spec-validate-without-pyinstaller, pyinstaller-freeze-venv-system-site-offline, windowed-exe-log-smoke-needs-appdata-sandbox]
---

# 单文件 EXE 打包验收：回读构建日志里的 `Bundling ...` 段，而不是只看退出码 0

## 主张

远端 PyInstaller 出包后，验收动作要落在**构建日志的依赖段**上：把日志里的 `Bundling <库> ...` 行取出来，逐项确认关键运行时依赖（本例 `PyQt5` / `PyAV` / `OpenCV`）确实被 Analysis/bundle 阶段收进去；同时把同段里的 `Optional ... absent; excluding ...` 排除行一起读出来，作为「这个包缺了哪些可选功能」的已知偏差。退出码 0、`dist/*.exe` 存在、产物 SHA256 都有了，仍然**不说明依赖齐全**。

## 为什么

PyInstaller 把「缺依赖」分成两类，两类都不会让构建失败：一类是可选组件被静默排除（日志只写 `Optional ... absent; excluding ...`），另一类是 hook 没收集到但调用的模块是运行期才 import（构建期根本不执行到）。因此构建退出码、产物大小、产物哈希都只能证明「打包流程跑完了」，不能证明「打进去的东西是对的」。日志里的 `Bundling` 段是唯一在构建期就存在的、可机械断言的依赖清单——在远端把它切出来单独回传（本例用固定前缀标记 `BUILD_LOG_TEST_SECTION:`），比事后在目标机上撞一次崩溃便宜得多。

## 证据（切片命令 ↔ 结果）

- 远端构建日志位置（Windows 共享盘，本机可直接读）：
  `\\VBoxSvr\D_DRIVE\afm761-dev\viewer\.pytest_cache\remote-sync\exe-build.log`
- 本机只看日志尾部，先确认构建走到哪一步：
  `python3 - <<'PY' … sys.path.insert(0,'.pytest_cache/remote-sync'); import remote; remote.run(r'''…''')` ↳ `REMOTE_BUILD_LOG: …\exe-build.log  BUILD_LOG_LAST_100_LINES:`
- 抽出依赖段做断言（本条的核心动作）：
  ↳ `BUILD_LOG_TEST_SECTION:  Bundling PyQt5, PyAV 19.0.2 OpenCV 5.1.0  … Optional Offline ADC tools absent; excluding te…`
- 最终结论同时给了产物身份与配置一致性，而不只是「构建成功」：
  末条 assistant：「重新构建成功，退出码 0；runtime hook hash 与指定值一致。产物 `Z:\afm761-dev\viewer\dist\mmwave_pointcloud_viewer.exe`，141,117,634 字节，SHA256 `927d88d6…`」

## 边界 / 反例

- 日志段的措辞与 PyInstaller 版本绑定（`Bundling` / `Collecting` / `Analyzing`），换版本后关键词要重新定位；断言写成「命中 N 项关键依赖」而不是写死整行文本。
- 本条只证明打包期收集到了这些库，**不证明运行期能加载**：Qt 的 `platforms/` 插件、DLL 搜索路径、`av` 的 ffmpeg 二进制仍要启动冒烟（无 console 的 windowed EXE 启动无 stdout，见 related `windowed-exe-log-smoke-needs-appdata-sandbox`）。
- `Optional ... absent; excluding ...` 不一定是问题（可选离线分析组件没装是正常状态），但必须**显式记进交付说明**，否则用户点那个功能才报错，排查成本全落在对方。
- 远端日志在远端切段、只回传带固定前缀的标记行（本例 `BUILD_LOG_LAST_100_LINES:` / `BUILD_LOG_TEST_SECTION:`）；整份日志回传只会把上下文挤掉，断言也不需要全文。

## 失败信号

- 报告里只有「构建成功 / 退出码 0 / 产物大小」，没有任何一行来自构建日志的依赖清单。
- 目标机上一启动就报 `ImportError` 或找不到 `Qt platform plugin`，而构建日志从未被 grep 过。
- 交付说明里没提任何被排除的可选组件，但日志里出现过 `Optional ... absent; excluding ...`。
