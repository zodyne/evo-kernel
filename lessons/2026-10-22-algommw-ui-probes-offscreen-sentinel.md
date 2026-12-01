---
id: algommw-ui-probes-offscreen-sentinel
type: lesson
status: candidate
scope: project:algommw
domain: qt-gui
tags: [algommw, pyside6, ui-probe, offscreen, acceptance-gate]
triggers:
  - "改完 algommw 的 python/viz/ui/（壳/工作台/六屏）想验收，手上没有显示器或不想起 GUI"
  - "只跑了 python3 -m pytest python/tests/py 全绿就写『界面验收通过』（失败信号：PROBE_OK/SCREENS_OK 一行都没有）"
  - "要确认工作台的设置往返（当前屏/抽屉/宽度/分栏/几何/主题偏好）没坏"
  - "阶段复核要一次跑齐 UI 探针 + pytest + ctest + 两条 --check，不知道探针入口叫什么"
  - "探针输出里出现 qt.qpa.fonts missing font family \"Sans Serif\"，怀疑探针失败（失败信号）"
created: 2026-10-22
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:b971f5eb-d9db-4f5c-9151-a400f604f491
last_verified: 2026-10-22
superseded_by: null
schema_version: 1
related: [pyside-probe-script-needs-qapplication, pyside6-interpreter-exit-segv-os-exit, algommw-viz-check-offline-full-chain, gui-entry-check-mode-headless-gate]
---

# algommw 的 UI 验收是三条离屏探针（uiprobe / uiprobeworkbench / uiproscreens），以 PROBE_OK / SCREENS_OK 收口

## 主张

algommw 的界面层有三条独立的 offscreen 探针，跑法固定为
`PYTHONPATH=python QT_QPA_PLATFORM=offscreen python3 python/tests/py/<探针>.py`：

| 探针 | 覆盖 | 成功标志 |
|---|---|---|
| `uiprobe.py` | 壳 / 视图层（P1 的 state+views+screens 结构、主题） | 退出码 0 |
| `uiprobeworkbench.py` | 工作台 + 设置往返（当前屏 / 抽屉 / 宽度 / 分栏 / 几何 / 主题偏好） | 打印 `PROBE_OK` |
| `uiproscreens.py` | 六屏 | 打印 `SCREENS_OK` |

`pytest python/tests/py` 与 `ctest` 都不构造完整 QApplication 壳，覆盖不到这三条探针的断言面；
阶段复核要把它们与其它门放在同一批里跑，并收成一行退出码（本次见过
`screens=0 pytest=0 ctest=0 sr61=0 afm761=0`、`pytest=0 probe=0 perf=0 ctest=0 sr61=0 afm761=0`）。
探针非 0 就是界面层回归，不能拿 pytest 全绿顶替。

## 为什么

UI 全面重写期间真正会被改坏的是「壳能起来 + 设置往返不丢状态 + 六屏都能装配」，
这些只有真正构造 widget 并走一遍状态切换才观察得到；pytest 用例集中在 state/truth/doa/pipeline 这类
数据与模型层（本次被反复单跑的 teststate/testdoa/testpipeline/testsim），全绿不代表工作台还能开。
本次每个阶段（P1、P4b2、P6b2、P7 终验）都用这三条探针收口，且探针输出里的
`设置往返: … OK PROBE_OK` 明确写出它核了哪几项设置。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- `$ cd /Users/zodyne/Dev/algommw && PYTHONPATH=python QT_QPA_PLATFORM=offscreen python3 python/tests/py/uiprobe.py 2>&1; echo "exit=$?"`
  ↳ `qt.qpa.fonts: Populating font family aliases took 94 ms. Replace uses of missing font family "Sans Serif" with one that …`
- `$ cd /Users/zodyne/Dev/algommw && PYTHONPATH=python QT_QPA_PLATFORM=offscreen python3 python/tests/py/uiprobeworkbench.py > /tmp/p4b2-review-probe.log 2>&1; …`
- P4b2 复核日志（同一批跑的探针 + 截图哈希）：
  ↳ `--- UI probes --- 设置往返: 当前屏/抽屉/宽度/分栏/几何/主题偏好 OK PROBE_OK  SCREENS_OK --- screenshot sha256（应与 P7 一致）--- dff2cc44762434c4…`
- `$ cd /Users/zodyne/Dev/algommw && PYTHONPATH=python QT_QPA_PLATFORM=offscreen python3 python/tests/py/uiproscreens.py > /tmp/p7-final-screens.log 2>&1; …`
  ↳ `screens=0 pytest=0 ctest=0 sr61=0 afm761=0  SCREENS_OK …`
- P1 复核日志里探针与 pytest 同批：`--- durable probe (main session, python/tests/py/uiprobe.py) ---`；
  P6b2 聚合行：`pytest=0 probe=0 perf=0 ctest=0 sr61=0 afm761=0`。

## 边界 / 反例

- 探针输出首行的 `qt.qpa.fonts: … missing font family "Sans Serif"` 是 offscreen 环境缺字体族的噪声：
  本次 uiprobe 与 uiproscreens 都打了它，探针仍 `PROBE_OK` / `SCREENS_OK` / 退出码 0。看到它就判失败是误报。
- 探针名与哨兵串是 2026-10-20/21 那次仓库状态的快照；改名后用 `python/tests/py/*probe*.py` 重新定位，别按本条硬编码路径。
- 切片只保留了探针输出的首行与末尾片段（长输出被截断），每支探针完整的断言清单要读脚本本身；
  本条只断言「这三支是本次实际跑过的 UI 验收面、哨兵是它们各自的成功标志」。
- P4b2 日志里写了截图 `sha256（应与 P7 一致）`，但切片只留下本次的 `dff2cc44…`，没有 P7 侧的值——
  不能据此断言「视觉零回归已经证明」。截图哈希是否可作判据要看两次跑出的完整值。
- 三支探针跑绿只说明壳/工作台/六屏能构造并走完设置往返，**不等于**渲染内容正确
  （离屏渲染正确性另见 `cocoa-platform-verify-gl-render-errors`）。

## 失败信号（未来命中即该想起本条）

- 改完 `python/viz/ui/` 只跑 `python3 -m pytest python/tests/py -q` 全绿，就在汇报里写「界面验收通过」。
- 阶段证据里没有任何 `PROBE_OK` / `SCREENS_OK` 行，却声称工作台、六屏、设置往返已复核。
- 用「起 GUI 肉眼点一遍」代替这三条探针作为收口判据。
