---
id: clang-pragma-accepted-args-via-invalid-value
type: lesson
status: candidate
scope: global
domain: build-system
tags: [clang, pragma, fp-contract, diagnostics, probe]
triggers:
  - "要给 `#pragma clang fp contract(...)` 选参数（off/on/fast），不确定本机 clang 的合法取值"
  - "编译器 pragma 的合法参数集不在手边文档里，想快速枚举"
  - "报错是 `unexpected argument ... to '#pragma ...'; expected 'a' or 'b'`，想知道这是编译器在自报取值集合"
  - "写 pragma 前凭记忆填参数、准备靠反复构建试错（失败信号）"
  - "审计/移植带浮点契约 pragma 的代码，要先确认该 pragma 真的会校验参数"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8d81-7475-af70-368982e1f816
last_verified: 2026-10-06
superseded_by: null
schema_version: 1
related: [pragma-fp-contract-off-loses-to-ffp-contract-fast, system-macro-availability-probe-with-project-flags]
---

# 想知道 `#pragma clang fp contract(...)` 接受哪些参数：故意传一个非法值，让编译器把合法集合列出来

## 主张

不确定 `#pragma clang fp contract(...)` 的合法参数集时，写一个最小 C++ 文件、把参数填成非法值（如 `contract(bogus)`）编译一次：clang 会报
`unexpected argument 'bogus' to '#pragma clang fp contract'; expected 'fast' or 'on' or …`，
直接把本机编译器接受的取值枚举出来——比翻文档或逐个值试错快，拿到的还是**本机版本**的真实接受集。

## 证据（切片命令 ↔ 结果）

命令（本会话逐字）：

```
printf '#pragma clang fp contract(bogus)\nint main(){return 0;}\n' > /tmp/amw_fp_bad.cpp && clang++ -std=c++17 -fsyntax-only /tmp/amw_fp_bad.cpp
```

结果（本会话逐字，切片在约 200 字符处截断）：

```
/tmp/amw_fp_bad.cpp:1:27: error: unexpected argument 'bogus' to '#pragma clang fp contract'; expected 'fast' or 'on' or
```

同一会话 `clang++ --version` 为 `Apple clang version 17.0.0 (clang-1700.4.4.1)`，说明这是在 C++17 模式下的一次真实编译，不是文档转述。

## 为什么

pragma 的参数集是编译器实现细节，文档经常滞后；让编译器自己报错是最便宜的一手取证：一条命令、零依赖，而且拿到的就是当前工具链的接受集。非法值探针还顺带证明该 pragma **真的会校验参数**——避免写出“看起来生效、实际被静默忽略”的 pragma。

## 边界 / 反例

- 只实测了 clang 的 `fp contract` pragma；gcc / 其他 pragma 是否同样在报错里枚举取值，未验证，落地前各测一次。
- 切片输出被截断（只看到 `expected 'fast' or 'on' or …`），完整取值集合要以本机重跑的输出为准，不要凭本条推定有哪几个值。
- 反例：若某编译器对未知参数静默忽略，这条探针会给出“编译通过”的假象——那本身就是另一种要记的坑（pragma 不校验参数）。

## 失败信号（未来命中即该想起本条）

- 写 `#pragma clang fp contract(...)` 时在 off/on/fast 之间犹豫，却去翻网页或翻旧代码。
- 每个候选取值都改一次源码、跑一次完整构建来试。
- 要确认某个 pragma 参数是否被本机编译器接受，手上只有文档、没有一次实测输出。
