---
id: compound-literal-rewrite-drops-address-of
type: lesson
status: candidate
scope: global
domain: porting
tags: [c-to-cpp, compound-literal, mass-rewrite, regex, sed, address-of]
triggers:
  - "C→C++17 迁移里把 `&(T){0}` 批量替换成命名临时变量，收尾发现实参从指针变成了值"
  - "写 perl/sed 正则替换含取址符 `&` 的表达式，替换串只写了变量名"
  - "机械改写复合字面量取址后还需要再补一条『恢复 &』的修正 sed（失败信号）"
  - "复核 `&(struct){...}` 这类 C-only 惯用法的自动改写脚本：替换前后语义是否等价"
  - "批量改写后测试才报参数类型不匹配/取址丢失（失败信号：先改了语义再修）"
created: 2026-10-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a0b3ce-d63b-7184-a4b7-4bd2e6c4fa64
last_verified: 2026-10-09
superseded_by: null
schema_version: 1
related: [c-compound-literal-address-of-rejected-by-cxx17, cast-rewrite-must-absorb-function-call-parens]
---

# 把 `&(T){0}` 机械改写成命名临时变量时，替换正则吃掉 `&` 而替换串不补回，参数就从指针降成了值

## 主张

C 的复合字面量取址 `&(T){0}` 在 C++17 下不合法、要改写成命名临时变量；但**改写必须把取址语义一起
搬过去**。若匹配式覆盖到 `&`（如 `s/&\( WaveCfg_t \) \{ 0 \}/xNullWave/`）而替换串只写变量名，
调用点就从「取临时对象地址」变成「传值」，类型契约被静默改掉；后续得再补一条 sed 把 `&` 加回。
实测一次 enum class 迁移的批量 perl 改写正是这样丢掉 `&`，补回后才 `enum-class tests ok=24 bad=0`。

## 为什么

C 的 `&(T){0}` 里 `&` 是表达式的一部分，语义是「构造 T 临时对象（零初始化）并取它的地址」，用于
传指针参数。机械替换时，正则往往把 `&(...){...}` 整段当匹配对象；替换成 `xNullWave` 后漏掉 `&xNullWave`
的话，实参类型从 `T *` 变成 `T`。在有隐式转换/拷贝构造的地方可能继续编过（静默改语义），没有的地方
才在编译期暴露——所以不能靠「编译过了」判断改写正确。

## 证据（切片命令 ↔ 结果，逐字；切片对长命令有截断）

1. perl 批量替换（匹配含 `&`，替换串无 `&`），随后 grep 回看调用点：
   `$ cd /tmp/enumtest && perl -0pi -e 's/&\( WaveCfg_t \) \{ 0 \}/xNullWave/' tests/unit/test_doppler_ddm.c 2>/dev/null; grep -n 'xNullWave\|WaveCfg_t ) { ' tests/unit/test_doppler_ddm.c…（切片截断）`
   → `130:    eRet = eDopplerDdmInit( &xCtx, xNullWave, eWindowType::eWindowHann );`
   —— 调用点第二实参变成裸 `xNullWave`（第一实参 `&xCtx` 说明该 API 收指针）。
2. 补上变量声明后调用点仍无 `&`：
   `$ cd /tmp/enumtest && sed -n '127,132p' tests/unit/test_doppler_ddm.c && sed -i '' '130i\ WaveCfg_t xNullWave = {};' tests/unit/test_doppler_ddm.c…（切片截断）`
   → `eRet = eDopplerDdmInit( &xCtx, xNullWave, eWindowType::eWindowHann );`
3. 补救 sed 把 `&` 加回，此后 24 个测试 TU 全过：
   `$ cd /tmp/enumtest && sed -i '' 's/eDopplerDdmInit( &xCtx, xNullWave,/eDopplerDdmInit( \&xCtx, \&xNullWave,/' tests/unit/test_doppler_ddm.c && ok=0; bad…（切片截断）`
   → `enum-class tests ok=24 bad=0`

## 边界 / 反例

- 切片的可见输出没有给出「丢 `&` 时 clang 报什么错」——第 3 步的编译/测试输出被截断。本条只主张
  「替换确实丢了 `&`、后续要补回」，不主张某个具体报错文本。
- 实例只覆盖一个调用点、一个文件（`test_doppler_ddm.c`）；同一批量改写是否还在别处丢过 `&`，切片未取证。
- 反向边界：若替换串写成 `&xNullWave`、或改用 AST/类型感知的改写工具，这类坑不存在；本条针对
  「文本正则整段匹配（含 `&`）+ 替换串手写」的改写方式。

## 失败信号（未来命中即该想起本条）

- 批量改 `&(T){...}` 后，测试报实参类型不匹配（指针 ≡ 值），或参数静默被拷贝。
- 改写脚本的匹配串里含 `&`，替换串里却没有；收尾还得追加一条专门「恢复 `&`」的 sed。
- 复核迁移 diff 时只看到 `&(T){0}` 不见了、命名变量出现了，就判改写完成。
