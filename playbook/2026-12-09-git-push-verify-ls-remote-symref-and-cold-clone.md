---
id: git-push-verify-ls-remote-symref-and-cold-clone
type: lesson
status: validated
scope: global
domain: git
tags: [git, push, 验收, ls-remote, symref, clone, 默认分支]
triggers:
  - "刚把一条本地分支推到新远端仓库，要确认远端默认分支是哪个、tip 是哪个提交"
  - "git push 回显成功，但没有开网页/没有 API token，想用命令行验收远端"
  - "本地分支名和远端默认分支名不一样（如 viewer-standalone vs main），不确定推成了什么"
  - "推完之后想证明远端真能拉下来（失败信号：只信 push 的输出就宣布完成）"
created: 2026-12-09
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a254e9-9e1b-777a-ae7d-87302ec63891
last_verified: 2026-12-09
superseded_by: null
schema_version: 1
related: [gitlab-anonymous-private-visibility-check, gitlab-push-to-create-private-project, git-ls-remote-not-found-vs-gh-auth]
---

# 推完不 clone 也要读远端：`git ls-remote --symref <url>` 给出默认分支与 tip，冷克隆再验一次内容

## 主张

推送成功后，验收分两步、都以**远端为唯一信息源**：① `git ls-remote --symref <url>`——第一行
`ref: refs/heads/<branch>	HEAD` 直接告诉你远端默认分支是哪个（不 clone、不需要 token、不需要网页），
下一行给出该分支 tip 的 SHA；② `git clone` 到临时目录（先 `rm -rf` 清干净）读 `git log --oneline`，
证明历史与内容真能被拉下来。两步都对齐同一个 SHA，才算验收完成。

## 为什么

`git push` 的成功回显只说「refs 更新被接受」，不含远端默认分支、也不含「别人拉得到吗」。
本地分支名不等于远端默认分支名——本次本地是分裂分支 `viewer-standalone`，远端默认分支是 `main`，
只看本地状态永远推不出这个结论。而 `--symref` 恰好是「不 clone 就能读到远端 HEAD 指向」的命令：
普通的 `git ls-remote` 只列 refs，`--symref` 才会多打那行 `ref: …	HEAD`。冷克隆则是唯一能同时验证
「对象完整（没缺包）+ 历史正确 + 权限确实可读」的手段，比起在网页上看一眼更可复现。

## 证据（切片命令 ↔ 结果；主机/namespace 略，切片对长命令有截断）

远端 refs：默认分支 `main`，HEAD = `38978ba`：

```
$ cd /Users/zodyne/Dev/afm761-dev && echo "=== remote refs ===" && GIT_SSH_COMMAND='ssh -o BatchMode=yes' git ls-remote --symref git@…
  ↳ === remote refs === ref: refs/heads/main	HEAD 38978ba9f11a81f5e7469809413bf9e87344390c	HEAD 38978ba9f11a81f5e7469809413b
```

冷克隆复核（同一条 tip、同一串历史）：

```
$ rm -rf /tmp/viewer-verify && GIT_SSH_COMMAND='ssh -o BatchMode=yes' git clone -q git@<gitlab-host>:<namespace>/viewer.git /tmp/viewer-verify 2>&1 | ta…
  ↳ 38978ba feat: Viewer 局部世界坐标、回放播放条、兼容独立版调试 TLV 与自适应速度色阶 b366242 fix: 扩大 Viewer 的 Windows 串口接收缓冲 8f64d9a feat: 保存雷达原始 .bin
```

本地分支名与远端默认分支不同名（本地 `viewer-standalone` 的 tip 就是远端 HEAD）：

```
$ cd /Users/zodyne/Dev/afm761-dev && git log --oneline viewer-standalone | head -10 && echo "--- count ---" && git rev-list --count viewer-standalone &&…
  ↳ 38978ba feat: Viewer 局部世界坐标、回放播放条、兼容独立版调试 TLV 与自适应速度色阶 b366242 fix: 扩大 Viewer 的 Windows 串口接收缓冲 8f64d9a feat: 保存雷达原始 .bin
```

## 边界 / 反例

- `ls-remote` 只证明 refs 存在与 tip 一致，不证明项目可见性是 private（那要另做匿名探测，见
  `gitlab-anonymous-private-visibility-check`），也不证明 CI/分支保护会接受后续 push。
- 冷克隆到 `/tmp` 前务必 `rm -rf`：残留目录会让 `git clone` 因「目标已存在且非空」失败，看起来像远端问题。
- 本次两步都通过，没有捕获到失败；本条是「成功验收的样子」，不是「一次抓到过问题的复盘」。
- 远端仓库很大时冷克隆代价高，可以退化为 `git clone --bare --filter=blob:none` 或只 `ls-remote` +
  `git cat-file -t` 抽查；但对象完整性证据强度会下降。

## 失败信号（未来命中即该想起本条）

- 宣布「推完了」的依据只有 `git push` 的输出，没读过远端 refs。
- 在用本地分支名（`xxx-standalone`）描述远端仓库状态，或反问「远端默认分支是哪个」。
- 远端仓库刚建好就要交给别人/CI 用，却没做过一次冷克隆。
