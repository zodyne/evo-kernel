---
id: ghostty-validate-config-skips-missing-shader-file
type: lesson
status: candidate
scope: global
domain: ghostty
tags: [ghostty, validate-config, custom-shader, 校验盲区]
triggers:
  - "ghostty 配置校验通过但 shader 没生效"
  - "custom-shader 指向的文件被删/改名，+validate-config 仍退出 0（失败信号）"
  - "删/搬 shader 文件后想确认配置是否还合法"
  - "把 +validate-config 的退出码当配置健康的唯一判据之前"
created: 2026-09-28
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:a84bc6ec-4c91-4232-ad54-913dee7f7bbc
last_verified: 2026-09-28
superseded_by: null
schema_version: 1
related: [ghostty-show-config-default-docs-query]
---

# ghostty +validate-config 对 custom-shader 指向不存在的文件仍退出 0

## 主张

`ghostty +validate-config` 只校验配置项本身，不校验 `custom-shader` 引用的文件是否存在：指向 `definitely-not-here.glsl` 与指向真实 shader 的退出码都是 0、无输出。所以「校验通过」不等于「配置生效」；删/搬 shader 或主题文件后，要另行 `ls`/stat 每个被引用路径，再用 `+show-config` 看生效值。

## 为什么

本切片在改 ghostty 配置时，用一份 `custom-shader = ~/.config/ghostty/shaders/definitely-not-here.glsl` 的坏配置直接做了对照实验，validate-config 照样放行；与此同时，仓库里一个 14 字节、被当主题的 `catppuccin.ini` 也是靠人工 `grep` 引用关系才发现的（删除后校验仍 `退出码=0`）。这类「校验器看不见引用完整性」的盲区只能靠人工补检查。

## 边界

- 切片里对「未知主题名」的对照组输出被截断，不要声称 validate-config 对主题名会报错；本条只覆盖 `custom-shader` 缺文件。
- 切片未记录 ghostty 版本；结论以本机这次实测为准。
- 校验通过不代表运行时一定抛出可见错误，也不代表 shader 编译通过。

## 证据（切片命令 ↔ 结果）

- `printf 'custom-shader = ~/.config/ghostty/shaders/definitely-not-here.glsl\n' > /tmp/badshader.conf` → `退出码=0`
- 对照：指向真实 shader → `退出码=0`
- 删除 `config/ghostty/themes/catppuccin.ini` 后 `ghostty +validate-config --config-file=config/ghostty/config` → `退出码=0（0 且无输出 = 通过）`
- `配置里列出的可切换 shader vs 实际存在的文件` → 逐个文件存在性检查（说明这类检查是另做的）
