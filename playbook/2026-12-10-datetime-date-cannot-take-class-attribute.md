---
id: datetime-date-cannot-take-class-attribute
type: lesson
status: validated
scope: global
domain: python
tags: [python, datetime, class-attribute, traceback, script-debugging]
triggers:
  - "python 脚本里用 `date.xxx = ...` / `datetime.xxx = ...` 给导入的类挂属性来传参"
  - "脚本一启动就 traceback，最后一行落在 `<module>` 级的一条赋值上（失败信号）"
  - "想用一个全局开关/命令名控制脚本分支，顺手把它塞进日期类的属性里"
  - "删除某一行后脚本立刻跑通，但说不清那行到底错在哪"
created: 2026-12-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a25d58-1c5e-77da-8816-b6b4c987acbe
last_verified: 2026-12-10
superseded_by: null
schema_version: 1
---

# 不要用 `date.command = None` 这类「给导入的日期类挂属性」当传参手段

**主张**：脚本里把参数塞进 `datetime.date` 的属性（`date.command = None`）会让脚本在模块级直接 traceback；参数改走普通变量/字典，把这行删掉脚本即恢复正常。

**为什么**：`from datetime import date` 拿到的 `date` 是标准库里的**类对象**，对它做属性赋值不是"存一个开关"，而是往一个内建不可变类型上写类属性——这类写入不被允许，错误发生在 module 顶层加载阶段，所以脚本连第一行业务逻辑都跑不到，报错位置又只是孤零零一行赋值，很容易被当成语法问题查半天。

**边界 / 反例**：

- 本条证据只到"traceback 落点 = 该行 + 删除后同一脚本跑通"；异常类型那行在切片里被截断，**没有**读到具体异常名，引用时别替它补一个。
- 自建类（纯 Python class）挂属性是合法写法；不能把这条推广成"任何类都不能设属性"。
- 真需要"按命令名分支"时，用模块级常量 / `dict` 映射 / 函数参数，别往标准库类型上塞。
- 若确实要往类上挂东西（如注册表模式），用 `setattr` 之前先确认目标类型允许写属性。

**证据**（session 01a25d58 切片，命令 ↔ 结果）：

- 首次运行 `/tmp/gen_registry.py` ↳ `✗ Traceback (most recent call last):   File "/tmp/gen_registry.py", line 63, in <module>     date.command = None     ^^^^^`
- `sed -i '' '/date.command = None/d' /tmp/gen_registry.py && ~/prism/.venv/bin/python /tmp/gen_registry.py` ↳ `entries 100 unclassified 0 Counter({'archived': 37, 'maintenance': 30, 'dormant': 17, 'active': 16}) Counter({'L': 35, …`（删掉该行后同一脚本完整跑完 100 条）

**失败信号（未来命中即该想本条）**：

- traceback 停在 `File "<script>", line N, in <module>` + 一条 `xxx.command = None` 式赋值。
- 为了少传一个参数，把开关挂到 `date` / `datetime` / 其他内建类型上。
- 修法是"删掉这行"而不是"改这行的值"——说明问题在"写属性"本身，不在值。
