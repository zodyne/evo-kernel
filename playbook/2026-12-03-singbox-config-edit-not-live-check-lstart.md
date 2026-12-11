---
id: singbox-config-edit-not-live-check-lstart
type: lesson
status: validated
scope: global
domain: macos-networking
tags: [sing-box, launchd, config, restart, lstart, mtime, verification]
triggers:
  - "改完 ~/.sing-box/config.json 就地测效果，行为完全没变（失败信号：check 通过但流量路径照旧）"
  - "launchd 常驻服务的配置文件 mtime 比进程启动时间新"
  - "要在不影响线上代理的情况下试一条新路由规则"
  - "想判断某条配置到底有没有进入正在运行的实例"
created: 2026-12-03
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a23981-5ef5-7415-9012-b9bca40d73e5
last_verified: 2026-12-03
superseded_by: null
schema_version: 1
related: [singbox-config-doc-validate-with-real-check, launchd-list-print-diagnose-job]
---

# 改配置文件 ≠ 已生效：先比进程启动时间与配置 mtime，再谈规则效果

## 主张

对 launchd 常驻的代理/服务（本次是 `com.zodyne.sing-box`），改 `~/.sing-box/config.json` 后不会自动进入正在运行的进程。判据只有一条：**进程启动时间（`ps -o lstart`）早于配置文件的 mtime，则这次改动从未被加载**，此时任何「规则没效果」的测量都是在测旧配置。要让改动生效必须重启服务；只想验证规则本身，则用另一个端口起临时实例。

## 为什么

配置是进程启动时读入内存的，文件改动只落在磁盘上。`sing-box check` 通过只证明 JSON 合法，不证明运行实例用了它。把「文件已改 + check OK」当成「规则已生效」，会把旧配置的表现误记到新规则头上，得出「这条 direct 规则没用」的错误结论。

## 证据（本会话命令 ↔ 结果）

- 改动落盘：`cp ~/.sing-box/config.json …bak-20261203-pre-tsnet-direct` 后用 python 插入路由 → `inserted .ts.net → direct-out`、`sing-box check: OK`。
- 文件时间：`ls -la ~/.sing-box/config.json*` → `config.json` 为 `1912` 字节、`Dec 3 09:39`。
- 运行实例：`launchctl list | rg -i "sing|shadow|rocket"` → `856  0  com.zodyne.sing-box`；`ps -o pid,lstart,command -p 856` → `856 Wed Nov 18 08:35:51 2026`。**启动时间比配置改动早 15 天**，故改动未加载。
- 实际测新规则时另起了临时实例（`/tmp/sb-test.json`，监听 `<loopback>:18080`，`route rules unchanged`、`check OK`），测完 `pkill -f "/tmp/sb-test.json"` + 删除临时文件，未动线上进程。
- 收尾：`cp config.json.bak-… config.json && cmp -s …` → `restore: 字节级一致 sing-box check: OK`，线上配置回到改动前。

## 边界 / 反例

- 若服务支持热加载（SIGHUP / 自带 reload），重启不是唯一路径；本条只主张「用 lstart vs mtime 判断是否加载」，不主张所有守护进程都必须重启。
- 反过来，进程启动时间晚于 mtime 也不等于配置一定生效（可能读的是别处的配置/被环境变量覆盖）——还需 `lsof -p <pid>` 或服务日志确认实际读取路径。
- 临时代理实例换了监听端口，调用方必须显式指向该端口，否则测到的仍是线上实例。

## 失败信号（未来命中即该想起本条）

- 改完配置立刻复测，结果和改动前一模一样，却开始怀疑规则写法或软件版本。
- 用 `sing-box check` / JSON 解析成功当作「已生效」的证据。
- 线上进程几周没重启，却声称它的新配置「实测无效」。
