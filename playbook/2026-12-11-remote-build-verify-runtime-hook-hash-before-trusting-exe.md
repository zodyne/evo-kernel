---
id: remote-build-verify-runtime-hook-hash-before-trusting-exe
type: lesson
status: validated
scope: global
domain: packaging
tags: [pyinstaller, runtime-hook, sha256, remote-build, provenance]
triggers:
  - "远端 Windows 上重新打包，要证明这次构建实际装进去的 runtime hook 就是你指定的那份"
  - "改了 runtime hook，远端构建照样退出码 0，但不确定远端那份文件是否也变了（失败信号：只凭『我改过本地那份』）"
  - "EXE 已生成、构建日志无报错，准备直接报告『打包完成，可发测试』"
  - "远端构建工作副本与本地是两份文件，需要机械证据而不是记忆或时间戳"
  - "runtime hook 负责注入路径/环境/清理逻辑，行为不对但构建和启动都不报错（失败信号：hook 版本不对且无提示）"
created: 2026-12-11
evidence: {helpful: 0, harmful: 0}
verified_by: command
source: session:01a235b2-ef8a-774c-89d3-4206318f14c9
last_verified: 2026-12-11
superseded_by: null
schema_version: 1
related: [remote-code-sync-by-hash-with-pre-image-backup, validation-params-readable-from-artifact, replay-corpus-sha256-cross-host-case]
---

# 远端出包要把「实际用的 runtime hook」的 SHA256 读回来对表，而不是只看构建退出码

## 主张

跨机打包（macOS 指挥 → Windows 执行 PyInstaller）时，构建验收里必须有一条**输入侧**断言：从远端把这次构建实际使用的 runtime hook 文件的 SHA256 算出来，与预期值逐字比对（本例 `RUNTIME_HOOK_SHA256: 30c87ee2…` 与「指定值」一致才收工）。构建退出码 0、`dist/*.exe` 生成、日志里没有 hook 报错，这三件都不区分「用的是这一版 hook 还是上一版 hook」。

## 为什么

远端工作副本和本地是两份独立文件：改本地那份不会自动改远端，PyInstaller 也不会因为 hook 内容不同而报错——hook 是「被无条件塞进包里的一段启动期代码」，内容错了构建依然成功、EXE 依然能启动。因此「我用的是指定 hook」这件事只能靠内容哈希证明：日志只记录 hook 被加载，退出码只记录流程走完，只有 sha256 相等才是「这次构建装进去的就是这份」。同一个构建结果里同时给出产物 SHA256 与 hook SHA256，才能把「构建成功」升级成「按指定配置构建成功」。

## 证据（切片命令 ↔ 结果）

- 远端脚本算 hook 哈希并回传带标记的结果（脚本内 `import subprocess,hashlib,json`）：
  `python3 - <<'PY' … remote.run(r'''import subprocess,hashlib,json …''')` ↳ `RUNTIME_HOOK_SHA256: 30c87ee28fd03950001c7c578574cb416c5e7aa905c8b72611584ff2c24f66b0  REMOTE_BUILD_LOG: \\VBoxSvr\D_DRIVE\afm761-dev\viewer\.pytest_cache\remote-sync\exe-build.log`
- 结论句把「成功」拆成两个可核对事实，而不是只说构建通过：
  末条 assistant：「重新构建成功，退出码 0；runtime hook hash 与指定值一致。」
- 同一报告给出产物身份：`Z:\afm761-dev\viewer\dist\mmwave_pointcloud_viewer.exe`，141,117,634 字节，SHA256 `927d88d6…`。

## 边界 / 反例

- 哈希相等只证明**输入**是这份 hook；不证明 hook 逻辑正确，也不证明 EXE 里其它 datas/binaries 收齐了（依赖清单要另看构建日志的 `Bundling` 段）。
- 比对的必须是构建**实际用到**的那份文件路径（远端 spec 里 `runtime_hooks=[...]` 指向的文件），不是本地同名文件或远端的备份副本。
- 换行符会改哈希：Windows 侧若被改成 CRLF，字节级 SHA256 必然对不上，此时先确认是编码漂移还是内容漂移，别直接判「远端没同步」。
- hook 里含路径/环境变量替换时，同一个 hook 在不同机器上行为不同——哈希一致也不等于运行期等价。

## 失败信号

- 构建报告里只有退出码和产物大小，没有任何一行是「远端构建输入文件」的哈希。
- 追问「远端那份 hook 是不是新的」时，回答只有「我改过了」或文件 mtime。
- 构建全绿但运行期行为与改 hook 之前一模一样（疑似装的还是旧 hook），却没有任何哈希证据可查。
