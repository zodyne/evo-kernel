---
id: secondary-interpreter-no-pytest-use-ast-gate
type: lesson
status: validated
scope: global
domain: python-testing
tags: [python, pytest, 兼容性, ast, 多解释器, 语法门禁]
triggers:
  - "要在仓库支持的次要 Python 版本（如 3.11）上验证兼容性，但该解释器里没装 pytest 或项目依赖"
  - "次要解释器上跑 pytest 报 No module named pytest 并以非零码退出（失败信号，别据此判『兼容性无法验证』）"
  - "不想为一次性的兼容性检查往系统/次要解释器里装包，需要一个 stdlib-only 的门禁"
  - "交付说明要写『同时兼容 3.11』，手上只有主解释器的 passed 行"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23566-5326-774c-89d3-42058dabc0ca
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [python-test-result-must-name-the-interpreter, pyflakes-absent-ast-unused-code-check]
---

# 次要解释器没 pytest 时，兼容性门禁退到 `python3.11 -c` 的 ast/import 检查，而不是放弃验证

**主张**
当需要证明新代码还兼容仓库支持的次要解释器（本例 `/Users/zodyne/.local/bin/python3.11`），而那个解释器里根本没有 pytest 时，不要卡在「测试跑不起来所以兼容性无解」，也不要为了这一项检查去装包：直接用一条 stdlib-only 的 `python3.11 -c "import ast, importlib.util, sqlite3; ..."` 扫源文件做语法/导入门禁，把它和主解释器的 `pytest` 结果并列交付。切片里就是这样收口的：`python3 -m pytest` 全绿（`56 passed`）之后紧跟 `python3.11 -c ...` → `Python 3.11 syntax OK`。

**为什么**
`python3.11 -m pytest` 报 `No module named pytest` 且 exit code 1，这是**环境缺包**，不是代码不兼容——把它当结论会把「未验证」误报成「不兼容」。而真正要防的兼容性事故（新语法/新 stdlib API 在旧解释器上直接 SyntaxError / ImportError）用 `ast.parse` + `importlib.util.find_spec` 就能低成本拦住；次要解释器上不必跑语义断言，主解释器已经跑过了。

**证据（切片命令 ↔ 结果）**
- `python3.11 -m pytest -q tests/test_session_recording.py` → `✗ /Users/zodyne/.local/bin/python3.11: No module named pytest`，`Command exited with code 1`（失败信号：被误读成代码不支持 3.11）。
- 同一会话收口命令 `python3 -m pytest -q tests/test_session_recording.py && python3.11 -c "import ast, importlib.util, sqlite3; ..."` → `........................................................  [100%] 56 passed in 1.04s` 加 `Python 3.11 syntax OK`。
- 该解释器本身可用（stdlib 片段能跑）：`python3.11: /Users/zodyne/.local/bin/python3.11 cap TLV types: [16, 20]`。

**边界 / 反例**
- ast/import 门禁只证明「能解析、依赖模块存在」，**不证明**行为正确；对 3.11 特有的运行时差异（`sqlite3` 版本、`datetime`/`typing` 行为变更）它给不出结论，别把 `syntax OK` 写成「3.11 全测试通过」。
- 只覆盖被显式列出的文件；漏掉的文件不会报错，所以源文件清单要从 `git status --short` 的改动集来，不要手抄。
- 报告测试结论时必须带上解释器路径/版本（否则 `56 passed` 会被当成在 3.11 上跑的）——见 `python-test-result-must-name-the-interpreter`。
- 若该解释器缺的是项目依赖（如 `sqlite3` 之外的第三方包），`import` 检查会以 ModuleNotFoundError 变成假阳性，先确认缺的是被测代码的依赖还是 stdlib。

**失败信号（未来命中即该想本条）**
- 次要解释器一跑测试就 `No module named pytest`，于是结论写成「该版本不可验证」或干脆不提。
- 为了兼容性检查在系统 Python 里 `pip install pytest`，把环境搞脏。
- 交付里 `python3.11` 只出现在命令里，没有任何一行它的输出。
