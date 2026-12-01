---
id: find-no-descend-symlinked-data-dir
type: playbook
status: validated
scope: global
domain: shell
tags: [find, symlink, data-directory, file-count, macos]
triggers:
  - "数据根目录下 find ... -name '*.bin' | wc -l 返回 0，但 ls 能看到批次目录"
  - "统计采集数据文件数/帧数时，批次目录显示为 xxx -> /external/... 的符号链接"
  - "CI/新机器上数据路径存在，find 却数不到文件（失败信号：把软链当空目录）"
  - "要决定遍历数据目录时用 find 还是 find -L"
created: 2026-10-26
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:dd8eaae9-6e4c-46f2-bd90-40ab490ef27c
last_verified: 2026-10-26
superseded_by: null
schema_version: 1
related: [spc865-bin-frame-layout-verified, macos-mdfind-when-find-misses]
---

# 数据目录的子项是符号链接时，普通 find 不会下钻

**主张**：`find` 默认不跟随符号链接；当 `data/` 下的批次目录是 `批次 -> /external/...` 的软链时，`find data -type d` 只返回 `data` 本身，`find data -name '*.bin'` 会返回 0。先用 `ls -la` 确认链接，再用 `find -L`（或 `-H`）统计，不能把 0 当成数据缺失。

**为什么**：`find` 默认 `-P`，符号链接只作为链接文件本身参与判断，`-type d` 不会把它当目录，也不会进入目标目录。这个失败是静默的：路径存在、`ls` 能看到目录名、命令退出码正常，只有计数为 0。

**证据（本会话命令 ↔ 结果）**
- `find data -maxdepth 1 -type d` → 只输出 `data`；同一命令里 `find data -type f -name '*.bin' | wc -l` → `0`。
- `ls -la /Users/zodyne/Dev/SPC865/data` → `上位机打印数据 -> /Users/zodyne/Dev/radar-data/spc865/上位机打印数据`，QD-6 批次目录同样是软链。
- 改用 `find -L /Users/zodyne/Dev/SPC865/data -name '*.bin' | wc -l` → `78`，对应 `8640299200` B。

**边界 / 反例**
- `-L` 会跟随所有符号链接，遇到循环链接或指向巨大外部树时可能重复/越界；用 `-maxdepth` 或只对已知数据根加 `-L`。
- 如果软链目标不存在，`find -L` 对 broken link 的处理与普通 `find` 不同，仍需先 `ls -la` 看链接是否有效。
- 本条只解决“数不到”的遍历问题；文件格式/帧数仍需按 `spc865-bin-frame-layout-verified` 校验。

**失败信号**
- `ls` 能看到 `data/批次A`，但 `find data -name '*.bin'` 为 0。
- 同一数据根在别的脚本里用 `find -L` 能数出几十个文件，当前脚本却是 0。
- CI 报“数据目录为空”，本地 `ls` 明明有内容。
