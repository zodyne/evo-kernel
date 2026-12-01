---
id: algommw-python-root-and-entry-syspath
type: lesson
status: candidate
scope: project:algommw
domain: python
tags: [algommw, python, sys-path, import, binding, viz, entrypoint]
triggers:
  - "在 algommw 仓库里跑 python3 -c 片段或新探针，from binding... 报 No module named 'binding'（失败信号）"
  - "直接跑 python3 python/viz/main.py 报 No module named 'viz'，怀疑依赖没装全（失败信号）"
  - "给 algommw 写新的 Python 入口脚本或探针，不确定 sys.path 该插哪一层"
  - "把之前能跑的 algommw Python 片段换个 cwd 再跑，import 就炸（失败信号）"
  - "读/改 viz 的启动路径，想知道它自己做了什么才 import 得到 viz"
created: 2026-10-12
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a1170f-46e1-737d-982c-a577248a1935
last_verified: 2026-10-12
superseded_by: null
schema_version: 1
related: [tmp-script-import-needs-explicit-pythonpath, algommw-header-locate-by-symbol-grep]
---

# algommw 的可导入包根是 python/ 子目录，不是仓库根——任何入口都要显式插 sys.path

## 主张

algommw 里能被 import 的包是 `python/binding/`、`python/viz/` 等，**包根是仓库下的 `python/` 目录本身**，不是仓库根。因此：

1. 从仓库根跑 `python3 -c "from binding import ..."` 会 `ModuleNotFoundError: No module named 'binding'`，必须先 `sys.path.insert(0, 'python')`；
2. 以脚本方式跑 `python3 python/viz/main.py` 时 `sys.path[0]` 是 `python/viz`，`import viz` 同样会失败——`main.py` 自己把 `python/` 插进 `sys.path`（会话里指到 `main.py:44` 那一步）才让入口成立。

结论：在 algommw 写任何 Python 片段/探针/新入口，都要显式把这层目录加进 `sys.path`（或设 `PYTHONPATH` 指到 `<repo>/python`）；不要假设"在仓库根跑就自然能 import"。

## 为什么

仓库把 Python 源码收在 `python/` 一层子目录（`python/binding/native.py`、`python/viz/main.py`…），仓库根没有顶层包。脚本模式下起作用的是 `sys.path[0]`＝脚本所在目录，所以 `python3 python/viz/main.py` 看到的是 `python/viz`，看不到 `python/`。main.py 作为唯一入口（ADR 0007，脚本方式启动）自己补了这一步，于是"跑 main.py 没问题"会给人"import 本来就通"的错觉，换到 `-c` 片段或新探针就踩坑。

## 证据（会话切片，命令 ↔ 结果）

- 无 sys.path 的片段失败：`python3 -c "from binding.paths import BOARD_CAPTURES ..."` → `✗ Traceback (most recent call last): ... from binding.paths import BOARD_CAPTURES M`（ModuleNotFoundError）。
- 同一片段补 `import sys; sys.path.insert(0,'python')` → 正常打印采集文件大小/每帧字节/帧数与帧头。
- 对照实验（脚本模式模拟）：`实验①：模拟「脚本模式」（sys.path 只有脚本目录那一层）` → `① 失败 -> No module named 'viz'`；`实验②：再加上 main.py:44 做的那一步` → `② 成功 -> /Users/z...`。
- 入口能跑：`python3 python/viz/main.py --help` 正常输出 usage；`main.py` 头部注释自述"本文件只做参数解析与分派"。

## 边界 / 反例

- `main.py:44` 这一行号取自会话切片里的对照实验描述，不是逐行读源；要以 `python/viz/main.py` 当前 HEAD 为准。
- 课程仓里的探针用的是绝对路径 `sys.path.insert(0,'/Users/zodyne/Dev/algommw/python')`；换成相对路径时注意 cwd 不再是课程仓根时会失效。
- 本条钉的是"仓库内部包根位置"，与已有 `tmp-script-import-needs-explicit-pythonpath`（脚本放项目外需 PYTHONPATH）是同源的两个坑：那条假设"在项目根就通"，在 algommw 里这条连项目根都不通。
