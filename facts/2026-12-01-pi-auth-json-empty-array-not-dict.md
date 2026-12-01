---
id: pi-auth-json-empty-array-not-dict
type: lesson
status: validated
scope: global
domain: pi-harness
tags: [pi, auth, oauth, credentials, json]
triggers:
  - "想确认 pi 是否已登录 / 已接入某个订阅 provider，手上只有 ~/.pi/agent/auth.json"
  - "auth.json 存在（2 字节）就据此认为已经登录过（失败信号）"
  - "用 python 遍历 auth.json 的 .items() 没有任何输出，怀疑读错文件或路径"
  - "要判断 pi 的 OAuth 凭据库是不是空的"
created: 2026-12-01
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23073-c743-748f-9deb-3eda0e00de12
last_verified: 2026-12-01
superseded_by: null
schema_version: 1
related: [mask-secrets-when-reading-config]
---

# 主张

pi 的 `~/.pi/agent/auth.json` 是凭据库，**空库的内容是 `[]`（JSON 数组，文件只有 2 字节），不是 `{}`**；因此"文件存在"和"用 `for k, v in d.items()` 遍历"都不能用来判断是否已登录——前者只是路径存在，后者在空库上只会得到 `(no output)`。要下结论必须显式打印 `os.path.exists(p)` 与解析后的内容/类型。

# 为什么

- 白名单/凭据为空时写成空数组是合法的 JSON，`json.load` 得到 `[]`；对它调 `.items()` 拿不到任何键值，于是整条命令"成功退出、无输出"，看起来像"文件不存在"或"读错路径"，而不像"没有凭据"。
- 反向也成立：文件存在 ≠ 已登录，判断"pi 能不能接某订阅"时误把它当证据，会跳到错误的结论（如"已登录但 403=账号问题"）。
- 本会话正是靠 `True []` 这个显式输出，才确定随后遇到的 OAuth 403 与本地凭据无关。

# 证据（会话切片命令 ↔ 结果）

- 按 dict 遍历：`python3 -c "... d=json.load(open(p)); for k,v in d.items(): ..."` → `(no output)`（无报错也无内容，无法区分空库/路径错）。
- 显式打印：`ls -la ~/.pi/agent/auth.json` → `-rw-------@ 1 zodyne staff 2 Sep 7 22:25 /Users/zodyne/.pi/agent/auth.json`；同一命令里的 python 打印 → `True []`（存在=True，内容=空数组）。

# 边界 / 反例

- 有凭据时 `auth.json` 的顶层结构可能是对象（provider → 凭据），所以代码不能假设"永远是数组"；正确写法是 `data = json.load(...)` 后按 `isinstance(data, dict)` 分支，或直接打印 `type(data).__name__` + 长度。
- 空数组也可能是"曾经登录过、后来退出"的结果，不能据此推断"从未配置"。
- 读凭据文件本身要注意不要把明文 key 带进会话记录；本会话只打印了 `exists` 与空数组，没有输出任何凭据内容。

# 失败信号（未来命中即该想起本条）

- `auth.json` 明明存在，遍历却零输出 → 先打印类型与长度，别断言"未登录"或"文件坏了"。
- 准备回答"pi 能不能接这个订阅" → 先把 auth.json 的真实内容（空 `[]` 还是有条目）作为前置事实写出来。
