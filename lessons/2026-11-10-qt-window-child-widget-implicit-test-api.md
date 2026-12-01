---
id: qt-window-child-widget-implicit-test-api
type: lesson
status: candidate
scope: global
domain: qt-gui
tags: [qt, pyside6, refactor, test-coupling, gui-probe, perf-harness]
triggers:
  - "重构 PySide6/Qt 主窗口，替换或删除某个子控件（下拉框、滑块、按钮）"
  - "GUI 探针或性能脚本报 AttributeError: 'MainWindow' object has no attribute '<控件名>'（失败信号）"
  - "只改了 python/viz/ui/ 就认为 UI 重构完成，没有查 python/tests 与 perf 脚本"
  - "测试/基准脚本用 window.<子控件>.setValue / setCurrentText 驱动界面"
  - "想把测试里对子控件的直接访问收成窗口级语义方法"
created: 2026-11-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:313900f4-8bfc-4c4a-8a42-9aa34e28f994
last_verified: 2026-11-10
superseded_by: null
schema_version: 1
related: [scoped-rename-whole-repo-stale-ref-grep, algommw-ui-probes-offscreen-sentinel]
---

# Qt 窗口的子控件属性是测试/基准脚本的隐式 API

## 主张

测试探针和性能基准若用 `window.<子控件>.setCurrentText(...)` 直接驱动界面，子控件就成了事实上的公开 API；替换控件时要同步迁移这些脚本（本次 `window.speed` → `window.set_speed`），不能只改 `python/viz/ui/` 目录。

## 为什么

这两类消费者不在 UI 包里：`guiprobe.py` 在 `python/tests/py/`，`perf.py` 在 `python/viz/`。只 grep `python/viz/ui/` 会漏掉它们；而 Python 的属性访问要到脚本真正走到那一行才报错，导入期和静态检查都不会拦。把「设置播放速度」收成窗口级语义方法后，控件树怎么换，脚本入口仍保持不变。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- 探针侧先定位再改：`$ cd /Users/zodyne/Dev/algommw/python/tests/py && grep -n "\.speed\b\|speed\." guiprobe.py | head; python3 - <<'EOF' p='guiprobe.py' …`（该命令的命中行未保留在切片里）。
- 批量替换旧入口：`$ cd /Users/zodyne/Dev/algommw/python && sed -i '' -E 's/window\.speed\.setCurrentText\(([^)]*)\)/window.set_speed(\1)/; s/window\._set_speed\(/window.s…`
  ↳ `viz/ui/window.py:177: self.transport.speed_chosen.connect(self.set_speed) viz/ui/window.py:204: self.set_s…`
- 性能脚本也走同一入口：`$ cd /Users/zodyne/Dev/algommw && grep -n "window\.\|SPEED\|speed" python/viz/perf.py | head -20; rm -rf /tmp/claude-501/base …`
- 再改 perf.py：`$ cd /Users/zodyne/Dev/algommw && sed -i '' 's/window.speed.setCurrentText(os.environ.get("SPEED", "最快(逐帧)"))/window.set_speed(os.environ.get("SPEED", "…`

`perf.py` 的旧调用在 sed 模式里逐字可见（`window.speed.setCurrentText(os.environ.get("SPEED", …))`）；`guiprobe.py` 只保留了 grep/编辑命令，命中行未保留，所以只能确认它被纳入同一批迁移，不能给出处数。窗口侧的结果行显示 `transport.speed_chosen` 接到 `set_speed`，说明速度入口已从子控件收成窗口方法。

## 边界 / 反例

- 不是禁止测试访问子控件。如果用例本身就是断言控件结构、QSS 或布局，应该用 `findChild(..., objectName=...)` 精确取控件，并有意随重构更新；本条针对的是「只想设置状态」的探针/基准。
- 证据只证明调用点被迁移，不证明 `set_speed` 会让界面控件同步回显；若要脚本改速度后界面一致，还得单独验证。
- `set_speed` 是本次项目里的语义名；换项目应按动作命名（`set_frame` / `select_screen` 等），不要机械照搬。

## 怎么做

1. 删除/替换控件前，在 UI 目录之外也 grep 旧属性：`grep -rn "window\.<旧控件>" python/tests python/viz --include='*.py'`。
2. 在窗口上暴露一个语义方法，让脚本只依赖这个方法；控件内部信号继续留在窗口里接线。
3. 迁移后跑一次离屏探针与 perf，确认脚本不是「没跑到那一行」而是真的走通新入口。

## 失败信号（未来命中即该想起本条）

- 重构后只 grep 了 `python/viz/ui/`，`python/tests/py/guiprobe.py` 或 `python/viz/perf.py` 里还留着 `window.<旧子控件>`。
- 探针/基准在设置播放速度、帧号或切屏时抛 `AttributeError`，而 UI 本体启动正常。
- 多个脚本各自访问同一个子控件（`window.speed`、`window.slider`…），窗口却没有对应的语义方法。
