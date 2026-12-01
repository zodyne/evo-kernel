---
id: afm761-precommit-local-gate
type: lesson
status: candidate
scope: project:afm761
domain: testing
tags: [afm761, awr2e44p, pytest, abi, tlv, pre-commit]
triggers:
  - "改完 AFM761 / awr2e44p 固件代码，准备 commit 前跑什么检查"
  - "只跑了 pytest，不确定 TLV 结构/协议 ABI 有没有被改坏（失败信号：CI 的 ABI 门禁才报错）"
  - "修改 include/mmw_output.h 或 TLV14 布局后要做本地验收"
  - "想在本地复现 GitLab CI 阶段 1 的检查"
  - "不知道 tools/check_abi.py 是什么、什么时候该跑"
created: 2026-10-20
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:1e62fb8a-8bae-4d15-a948-eb97045e594f
last_verified: 2026-10-20
superseded_by: null
schema_version: 1
---

# AFM761 提交前的本地门禁是 tools/check.sh + tools/check_abi.py，两条都要跑

## 主张

在 AFM761 / awr2e44p 仓库改完固件代码准备提交时，本地门禁包含 `tools/check.sh`（pytest）和 `python3 tools/check_abi.py`（TLV ABI）两部分；本次提交前的命令序列里两条都出现过，随后才 commit。把 ABI 校验与 pytest 并列跑，能在 push 前同时覆盖行为测试和 TLV 布局/版本兼容性。

## 为什么

`tools/check.sh` 负责仓库的 pytest 测试；`tools/check_abi.py` 是独立的 TLV ABI 校验（本次新增，并带配套测试），CI 阶段 1 也把「测试 + TLV ABI 门禁」并列。AFM761 的 TLV14 本身带版本宏（`MMWDEMO_OUTPUT_MSG_AFM761_RDPRE_VIRT_VERSION = 4U`）和 Python parser 的版本分支，说明布局/版本兼容是独立于行为测试的一层；本地按 CI 的同一条链跑，能同时覆盖测试与 ABI 两层。

## 证据（切片命令 ↔ 结果）

- 提交前的命令序列包含：
  `cd /Users/zodyne/Dev/afm761-dev/awr2e44p-main && tools/check.sh && python3 tools/check_abi.py && python3 -c "import yaml,sys; yaml.safe_load(open('../…`
  切片打出 `== pytest … [ 94%] …`；没有给出后续子命令的退出码，能确认的是两条门禁命令都出现在提交前的调用里，随后执行了 commit。
- 更早也分别跑过：
  `tools/check.sh; echo "check.sh exit=$?"; … python3 tools/check_abi.py; echo "abi ex…`
  `tools/check.sh && python3 tools/check_abi.py && python3 -c "import yaml…`
- TLV 版本与 parser 分支的上下文：
  `rg -n "RDPRE_VIRT_VERSION" include/mmw_output.h` → `117:#define MMWDEMO_OUTPUT_MSG_AFM761_RDPRE_VIRT_VERSION (4U)`，
  并打出 `parser version branches`。
- 提交结果：`[main fafefe8] … 10 files changed, 659 insertions(+), 3 deletions(-)`；末条 assistant 总结
  「新增：… `check_abi.py` + 测试 …」。

## 边界 / 反例

- 切片只显示提交前调用过两条命令，并保留到 pytest 进度行；**没有**给出每条子命令的退出码，不能把「调用过」写成「每个子命令都返回 0」。
- `check_abi.py` 是本次新增的脚本，切片没有给出它具体校验哪些字段、覆盖哪些 TLV 版本；不要把它当成已覆盖全部协议面的证明。
- `tools/check.sh` 内部是否已经包含 ABI 检查未验证；本次是把两条命令分开跑。
- 如果只改文档或 CI YAML，未必需要跑完整固件门禁；本条的「两条都跑」针对固件代码/TLV 布局改动。

## 失败信号（未来命中即该想起本条）

- 只跑 pytest 就提交，之后 CI 的 ABI job 才报 TLV 不兼容。
- 改了 TLV 结构体或 `mmw_output.h`，却没有跑 `tools/check_abi.py`。
- 以为 `tools/check.sh` 已经包含 ABI 检查，实际漏掉了独立门禁。
