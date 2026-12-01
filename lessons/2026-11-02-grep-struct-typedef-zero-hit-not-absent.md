---
id: grep-struct-typedef-zero-hit-not-absent
type: lesson
status: candidate
scope: global
domain: code-search
tags: [grep, typedef, c-style, false-negative, struct]
triggers:
  - "在 C/C++ 库里搜结构体定义，`grep 'struct Xxx_t'` 零命中"
  - "要下结论『这个类型没定义/不存在』，手上只有一条 grep（失败信号：把零命中当不存在）"
  - "接手 xxx_t 命名的 C 风格代码库，要定位某个类型的定义行"
  - "搜到的只有注释或调用点、没有定义行（失败信号：报告写成『该文件里没有这个结构体』）"
created: 2026-11-02
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:47388cbd-d681-4337-8789-73e3948277ba
last_verified: 2026-11-02
superseded_by: null
schema_version: 1
related: [blind-spot-claim-needs-instance-count]
---

# `grep 'struct Xxx_t'` 零命中 ≠ 该类型不存在

**主张**：在 C 风格代码库里用「`struct` + 完整类型名」当下定义的搜索式会漏；零命中只能证明「这个写法没出现」，不能证明类型不存在。要判存在性，改搜裸类型名（`grep -n 'FrameData_t'`）并交叉验证使用点。

**为什么**：声明形态有多种——`typedef struct FrameData { ... } FrameData_t;`、`struct FrameData;` + 另处 `typedef ... FrameData_t;`、或定义在被 include 的头里——只有裸名能覆盖全部；带 `struct` 前缀等于把搜索式绑死在一种形态上。这类零命中一旦被写进结论（「该文件没有 X」/「X 未定义」），后续设计与审计都会建在假前提上。

**边界/反例**：裸名搜索会命中注释和调用点，定位「定义行」时还要看形态（`typedef`/`struct`/`class`）或用编译器/`nm`/`-fdump-record-layouts` 佐证；反过来，只命中注释同样不能证明类型存在。

**证据**：session `47388cbd-d681-4337-8789-73e3948277ba` 切片里
`grep -n -A60 'struct FrameData_t' include/mmw/core/containers.h | head -80` 输出为空（切片中 `=== FrameData_t ===` 与下一个 echo 标记紧邻），而同一 `containers.h` 第 3 行注释与 `include/mmw/chain/` 头文件第 12 行的 `eProcessFrame( FrameData_t &, ... )` 都在使用 `FrameData_t`；随后改用裸名 `grep -n -E 'FrameData|Detection|PointCloud|Cluster|Track' include/mmw/core/containers.h` 才拿到命中。
