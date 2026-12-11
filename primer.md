# K0a primer（常驻背景块）

> **权威副本**。安装到 `~/AGENTS.md`（pi 唯一安装点；`~/.claude/CLAUDE.md` 自 2026-11-13
> Claude Code 退役后**不再是**安装点，见下方退役段）。
> 2026-09-14 订正：**pi 已真实回归，作为主力 harness**（日常会话在 pi；本文件下方的
> 知识检索协议即 2026-09-12 改写的「pi 实况版」）。
> 「pi 已于 2026-08 退役」对应的是 2026-08-12 的一次**正式退役**（留档
> `ops/archive/pi-retired-2026-08-12/`），但该决定**已被推翻**——
> 那是已失效的旧状态，**不是临时回归**，后续不要把 pi 当过渡态处理。
> doctor 第 17 项比对安装点与本文件是否一致——改这里要重装，改那边要同步回来。
> 安装：`evo primer --install`
>
> **`review_after: 2027-02-13`（90d）**。设计 §8.2#1 点名的头号失败模式是
> "primer 变陈旧、常驻错误前提"——过期即复核，别让它带着旧事实进每一次对话。
> 内容依据（2026-07-27 实测）：库内 domain 分布 + session-refs 的项目路径统计，
> 不是凭印象写的。

<!-- PRIMER:BEGIN -->
## 用户画像与活跃领域

> 常驻背景，用于准确理解请求意图。经验库在 `~/Dev/evo-kernel`（`evo recall` 检索）。
> review_after 2027-02-13。

**画幅**：个人单用户 · 单机 macOS · **pi 单一 harness**（Claude Code 2026-11-13、Hermes 2026-09-18
均已退役，接入沿革与恢复步骤见 `ops/integrations/`）· 中文交流。

**活跃项目**
- `~/Dev/agent-evo`（设计/调研）+ `~/Dev/evo-kernel`（实现）—— 经验内核：frontmatter markdown + git，
  零依赖 Node CLI。退役期积压的登记多半已不可蒸馏（transcript 已删），别误盘成「半个 harness 失效」。
- `~/Dev/suc221` —— 无人机避障雷达（原代号 UCM221）。`doa/`、`pointcloud/pcf_bundle_v2/`（活跃主线，
  含生产固件）、`pointcloud/2.0/`（冻结前身）、`track/`、`cfar/`、`docs/`、`archive/`。
  CFAR、测角/DOA、点云、航迹；C 核心 + FreeRTOS + ARM 移植。
- `~/Dev/algommw` —— 算法中间件。

**常用栈**：Node/JS（内核 CLI）· Python（PySide6 可视化、信号处理）· C/C++（嵌入式，遵 FreeRTOS
风格）· nvim/Lua 配置 · xelatex 中文报告 · pandoc 网页存档。

**检索有两条通道，别只用第一条**
- `evo recall "<关键词>"` —— 词法自动注入。**实测天花板 63% 召回**（1292 对全标注：漏 31 : 误 9），
  **它够不着的那 37% 必须靠下一条**。
- `evo candidates` → 自己读完挑相关的 → `evo get --ids a,b` —— 语义粗筛，零过滤即最高召回。
  用词与库内写法不同时（换词/同义，如「nvim 报错」vs「vim.fs 展开 ~」）主动用它。
- 接手 evo 后续工作，**先读 `~/Dev/evo-kernel/README.md` 的「继续后续工作」节**：判据表、
  四个仪表的用途、一批已排除方向（调阈值 / 换评分公式 / 零模型显著性 / 治长 prompt 过度注入 /
  靠加闸门提精度），每条都附数字。没有它会重踩一遍几小时才排除的路。

**工作方式**：命令与测试结果优先于记忆和推断；失败教训与成功经验同等重要；重大结论须可证伪——
给得出度量口径，而非「更好/更稳」这类断言。
<!-- PRIMER:END -->
