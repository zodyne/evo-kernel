---
id: maw-sdk-toolchain-13-3-breaks-radar-demo
type: lesson
status: validated
scope: global
domain: embedded-build
tags: [docker, cross-compile, toolchain-version, arm-none-eabi, aarch64, maw0101]
triggers:
  - "用现成交叉编译镜像（如带 gcc 13.3.rel1）构建 MAW0101 SDK，radar_demo 报 unknown type name / incompatible pointer type"
  - "`src/drivers/baseband/*` 报 argument 1 of type 'RBSYS_MEM_TAB_S *'（失败信号：驱动层与头文件类型对不上，先怀疑编译器版本）"
  - "helloworld 编过了就准备宣布工具链可用，接着去 debug radar_demo 的源码"
  - "radar_demo 链接期报 will not fit in region / 段溢出，而同一份代码在别人机器上能过"
  - "要在容器里跑 MAW0101 八组合构建矩阵，先要确认 arm-none-eabi / aarch64-none-elf 的版本"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23afc-39b2-77e9-bcc0-8e3d70f8f378
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [2026-09-16-docker-image-arch-label-misleading-verify-uname]
---

# MAW0101 SDK 必须用手册的 10.3 工具链：13.3.rel1 能编过 helloworld，但 radar_demo 会挂

## 主张

这套 SDK 只认手册指定的 `gcc-arm-none-eabi-10.3-2021.10`（R5）与 `gcc-arm-10.3-2021.07 aarch64-none-elf`（A53）。
镜像里换成 13.3.rel1 后，`f1h/a53/helloworld` 仍打印 `Build F1H Helloworld Success!`，但 `radar_demo` 直接 FAILED，
报错集中在驱动层类型（`unknown type name` / `incompatible pointer type`，例：`rbsys_datapath.c:223:55: error: argument 1 of type 'RBSYS_MEM_TAB_S *'`）
与链接段放不下。换回 10.3 工具链后矩阵立刻正常。**所以「helloworld 过了」不能当作「工具链可用」**：动手改业务代码前先确认编译器版本。

## 为什么

SDK 驱动层（`src/drivers/baseband/rbsys_com.h` 一带）是配合 10.3 写的，用了 `BOOL` 之类靠老式方言/宽松指针检查才成立的写法；
13.x 默认语言方言与指针诊断更严，前端就先报错，后面的链接溢出只是同一批次不适配的另一种表现。
helloworld 只碰 BSP 的一个小子集，避开了这些头文件，于是给出"部分成功"的假信号——本会话正是从这里开始怀疑代码本身。

## 证据（切片命令 ↔ 结果）

- `docker image inspect maw0101-dev:13.3.rel1 --format 'platform={{.Os}}/{{.Architecture}} ...'` → `platform=linux/arm64`；
  容器内 `uname -m` → `aarch64`（即 13.3 镜像是原生 arm64，不是模拟跑出来的怪现象）。
- 13.3 构建：`✗ Artifacts: … Building f1h / r5 / hellowor…`；`compat` 结果行
  `f1h  a53  radar_demo  FAILED  0  /tmp/maw-sdk.82LNVl/examples/radar_demo/bbip/oem16/handl…`，
  而同一轮 `f1h/a53/helloworld/build.log` → `********** Build F1H Helloworld Success! ********`。
- 报错样本：`src/drivers/baseband/datapath/rbsys_datapath.c:223:55: error: argument 1 of type 'RBSYS_MEM_TAB_S *' {aka 'struct maw_RB…`；
  另一条 grep 显式排除 `unknown type name|incompatible-pointer-typ` 才拿到这条，说明那两类错误同时存在。
- `rg -n -i -C 8 'overflow|will not fit|region |relocation|undefined'` 在 13.3 的 `radar_demo_a53` 构建日志里有命中（输出从第 411 行起）。
- 10.3 镜像（`maw0101-dev:sdk-manual-10.3`，`--platform linux/amd64`）跑同一套脚本 →
  `--- complete build matrix --- f1h/r5/helloworld OK  f1h/a53/helloworld OK  f1h/r5/radar_demo OK  f1h/a53/radar_demo OK  f1h/…`，
  另两行显式给出 `f2h  r5  radar_demo  OK` / `f2h  a53  radar_demo  OK`（矩阵输出在 f2h 段被截断）。

## 边界 / 反例

- 两个镜像的架构不同（13.3 = `linux/arm64` 原生、10.3 = `linux/amd64` 走模拟），本次**没有**在「同架构、只变工具链版本」下做对照。
  架构不能解释 `unknown type name` 这类前端错误，但严格表述应限定为「13.3.rel1 这份镜像构建失败、手册 10.3 镜像矩阵全过」，
  而不是「13.3 一定不行、10.3 一定行」。
- 若只需要 helloworld/BSP 级别验证，13.3 镜像并非不可用；本条针对 radar_demo 这类要吃 `src/drivers/baseband` 的目标。
- 判据是「换工具链后同一份源码从 FAILED 变 OK」，不是"报错信息看着像版本问题"；反向验证要顺手跑一遍 `arm-none-eabi-gcc --version`。
