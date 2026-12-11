---
id: single-stream-curl-stalls-at-1-2mb-use-range-chunks-resume
type: lesson
status: validated
scope: global
domain: networking
tags: [curl, download, range-request, resume, sha256, flaky-network]
triggers:
  - "curl 拉几十/上百 MB 的包，每次都卡在 1-2 MB 处报 Operation timed out after N seconds with X out of Y bytes"
  - "下载大文件反复重试仍不前进，准备归因到「文件服务器限速」或「链接坏了」"
  - "要给 CI/构建镜像预拉 SDK 工具链，需要一条能续传、能自证的下载路径"
  - "下载完成后想证明拿全了（失败信号：只看 curl 退出码或 http_code）"
  - "分段并发下载脚本里想用 `-w 'header{content-range}'` 读响应头，curl 报 unknown --write-out variable"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23afc-39b2-77e9-bcc0-8e3d70f8f378
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [download-http-200-incomplete-verify-sha256, curl-range-probe-302-fake-slow-speed]
---

# 单流 curl 在这条链路上必死在 1–2 MB：改 1 MB 分块 range 并发 + `.ranges-<file>` 续传，再用上游 SHA-256 对账

## 主张

同一条链路下，单流 `curl` 拉大包**每次都停在 1–2 MB**（160s 收 1.88 MB / 157 MB；150s 收 2.19 MB / 95 MB；120s 收 1.37 MB / 53 MB），
不是"偶尔断"。可行的做法是：按固定 1 MB 切块发 `--range` 请求、并发若干块、把已完成块记录到 `.ranges-<file>` 缓存，
下一轮只补缺块；最终用**上游公布的 SHA-256** 判定完成（cmake 3.29.2 得到 `0416c70c…1eab5`，与 `cmake.org/.../cmake-3.29.2-SHA-256.txt` 一字不差）。
只看 `http_code`/退出码会误判——单块 `--range 0-4095` 是能稳定拿到 `206` 的。

## 为什么

链路能建立连接、也能稳定拿到 1 MB 级别的分块（单块 206 正常、单连接测速约 27–74 KB/s），但长连接的持续吞吐会在 1–2 MB 处被掐断；
超时是客户端 `--max-time` 到点，服务端其实还在慢慢发，于是每轮都"差一点点"。
把传输拆成可重试的小块，把"已完成"变成可持久化的账本，就避开了单连接寿命这个变量；哈希则是唯一不依赖传输过程的自证手段。

## 证据（切片命令 ↔ 结果）

- `curl -fsSL --max-time 160 … gcc-arm-none-eabi-10.3-2021.10-x86_64-linux.tar.bz2` →
  `curl: (28) Operation timed out after 160006 milliseconds with 1883654 out of 157089706 bytes received`。
  同批另一份 `… with 2194990 out of 95285496 bytes`、再一份 `… with 1375813 out of 53241956 bytes`（cmake）。
- 单块 range 正常：`curl --noproxy '*' --http1.1 --range 0-4095 -fs …` → `206 bytes…`；
  多主机探测 `archive.ubuntu.com 206 262144 56866 B/s`、`us.archive.ubuntu.com 206 262144 74344 B/s`（都是 206 且能收满一个块）。
- 块账本：`.ranges-cmake` 统计出 `{'complete': 48, 'part-incomplete': …, 39845888 475136 ok, 48234496 233472 ok}`——
  说明失败轮次留下了"完整块 + 半块"，续传就是只重拉半块那几段。
- 收尾自证：`python3 fetch-sdk-assets.py --direct --jobs 4 cmake` → `0416c70cf88e8f92efcbfe292e181bc09ead7d70e29ab37b697522c01121eab5  cmake-3.29.2-linux-x86_64.tar.gz`，
  与先前从 `cmake.org/files/v3.29/cmake-3.29.2-SHA-256.txt` 抓到的期望值一致。

## 边界 / 反例

- `--jobs` 开太大反而更糟：`--jobs 12` 那一轮仍失败，`--jobs 4` 成功；但这中间还换了块大小/修了脚本，别把"4 并发"当定论，只当"并发不是越多越好"。
- 块大小固定 1 MB 时最后一块会短，续传要按响应里的 `Content-Range` 判断，不能按块号直接算偏移。
- curl 8.7.1 下写 `-w 'header{content-range}'` 会报 `curl: unknown --write-out variable: 'header{content-range'`，
  要写成 `%header{content-range}`——这一条会让整轮分块脚本在"校验"环节空转。
- 上游没给哈希时（比如厂商只给页面链接），本条退化为"分块续传 + 大小对账"，自证强度下降；此时别声称拿全了。
