---
id: sr61-dataset-path-is-external-symlink
type: fact
status: validated
scope: project:algommw
domain: codebase-map
tags: [sr61, dataset, symlink, e2e, ci, data-paths]
triggers:
  - "给 algommw / SR61 链路搭 CI 或换新机器，要跑依赖采集数据的端到端基线"
  - "本机 E2E 能跑，CI/新环境里数据路径不存在或为空（失败信号）"
  - "想知道 ~/Downloads/SR61_datapath/data/20Km_h 的真实位置"
  - "要迁移/复制 SR61 采集数据到另一台机器或 CI 缓存"
created: 2026-10-08
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:86d4921d-1bc8-4d32-a3a0-c971c9b6bd42
last_verified: 2026-10-08
superseded_by: null
schema_version: 1
related: [spc865-full-suite-red-data-fixture-missing]
---

# SR61 数据路径是仓库外软链，CI/新机器上不能假定其存在

## 主张

SR61 的端到端数据在本机并不位于仓库内：`~/Downloads/SR61_datapath/data/20Km_h` 是符号
链接，指向 `~/Dev/rada…`（切片输出截断，完整目标以本机 `ls -la` 为准）。因此「本机全绿/
E2E 跑通」不能直接外推为「CI 可复现」——换机器或 CI 之前，必须先把数据实体放到该路径
（或改配置指向），否则该路径下为空。

## 为什么

搭 CI 时容易只盘点仓库内的构建与测试入口；一旦测试数据在仓库外（尤其经软链挂接），
流水线里 `cmake`/`pytest` 可以照常全绿、却把依赖数据的端到端项整段跳过或报路径不存在。
同会话末条结论也把「SR61 / AFM761 的端到端基线怎么跑」列为搭 CI 前要先定的两件事之一。

## 证据（切片命令 ↔ 结果，逐字；切片对长输出有截断）

- `ls -la ~/Downloads/SR61_datapath/data/20Km_h 2>&1 | head -5; echo "--- pytest"; ...`
  结果：`lrwxr-xr-x@ 1 zodyne  staff  46 Aug 17 09:04 /Users/zodyne/Downloads/SR61_datapath/data/20Km_h -> /Users/zodyne/Dev/rada...`
  （箭头目标在切片中被截断为 `/Users/zodyne/Dev/rada`）。
- 同一会话还查了 `du -sh ~/Downloads/SR61_datapath/data/20Km_h ~/Dev/afm761/data/20260430楼下行走`，
  说明当时正在评估端到端数据在 CI 上的可行性与体积。

## 边界 / 反例

- 切片只验证了 `20Km_h` 一个路径是软链；afm761 那条 `du -sh` 的结果被截断，未见输出，
  不能外推为「所有数据集都如此」。
- 软链目标 `/Users/zodyne/Dev/rada…` 的完整路径未在切片中显示；引用前先在本机复核。
- 本机 `~/Downloads` 对这些路径的读取在本会话正常（`ls -la` 成功）；若改用 glob 扫描，
  另注意 macOS 对 ~/Downloads 的 TCC 行为（见相关条目 macos-tcc-protected-dir-empty-glob）。

## 失败信号（未来命中即该想起本条）

- CI 或新克隆的机器上，SR61 端到端测试报数据路径不存在 / 目录为空，而本机同一命令是绿的。
- 准备把「本机 30 项全过」直接当作 CI 验收结论，却没有核对端到端数据是否已就位。
