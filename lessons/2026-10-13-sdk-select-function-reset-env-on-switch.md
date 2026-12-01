---
id: sdk-select-function-reset-env-on-switch
type: lesson
status: candidate
scope: global
domain: build-system
tags: [shell, environment-variable, build-script, sdk-switch, state-leak]
triggers:
  - "构建脚本用 shell 函数切换 SDK/工具链，不同分支只设置各自的变量"
  - "同一个 shell 里先选旧 SDK 再选新 SDK，第二次构建意外失败（rc≠0）"
  - "选择函数被重复调用时沿用了上一次分支残留的环境变量"
  - "排查『单独跑成功、连着跑失败』的构建脚本"
created: 2026-10-13
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:833170dc-c3d8-4eb3-9730-c3cbf28da273
last_verified: 2026-10-13
superseded_by: null
schema_version: 1
---

# shell 里的 SDK 选择函数：未设置的分支必须显式重置变量，否则第二次切换继承上一次的值

## 主张（一句话）

`select_sdk` 这类在同一 shell 进程里被反复调用的函数，只在某个分支设置的环境变量（如 `TI_ROOT`）必须在其他分支显式清空/重置：本会话同一 shell 里 `select_sdk old` 后紧跟 `select_sdk new`，因为 `new` 分支不设置 `TI_ROOT`，构建 rc=2；补上显式重置后 `new rc=0`。

## 为什么

函数在 shell 进程里设置变量是全局副作用，「`new` 分支没设置」不等于「变量为空」——上一次 `old` 设置的值仍然在。构建脚本据此拼出的 SDK 路径/编译环境会指错，且只在「同 shell 先 old 后 new」的调用顺序下暴露，单跑 new 往往正常。

## 证据（切片命令 ↔ 结果）

- 失败：同一 shell 依次选两个 SDK → `old rc=0   new rc=2   …`。
- 修复（改 `tools/docker-env.sh` 的 `new)` 分支，显式重置 `TI_ROOT`）后：`new rc=0   …`。
- 提交记录：`build: select_sdk 重复调用时显式重置 TI_ROOT`，正文 `select_sdk new 不设置 TI_ROOT，同一个 shell 里先调 …`。

## 边界 / 反例

- 若每次选择都在新 shell/新进程里执行，不存在继承问题；本条针对同一进程内的重复调用。
- 建议性做法：函数入口先统一清空所有分支私有变量（SDK 根、工具链路径、tag）再按分支赋值，避免将来新增分支时重蹈覆辙（此条为建议，非本会话实测）。
