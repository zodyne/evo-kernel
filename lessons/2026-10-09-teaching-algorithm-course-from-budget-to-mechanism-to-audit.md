---
id: teaching-algorithm-course-from-budget-to-mechanism-to-audit
type: lesson
status: candidate
scope: project:pcf_bundle_v2
domain: technical-teaching
tags: [teaching, algorithm, adaptive-decision, courseware, budget, mechanism, audit]
triggers:
  - "带人学习一条自适应算法链，公式很多但学生还不理解为什么要这样设计"
  - "讲算法时从代码/网络结构直接跳到结论，学习者反复追问固定门限为何失效"
  - "需要把算法原理整理成课程、互动课件和逐帧 walkthrough，而不是一篇堆公式的说明"
  - "课程讲完了但学员不能把一个输入点走完、解释 EM 参数或判断代价（失败信号）"
  - "准备交付教学材料，只有叙述和截图，没有审计/对拍收口（失败信号）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6b104b36-8783-4b7e-92b1-13730010d689
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [design-rationale-needs-runnable-ladder-experiment, generated-manual-edit-template-then-rebuild, online-em-threshold-median-mstep-avoids-feedback, js-port-golden-fixture-machine-eps-gate]
---

# 教复杂算法要沿“预算失败→机制→逐点→代价→审计”递进

## 主张

带用户学自适应判决这类复杂算法时，不要从网络层数或代码入口开讲；按一条可复述、可操作的学习链组织材料：先用预算算术证明固定规则为什么无解，再从单个快拍推导闭式特征和条件化输入，接着解释网络/在线 EM 的机制，随后用单帧 walkthrough 把输入走到判决，最后用代价曲线、低算力/C99 数据流和 audit/quiz 收口。每一层只回答一个“为什么”，并用互动探针或可运行对拍把抽象量落成可观察输出。

## 为什么

会话最终形成的课程章节顺序可从生成的原理页标题直接看到：`01一页看懂`、`02问题：固定门限为何失效`、`03闭式解：从快拍到特征`、`04输入特征`、`05网络搭建`、`06训练数据：物理仿真`、`07训练过程`、`08在线 EM：估 ε 与 γ₀`、`09判决与代价 C`、`10低算力推理`、`11C99 嵌入式内核`。会话还新增了 `0009-one-frame-walkthrough`、`0010-what-the-network-learns`、`0011-em-under-the-hood`、`0012-c99-kernel`、`0013-audit` 等课件，并在浏览器中用 widget/playground、quiz 和 audit 做收口；这说明有效组织不是单纯增加公式，而是先建立问题预算，再逐层展开，最后要求学习者能走完整条链。

## 证据（会话命令/结果）

- 章节索引抽取命令读取 `docs/adaptive_principle.html` 的 `<h2>`，结果列出上述 11 节顺序。
- 会话写入清单记录了逐帧 walkthrough、网络学习、EM 内部、C99 内核、代价证据和 audit 课件，以及 `adaptive-principle` 原理说明书；末条明确说明“改的是模板和生成器”，不是只改成品。
- 教学运行验证：`node shot.js`、`node shot_widget.js`、`node quiztest.js` 和后续 `shot_doc.js` 结果报告 `no errors`；课程索引在 `curl` 探针中返回 HTTP 200；audit 脚本最终报告 `ALL PASS`。

## 边界 / 反例

- 这是组织复杂算法教学的可复用结构，不声称该顺序适用于每个主题；简单 API 或单公式问题不需要拆成 11 节。
- 浏览器无头通过只证明课件可运行，不证明学习者真的理解；仍需要人工问答、练习或现场复述。会话中的 quiz 结果也显示“已作答 2 / 6、全对 0 道”，不能把有互动控件等同于学会。
- 章节和实验数字必须以当前实现、夹具和生成器为准；若课件由生成器产出，应修改模板/生成器后重建，不直接 patch 生成 HTML。

## 失败信号

- 学习者记住了“MLP + EM”名词，却说不出固定门限的预算矛盾或一个点如何流过判决链。
- 讲解从网络结构/代码跳到结论，追问“为什么”时只能重复设计者判断。
- 材料只有长公式或截图，没有单帧 walkthrough、代价/边界和可运行 audit。
- 课件页面能打开，但 quiz、widget 或跨语言演示没有实际运行验证。
