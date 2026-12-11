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
> 本块 review_after 2027-02-13，过期请复核后再依赖。

**画幅**：个人单用户 · 单机 macOS · **双 harness（pi 主力 + Claude Code）** · 中文交流。

**活跃项目**（按近期会话量降序）
- `~/Dev/agent-evo`（设计/调研）+ `~/Dev/evo-kernel`（实现）—— Agent 经验系统自研。
  纯 frontmatter markdown + git 的经验内核，零依赖 Node CLI。
  **挂载现状（2026-09-22）**：**pi 侧桥接已恢复并实测生效** —— 扩展
  `~/.pi/agent/extensions/evo-kernel.ts`（存续件 `ops/integrations/pi-evo-kernel.ts`，
  同日从 `ops/archive/pi-retired-2026-08-12/` 取消归档）。三个钩子均有落盘证据：
  `before_agent_start`→`hook-recall`（recall.jsonl）、`tool_call`→`guard`（guard-hits.jsonl，
  两条规则均为 warn 观察期、非 block）、`session_shutdown`→`hook-session-end`
  （session-refs.jsonl，`harness:"pi"` 标注正确）。
  **Claude Code 已于 2026-11-13 退役**（用户口径「移除 evo-kernel 接入 claude」）：
  三条 hook（`UserPromptSubmit`→`hook-recall` / `SessionEnd`→`hook-session-end` /
  `PreToolUse`→`hook-guard`）从 `~/.claude/settings.json` 整段摘除，连带清掉了另外两条
  更隐蔽的注入/回写通道 —— `~/.claude.json` 里 project 级 `evo-kernel` MCP（`brain/evo-mcp.py`）
  与 `~/.claude/CLAUDE.md` 的 evo 使用段 + primer 块。**primer 安装点随之只剩 `~/AGENTS.md`**：
  留着就等于继续往 Claude 会话灌已退役设计的错误前提。
  doctor 第 6 项从「挂载确认」翻回「**退役确认**」：无挂载 → PASS，残留挂载（含指向他处）→ WARN。
  存续件与恢复步骤在 `ops/integrations/claude-evo-hooks/`。
  沿革：2026-08-12 pi 退役 → 2026-09-22 Claude 接入 → 2026-11-13 Claude 再退役。
  2026-09-22~11-13 这段接入期积压的 claude 登记里，**122 条早期批次 + 2026-11-13 清会话后
  缺 transcript 的全部批次**都不再可蒸馏 —— 这是「有意不接入 / 主动删历史」的账面代价，
  别把它误盘成「半个 harness 失效」。
  **Hermes 侧已于 2026-09-18 退役**（用户口径「摘掉 evo↔hermes hooks」）：三件套从
  `~/.hermes/config.yaml` 摘除，hermes 会话同样不再回流、不再注入、不再走 guard。
  即现**只有 pi 一个 harness 接入 evo**。退役原因：实测 hook 在蒸馏路径上本就被
  `EVO_DRIVER=1` + prompt 哨兵短路（本轮 47 个蒸馏会话在 recall.jsonl 里 0 行），
  对速度无收益；真正的成本在模型思考块（12–43KB 思考/次调用，43KB÷126 字符 = 340 倍）。
  恢复办法写在 config.yaml 被注释掉的那段旁边（三步，含 copies 回 `~/.hermes/agent-hooks/`）。
  存续件仍在 `ops/integrations/hermes-evo-hooks/`（仅存档，不再有 doctor 检查）。
  **执行器也已换成 pi**（同日，`ops/bin/evo-distill.sh`）：不再依赖 hermes 运行时，
  实测量级差异很大 —— 一条 88KB 会话 pi 耗时 **1m33s**、产出 2 条提案，
  而 hermes 同量级要 2–27 分钟（成本全在模型思考块：12–43KB 思考/次调用）。
  pi 侧带全套隔离旗标 `-ne -nc -ns -np --no-session -a`（不加载 evo 扩展/上下文文件/skill/模板）。
- `~/Dev/suc221` —— 无人机避障雷达技术研究（原代号 UCM221，现名 SUC221）。
  2026-12-09 已把散落的 suc221/ucm221 目录整合为统一目录：`doa/`、`pointcloud/pcf_bundle_v2/`（活跃主线，含生产固件）、
  `pointcloud/2.0/`（冻结前身）、`track/`、`cfar/`、`docs/`、`archive/`（旧固件克隆）。
  雷达信号处理：CFAR、测角/DOA、点云、航迹；C 核心 + FreeRTOS + ARM 移植。
- `~/Dev/algommw` —— 算法中间件。

**常用栈**：Node/JS（内核 CLI）· Python（PySide6 可视化、信号处理）· C/C++（嵌入式，
遵本文件的 FreeRTOS 风格约定）· nvim/Lua 配置 · xelatex 中文报告 · pandoc 网页存档。

**检索有两条通道，别只用第一条**（2026-09-14 盲标实测后补）
- `evo recall "<关键词>"` —— 词法自动注入。**实测天花板：降阈值到 0.10 也只有 63% 召回**
  （1292 对全标注：漏 31 : 误 9 = 3.44，且阈值已在最优点附近）⇒ **它够不着的那 37%，必须靠下一条**。
- `evo candidates` → 自己读完挑出相关的 → `evo get --ids a,b` —— **语义粗筛**。
  `candidates` 输出**全量 86 条摘要（约 15KB）、零过滤即最高召回**；`get` 拉全文。
  **当用词法与库内写法不同时（换词/同义/近义，如「nvim 报错」vs 库里的「vim.fs 展开 ~」）主动用它**——
  词法匹配不到不代表库里没有。语义判断由你做，不需要额外模型调用。
  设计依据：`playbook/2026-07-23-rerank-channel-design.md`（形态 B：主 agent 即精筛器）。
- **接手 evo 的后续工作，先读 `~/Dev/evo-kernel/README.md` 的「继续后续工作」节** ——
  那里有现成的判据表（看到什么→做什么）、四个仪表的用途、以及**一批已排除的方向**
  （调阈值 / 换评分公式 / 零模型显著性 / 治长 prompt 过度注入 / 靠加闸门提精度），
  每条都附了排除依据的数字。**没有它，会重新踩一遍已经花了几小时才排除的路。**

**工作方式**：命令与测试结果优先于记忆和推断；失败教训与成功经验同等重要；
重大结论须可证伪——给得出度量口径，而非"更好/更稳"这类断言。
<!-- PRIMER:END -->
