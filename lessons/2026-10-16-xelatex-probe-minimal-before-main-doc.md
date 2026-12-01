---
id: xelatex-probe-minimal-before-main-doc
type: lesson
status: candidate
scope: global
domain: latex
tags: [xelatex, ctex, listings, cjk, probe, minimal-repro]
triggers:
  - '往 ctex/xelatex 长文档里加 listings 代码块并要中文注释正常排出'
  - '不确定 listings + xeCJK 能不能排出 CJK 注释，直接改主文档怕大面积返工'
  - '想先用最小 .tex 验证宏包组合，需要可复核的判据而不是只看 rc'
  - '验证完的 _probe.tex / _probe.pdf 临时产物该怎么收尾（失败信号：混进交付目录）'
created: 2026-10-16
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:4430c1be-bb9b-4952-aad9-3141408620e1
last_verified: 2026-10-16
superseded_by: null
schema_version: 1
related: []
---

# 改长文档前先用最小 _probe.tex 验证高风险宏包组合

## 主张

往 ctex/xelatex 长文档里引入没把握的宏包组合（本次是 listings 排中文注释）前，先写一份最小 `_probe.tex` 单独编译，并用 `pdftotext` 读回产物确认目标内容真的排出来了；配方敲定后再改主文档，最后删掉 probe 及其辅助文件。

## 证据（本会话切片，命令 ↔ 结果）

- 写/改文件清单里先出现 `docs/_probe.tex`，此时主文档尚未被改。
- probe 首跑失败，提前暴露问题：`pass1 rc=1 pass2 rc=1 --- hard errors --- 40:! Class ct...`；调整后再跑 `pass1 rc=0 pass2 rc=0 --- hard errors --- --- missing chars: 0`。
- 不只看 rc，还读回 PDF 文本验证 CJK：`pdftotext -layout _probe.pdf - | sed -n '30,80p'` ↳ `=== full page text === # 中文注释：检查 listings 能否排出 CJK f_fast = 2 * k * R / c + 2 * v / lam ...`。
- 收尾清理：`rm -f docs/_probe.tex docs/_probe.aux docs/_probe.log docs/_probe.pdf docs/_probe.out`。

## 边界

- 判据要落在读回内容上（pdftotext 里出现中文注释）；`rc=0` 不足以证明 listings 真的排出了 CJK。
- probe 只能覆盖被抽出的最小组合，主文档还有自己的导言区差异；配方搬进主文档后仍需整体编译复核（本会话主文档最终为 `rc=0 errors: 0 | missing: 0 | overfull: 0 pages: 35`）。
- 临时 probe 文件必须删除，避免混进交付目录。
