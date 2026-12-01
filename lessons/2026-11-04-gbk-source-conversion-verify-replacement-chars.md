---
id: gbk-source-conversion-verify-replacement-chars
type: lesson
status: candidate
scope: global
domain: encoding
tags: [iconv, gbk, utf-8, matlab, source-migration, verification]
triggers:
  - "把旧 MATLAB/C 源码从 GBK 转成 UTF-8，准备 iconv 后直接开跑"
  - "iconv -f GBK -t UTF-8 返回 rc=0，但担心中文有没有转全"
  - "转码后文件里出现 U+FFFD 替换字符或中文字符数变少（失败信号）"
  - "改历史遗留 .m/.c 文件前，要保留原始编码备份并核对字符数"
  - "转码后 file 仍报 with CRLF line terminators，纠结行尾要不要单独处理"
created: 2026-11-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:6df003af-5899-4fb6-ae0a-a9239915fabb
last_verified: 2026-11-04
superseded_by: null
schema_version: 1
related: []
---

# GBK→UTF-8：iconv 的 rc=0 不是验收，U+FFFD=0 + 字符数一致才是

**主张**：把 GBK 编码的旧源码转成 UTF-8 时，`iconv` 返回 0 只说明命令跑完；落盘后必须再核验输出里 `U+FFFD` 计数为 0、字符数/行数与源文件对得上，并保留 `.gbk.bak` 原始副本。

**为什么**：转码失败可以静默发生——非法字节被替换成 U+FFFD，或者中途截断/丢行；这两种情况都不一定让 `iconv` 返回非零。源文件是唯一的回退副本，先 `cp` 再转，核验通过后才覆盖原路径。行尾是另一个维度：`iconv` 不改 CRLF，转完 `file` 仍会报 `with CRLF line terminators`，要不要归一化取决于后续工具链，不能把“UTF-8 OK”当成“文件已可直接用”。

**证据（切片命令 ↔ 结果）**：

- `cp Range_PRFCCMDDMMIMO.m Range_PRFCCMDDMMIMO.m.gbk.bak && iconv -f GBK -t UTF-8 ...` → `Range_PRFCCMDDMMIMO.m: Unicode text, UTF-8 text, with CRLF line terminators  utf-8 OK, chars: 17220 CRLF: 499 U+FFFD: 0`。
- 首次转码到 `/tmp`：`iconv ... > /tmp/range_ddm_utf8.m; echo "rc=$?"` → `rc=0 499 /tmp/range_ddm_utf8.m`（rc=0 与 499 行只是初检，不能替代 U+FFFD/字符数核验）。
- 随后 `perl -pi -e 's/\r\n/\n/g' Range_PRFCCMDDMMIMO.m && file ...` → `Unicode text, UTF-8 text`（CRLF 消失，确认行尾是独立于编码的一步）。

**边界 / 反例**：

- 本例源文件按 GBK 解码成功；若源文件是 GB18030 或混合编码，要换 `-f GB18030` 并重新做同一套核验。
- `chars: 17220` 是本次文件的值，不是通用阈值；核验脚本应对源/目标各算一次再比较，不能只看绝对数。
- 若要与原文件做 diff，保留 CRLF 或用 `diff --strip-trailing-cr`；不要为了“干净”在无关改动里顺手重写行尾。

**失败信号**：

- 转码后统计到 U+FFFD，或 `wc -m`/`wc -l` 与源文件明显不一致。
- 只有转码后的文件，原始 `.gbk.bak` 不存在，出问题无法回退。
- 转码后 `diff` 整文件全删全增，才想起行尾没处理。
