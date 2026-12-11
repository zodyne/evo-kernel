---
id: unverified-input-shape-explicit-optin-warning
type: lesson
status: validated
scope: global
domain: api-design
tags: [porting, api-guard, runtime-warning, opt-in, 边界]
triggers:
  - "移植实现只在一个输入形状/长度上与参考实现对齐过，现在要处理别的形状"
  - "想直接把已验证规则外推到未验证的输入长度（失败信号：静默给出『看起来正常』的结果）"
  - "需要给移植函数加一个绕过校验的开关，纠结该不该做成配置项"
  - "验收要在『拒绝未验证输入』和『能跑新数据』之间取舍"
created: 2026-12-02
evidence: {helpful: 0, harmful: 0}
verified_by: human
source: session:01a23675-5e35-73b6-b1a4-41748dc4fceb
last_verified: 2026-12-02
superseded_by: null
schema_version: 1
related: [matlab-pcode-equivalence-via-mat-probe-roundtrip]
---

# 未验证的输入形状要显式拒绝；放行必须是独立 opt-in 参数 + RuntimeWarning，而不是静默外推或塞进配置

## 主张

只在一个输入形状上与参考实现对齐过的移植函数（本例：`anti_interference` 只在 64 点输入上有 MATLAB 真值），遇到未验证的形状应当**默认拒绝**；需要放行时用**独立的关键字参数**（`allow_unverified_length=True`）显式开启，并在运行时发 `RuntimeWarning` 说明「未知是否与参考实现等价」，且这个开关**不进业务配置**（不属于 `anti_cfg_func`）。

## 为什么

黑盒移植的等价性只在探针覆盖的形状上成立，外推到别的形状得到的是「不报错的猜测」。三个设计点各自解决一种失败：默认拒绝挡住无人值守路径上的静默错值；独立参数让「我知道自己在冒险」成为一次显式的、可 grep 的调用点；RuntimeWarning 让越界使用在日志里留痕。若把开关塞进 `anti_cfg_func` 这类配置，它会随配置文件复制传播，变成事实上的默认行为。

## 证据（切片）

- 末条 assistant：`已添加独立关键字参数 anti_interference(data, allow_unverified_length=True)`；`默认行为不变：非 64 点输入仍被拒绝`；`显式启用后，非 64 点输入会执行现有规则，并发出 RuntimeWarning，明确提示未知是否与 MATLAB 等价`；`该参数不属于 anti_cfg_func 配置`。
- 同会话的等价性证据只覆盖 64 点真值（`.mat` 夹具形状 `(64, 24, 4)`、`(64,1,1)`、`(64,512,12)`），未对其它长度取过 MATLAB 真值。

## 边界 / 反例

- 这不是「所有新输入都要拒绝」：一旦对某形状跑了探针并拿到 `err 0`，就应把它加进允许集合与回归用例，而不是长期靠 `allow_unverified_length`。
- 拒绝要报得明确（哪个形状、期望什么），否则调用方只会去打开开关；`RuntimeWarning` 属于「提醒」，不能替代返回值里的置信标记。
- 本条来自设计判断（`verified_by: human`），没有「开/不开参数结果差异」的命令级证据；若要升级为事实，需补一条对比测试。
