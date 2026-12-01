---
id: port-windows-powershell-codegen-byte-identical-verify
type: lesson
status: candidate
scope: global
domain: verification
tags: [codegen, powershell, port, byte-identical, ti-mmwave]
triggers:
  - "把 Windows PowerShell 生成脚本（*.ps1）移植成 Linux/Python 时，不确定产物是否语义等价"
  - "生成物是构建源清单（*_autogen.mk），偏差会拖到后面表现为缺对象/缺文件"
  - "手上有厂商/Windows 侧已生成的参考产物可作基线"
  - "想给代码生成器移植补一条可判定的验收闸门"
created: 2026-10-10
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:ff614c5a-1678-40ac-b380-c1c7db3645d5
last_verified: 2026-10-10
superseded_by: null
schema_version: 1
related: [bytes-exact-oracle-gate-for-pipeline-port, gitignored-generated-source-list-fresh-clone-build]
---

# 移植 Windows 代码生成脚本时，验收闸门是「与参考产物逐字节一致」而不是「能跑通、计数看着对」

## 主张（一句话）

把 Windows PowerShell 生成脚本重写为 Linux/Python 实现后，验收标准应当是输出文件与参考平台已生成的产物逐字节 diff 一致；计数一致、能跑通都不够——生成清单偏差到构建阶段才会变成难归因的缺对象。

## 为什么

本会话把 `gen_mss_autogen.ps1` 的等价物重写成 `/tmp/gen_mss_autogen.py`。第一次运行只报了统计（C=29 ASM=0 HDR=32 INCDIRS=2），无法排除文件顺序、include 目录写法、注释等差异；第二次运行显式与导出包 `awr2x44p/mss/mss_autogen.mk` 逐字节对比，才拿到 `✓ 与 Windows 产物逐字节一致` 的判定。生成物是 make 的源清单，任何偏差都只会以「某些对象没被编译」的形式延后暴露。

## 证据（切片命令 ↔ 结果）

- `docker cp /tmp/gen_mss_autogen.py afm761-build:/workspace/... && docker exec ... python3 ...` → `generated /workspace/repo/mss/mss_autogen.mk: C=29 ASM=0 HDR=32 INCDIRS=2` + `--- 与导出包 awr2x44p/mss/mss_autogen.mk 逐字节对比 ---`。
- 第二次运行 → `✓ 与 Windows 产物逐字节一致`。
- 重造清单后的完整构建：编译 24 个源文件、46 个对象，产出 `awr2x44P_mmw_demoDDM.appimage`。
- 附带失败：首版脚本经 `sh -c 'cat > ... <<"PYEOF"'` 写入时报 `sh: 64: Syntax error: "(" unexpected`；改用 `docker cp` 落地文件 + `bash/python3` 执行后正常（说明脚本投送路径本身也要避免 sh 解析 Python 源）。

## 边界 / 反例

- 仅当存在可信参考产物时成立（本项目有 Windows 导出包里的同名产物）；绿地生成器没有 oracle，只能退化为自洽性/下游可构建等软闸门。
- 产物若含时间戳、绝对路径、随机遍历序，需先确认生成器的确定性（顺序、换行、编码）再比；不一致时先分辨是「移植语义错」还是「非确定性来源」。
