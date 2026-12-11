---
id: libreoffice-docker-first-run-apt-install-not-minute-scale
type: lesson
status: validated
scope: global
domain: docker
tags: [docker, libreoffice, apt, 渲染, pptx, 超时]
triggers:
  - "想用一次性容器现装 LibreOffice 来渲染 pptx/pdf，指望几分钟出图"
  - "docker run 之后输出目录一直空，容器却还是 Up 状态"
  - "renderer.log 里刷的全是 apt 的 Get:NN http://ports.ubuntu.com 行，看不到 soffice 的任何输出"
  - "没有 PowerPoint/LibreOffice 的本机，需要一个快速渲染 pptx 的兜底方案"
  - "轮询渲染产物时判断「挂了」还是「还在装依赖」"
created: 2026-12-04
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a239ca-ce74-75ce-8eef-5d181559f30f
last_verified: 2026-12-04
superseded_by: null
schema_version: 1
related: [docker-container-apt-huge-deb-download-on-host, macos-soffice-not-on-path-use-app-bundle]
---

# 容器现装 LibreOffice 不是分钟级兜底：整场会话 render/ 始终 total 0，apt 才爬到 Get:117

## 主张

在没有 LibreOffice 的镜像里现装 LibreOffice 来做 pptx 渲染，成本是「一次 apt 装上百个包」，不是几分钟：本次容器从 `Get:1` 一路下到 `Get:117`（含 libgstreamer1.0-0、libwebp7、libbrotli1 这些），`render/` 目录全程 `total 0`、一个 PDF 都没出；最后是 `docker rm -f ppt-review-natalie-nibv1d` 收尾，会话交付物里只有两个 pptx，没有任何渲染图。要判断进度，看 `tail renderer.log` 的 `Get:NN` 和 `docker ps` 的 Status，别把「输出目录空」当渲染失败。

## 证据（切片命令 ↔ 结果）

- 容器起来后第一次轮询：`ls -lh .ppt-review.NiBv1D/render; tail -30 .ppt-review.NiBv1D/renderer.log; docker ps --filter name=…` → `total 0 Get:1 http://ports.ubuntu.com/ubuntu-ports noble InRelease [256 kB] Get:2 …`。
- 后续多次轮询，`Get` 序号单调上升、产物始终空：`Get:38 … libbrotli1 arm64 1.1.0-2ubuntu0.1` → `Get:91 … libgstreamer1.0-0 arm64 1.24.2-1ubuntu0.2` → `Get:117 … libwebp7 arm64 1.3.2-0.4build3`；同期 `ls .ppt-review.NiBv1D/render/*.pdf 2>/dev/null` 没有任何输出。
- 收尾时容器还在：`docker rm -f ppt-review-natalie-nibv1d; rm -rf -- "$PWD/.ppt-review.NiBv1D"; ls -lh 'Natalie_I_Can_Help_Speech.pptx' 'Natalie_I_Can_Help_Speech_…'` → 打印 `ppt-review-natalie-nibv1d`，目录里只剩原稿与 `Natalie_I_Can_Help_Speech_配乐版.pptx`（21M）。

## 为什么

「现装」意味着 `apt-get install libreoffice*` 要拉几百个依赖包，其中不少是 gstreamer/webp 这类体积大且与渲染无直接关系的包；在受限网络下这是十几分钟量级。这段时间容器状态是 Up、渲染进程一行都没跑，所以输出目录必然为空——两个信号（空目录 / Up）叠加起来很像「挂在渲染里」，实际只是还在装。

## 边界 / 反例

- 如果镜像已预装 LibreOffice（或本地有 `docker commit` 过的成品镜像），这一整段开销不存在，该路径仍是可用的。
- 本条**只证明了「会话内出不来 PDF」，没有证明「装完之后能不能渲染」**：容器被 `rm -f` 时仍在装包，soffice 是否跑通过未知。
- 网络条件强相关：ports.ubuntu.com 在本次环境里速度很差；换到快源或宿主侧预下 deb（见 `docker-container-apt-huge-deb-download-on-host`）会改变结论。

## 失败信号

- `docker ps` 里容器是 Up，但 `render/` 一直 `total 0`，`renderer.log` 全是 `Get:` 行。
- 连续多次轮询 `Get:NN` 只涨几十个，页面级产物始终没有。
- 收尾 `docker rm -f` 时容器还活着（说明它从未跑完初始化）。
