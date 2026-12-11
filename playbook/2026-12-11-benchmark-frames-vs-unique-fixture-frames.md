---
id: benchmark-frames-vs-unique-fixture-frames
type: lesson
status: validated
scope: global
domain: benchmark
tags: [benchmark, 夹具, 实录数据, 压测, 录制回放]
triggers:
  - "用一份实录 capture/夹具重复循环填充成几万帧跑 bench/吞吐/seek 压测"
  - "benchmark 输出的 frames 远大于夹具真实帧数（失败信号，把 20000 当数据规模写进结论）"
  - "要给录制/回放性能下结论，得先交代压测输入里到底有多少是真实数据"
  - "同一份 .bin 被反复解码，怀疑缓存或页命中把数字抬高了却无法用报告里的字段判定"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23566-5326-774c-89d3-42058dabc0ca
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [recorded-frame-fixture-with-external-golden]
---

# 压测帧数靠重复唯一夹具撑起来时，benchmark 必须把 `unique_fixture_frames` 和 `frames` 一起报

**主张**
实录夹具很小、benchmark 参数却能开到几万帧时，这两个数必须并列出现在结果里：`frames`（压测轮数/总帧）与 `unique_fixture_frames`（真实不同帧数）。本次 `tools/session_benchmark.py --frames 20000 --seeks 1000` 输出里 `frames: 20000` 而 `unique_fixture_frames: 754`——真实数据规模只有 754 帧，20000 是把同一份 754 帧重复填充约 26 遍。读数的人若只抄 `frames`，就会把「循环同一份夹具」误当成「两万帧真实采集规模」的性能。

**为什么**
帧数在压测脚本里同时承担两个语义：负载量（要跑多少轮）和数据多样性（有多少不同的输入）。用循环填充抬高前者时，后者不变；而 seek/回放性能恰恰强依赖缓存与页命中——同一份 754 帧反复访问，相当于给了一个几乎全热的工作集。把唯一帧数写进 JSON 输出，就等于在结果里自带「这个数字不代表冷启动/大数据集」的免责声明，事后无法被误读。切片里这两个值都来自真实输出，且 754 与解析 capture 得到的帧数一致（`prod_verify_capture.bin 215232 754`）。

**证据（切片命令 ↔ 结果）**
- `python3 tools/session_benchmark.py --frames 20000 --seeks 1000` → `{ "python": "3.14.7", "sqlite": "3.53.4", "frames": 20000, "unique_fixture_frames": 754, "random_seeks": 1000, ... }`。
- 夹具唯一帧数的独立来源：`python3 -c "... MmwUartParser ..."` → `prod_verify_capture.bin 215232 754 [(172, 9, 3), ...`（215232 字节的 capture 解出 754 帧）。

**边界 / 反例**
- 两者相等（`unique_fixture_frames == frames`）时不必特别声明，但字段留着无害。
- 反向读法也危险：看到 `unique_fixture_frames: 754` 就断言「只能测 754 帧」——它测的是循环负载下的吞吐，只是不代表数据规模。
- 若目的就是测缓存/热路径吞吐，重复填充是**正确**做法，此时要在结论里明说「工作集 754 帧，接近全热」，否则热数据结论会被外推到冷数据场景。
- 解释器/sqlite 版本（`python: 3.14.7`, `sqlite: 3.53.4`）同样属于结果口径，与本条同一原则：性能数字必须自带运行环境，否则跨轮对比无效。

**失败信号（未来命中即该想本条）**
- 报告里出现「2 万帧压测」而全文没有任何一处提到夹具只有几百帧。
- 同一脚本换个 `--frames` 数值，吞吐几乎不变，却没人怀疑输入其实是同一批帧在循环。
- 拿 benchmark 的 frames 数去和采集数据总量（.bin 条数 × 帧数）做对照，两边量级差 20 倍。
