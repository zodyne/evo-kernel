---
id: clang-archive-parsed-as-source-utf8-error
type: lesson
status: validated
scope: global
domain: build-system
tags: [clang, static-library, utf-8, compile-link, error-signature]
triggers:
  - "clang++/clang 报 `<某>.a:行:列: error: source file is not valid UTF-8`"
  - "报错上下文里出现 `__.SYMDEF SORTED` 这类归档符号表字节"
  - "写 /tmp 探针编译时把源码和 build/**/lib*.a 写在同一条 clang 编译命令里"
  - "结构体大小/offsetof 探针报 UTF-8 错误，想快速修通"
  - "需要判断静态库有没有被当作源码送进编译阶段"
created: 2026-10-06
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3dd-8cb7-7475-af70-3683cc633ae5
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [built-static-lib-standalone-probe]
---

# clang 把 .a 当源码解析的报错签名：source file is not valid UTF-8 + __.SYMDEF SORTED

## 主张

当 clang/clang++ 的输出形态是 `<某静态库路径>:<行>:<列>: error: source file is not valid UTF-8`，且被展示的“源码”内容是 `__.SYMDEF SORTED` 开头的二进制字节时，说明**静态库被当成了源文件喂进编译阶段**（归档符号表被按 UTF-8 文本解析），不是库损坏也不是源码乱码。修法是把编译拆开：先把探针源码 `-c` 编成 `.o`，再单独把 `.a` 作为链接输入（或 `-L/-l`），不要与源码并列在同一条编译命令的输入表里。

## 证据（本会话切片，命令 ↔ 结果逐字）

- 失败形态（探针 `/tmp/amw_size.cpp` 的编译命令在切片里被截断，但报错指名了归档）：`cat > /tmp/amw_size.cpp <<'EOF' …`（含 `#include "core/types/radar.h"` 等）↳ `✗ build/core/libcore.a:3:93: error: source file is not valid UTF-8     3 | __.SYMDEF SORTED<U+0000>…`。
- 紧接着把编译拆开即可用：`clang++ -std=c++17 -O3 -ffp-contract=off -Icore/include -c /tmp/amw_size.cpp -o /tmp/amw_size.o && clang++ -o /tm…` ↳ `AdcFrame_t=4718594 Cube_t=9437184 SnapCube_t=6340608 ChainCtx_t=4437768 BeamCtx_t=4254632 Cloud_t=10244 Tracks_t=3332 …`（结构体尺寸探针正常输出）。

## 边界 / 反例

- 切片只保留了失败命令的 heredoc 头部，未记录 `.a` 为何进入编译输入（例如 `-x <lang>` 之类的语言开关是否作用到了后续输入）；本条只给报错判读与已实测可用的修法，不主张具体诱因。
- 反向也成立：看到 `.a` 出现在这种错误路径下，不要先去怀疑库文件损坏或 Mach-O/ELF 格式问题。
- 正常的链接输入（`clang++ probe.o libcore.a -o probe`）不会触发这条；触发点是把 `.a` 放进了编译（`-c`/`-fsyntax-only`/带语言覆盖）的输入集合。

## 失败信号（未来命中即该想起本条）

- 编译探针时看到 `source file is not valid UTF-8`，错误行内容是 `__.SYMDEF SORTED` 或其它二进制字节。
- 一条命令里同时出现 `-c`/`-fsyntax-only`/`-x <lang>` 与 `build/**/lib*.a`。
- 结构体尺寸/符号探针因为把库当源码编而失败，误以为是头文件或源码编码问题。
