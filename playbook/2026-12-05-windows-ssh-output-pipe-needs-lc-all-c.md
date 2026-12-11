---
id: windows-ssh-output-pipe-needs-lc-all-c
type: lesson
status: validated
scope: global
domain: macos
tags: [lc_all, illegal-byte-sequence, tr, sed, ssh, windows, gbk, encoding]
triggers:
  - "macOS 上把 ssh 到 Windows 的输出（certutil / dir / findstr）管道给 tr/sed/grep，报 `tr: Illegal byte sequence`（失败信号：整段哈希或清单凭空缺失）"
  - "要对远端 Windows 命令的输出做行尾处理或按行截取，管道一上就只剩一行报错"
  - "Windows 侧输出里出现 `Microsoft Windows [�汾 10.0.19045.7807]` / `COM1 ͨ�Ŷ˿�` 这类乱码（失败信号：以为数据或文件坏了）"
  - "经 SSH 从 Windows 构建/烧录机收集哈希、目录清单、串口列表，准备写进验收结论"
created: 2026-12-05
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a24447-00b0-7323-acd3-99f3af7791a5
last_verified: 2026-12-05
superseded_by: null
schema_version: 1
related: [zsh-history-byte-safe-read, macos-cut-illegal-byte-sequence-on-capture-output, cmd-builtin-stdout-gbk-mojibake-not-corruption]
---

# Windows 段输出进管道前先加 `LC_ALL=C`：否则 `tr: Illegal byte sequence` 吞掉整段结果

## 主张

macOS（UTF-8 locale）上把 SSH 到 Windows 的输出喂给 `tr` / `sed` / `grep` 时，必须在管道头加 `LC_ALL=C`。远端 cmd 的字节是 CP936（GBK）+ CRLF，不是合法 UTF-8；BSD 文本工具按字符解码时遇非法多字节会直接报 `Illegal byte sequence` 并被 `;`/`&&`/管道打断，**不会**留下半截可用输出——本次是一条 `certutil -hashfile` 算好的校验和整段丢失。

## 为什么

失败点看起来像"命令没算出哈希"，实际是下游 `tr` 抢先死了：本会话同一条 `for %f in (...)` 循环第一次输出里只有 `tr: Illegal byte sequence` 加两行文件名/`SHA256` 表头，哈希值一个都没有；下一轮同样的循环拿到了 `15d46ceb… / 94015d9f…` 两行完整哈希。把 locale 降到单字节（`LC_ALL=C`）等于关掉解码，字节原样通过，`\r` 才能被 `tr '\r' '\n'` 正常处理。不做这一步的代价是"证据缺失"被误读成"远端没产出"。

## 证据（切片命令 ↔ 结果，逐字）

- 失败：`R=replay-r21-20261205-1141 && ssh afm761-win "cd /d C:\Users\lycan\Desktop\$R && for %f in (1113-2-300-319-reacquire.adcr 1113-2-300-420.adcr fast-replay\...) do certutil -hashfile …" | tr …` → `↳ tr: Illegal byte sequence 1113-2-300-319-reacquire.adcr  SHA256`（只有报错行 + 表头，无哈希值）。
- 成功：同一条循环重跑 → `↳ 15d46cebfd07f1dfc8f051efbe558c4e3ccaab57454bba7e77712e65ba85e0ca 94015d9fa6b222c54dbf170c579820dd99461e4a5f97e635b4787ef`（两个文件两行哈希）。
- 同一会话里所有能正常工作的 Windows 输出管道都带前缀：`… ssh afm761-win "… dir /b" 2>&1 | LC_ALL=C sed 's/\r//' | tail -20` → 干净目录清单；`LC_ALL=C tr '\r' '\n' < /tmp/run3.log | LC_ALL=C grep -a -n -E "frame|WRITE|timeout|Traceback"` → `1:Traceback … 49: raise SerialTimeoutException('Write timeout')`。
- 不加 locale 时的乱码面：`ssh afm761-win "ver && …"` → `Microsoft Windows [�汾 10.0.19045.7807]`；`list_ports` → `COM1 ͨ�Ŷ˿� (COM1)`。

## 边界 / 反例

- 失败那条命令的完整 argv 在切片里被截断，**无法逐字证明**重跑只多加了 `LC_ALL=C`；但同会话内"带 `LC_ALL=C` 的 Windows 管道全部正常、不带的那一条 `tr` 直接死"是稳定对照，仍按命令级证据用。
- `LC_ALL=C` 只解决字节层；**显示层**乱码（`[�汾`）来自终端把 CP936 当 UTF-8 画，两者不要混为一谈——前者决定命令成败，后者只是看着别扭。
- 别把 `LC_ALL=C` 当成万能清洗：它不做转码，GBK 中文仍是 GBK 字节；需要读中文内容时另找转码路线（本会话未验证）。
- 只在"管道/重定向"路径上必须；本地文件用 python bytes 读仍是更稳的选择（见 related `zsh-history-byte-safe-read`，那条把 `LC_ALL=C` 标为未验证旁路——本条给了它一个已验证场景）。
