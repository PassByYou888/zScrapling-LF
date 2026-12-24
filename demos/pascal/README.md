# zScrapling-LF Pascal Demo（<demo-dir>）

本目录是 **zScrapling-LF**（LingoFuse 服务，App `Scrapling`，端点 `ipc:scrapling`，后端 Scrapling 0.5.4）的 Pascal / Lazarus 客户端演示工程，供 FPC 3.2.2 + Lazarus 直接编译运行。

## 目录结构

- `Common\` — Pascal 客户端库（`Scrapling.Types/Json/Protocol/Client/Blob/Service.Manager/Facade.pas`）+ LingoFuse 绑定（`lingofuse_import.pas`、`lingofuse_helper.pas`）+ 演示工具 `ScraplingDemo.Kit.pas`。
- `_1508_zScrapling_CLI\` — 命令行 Demo 源码（`zScrapling_CLI.lpr/.lpi`），四种模式：单页抓取 / 规则提取 / 链接发现 / 零拷贝 Blob。
- `_1509_zScrapling_Studio\` — LCL 图形界面 Demo（`.lfm` + `.pas` 成对，标题「zScrapling-LF Studio」），支持 `--auto` 自动跑并用 `PrintWindow` 存 PNG 截图。
- `Binary\` — 运行产物：`_1508_zScrapling_CLI_run.exe`、`_1509_zScrapling_Studio.exe`、4 个 LingoFuse DLL、实跑日志 `*_run.log` 与结果 `*_result.json`。
- `screenshots\` — GUI 自动模式截图 `1509_zScrapling_Studio_extract.png`（996x719）。
- `Temp\zcore\` — 编译期本地 Z 核心单元副本（来自 `<zcore>` 的 `Z.Core` 等）；`Temp\dcu\` 为编译输出。

## 运行前提

- 服务端仓库位于 `<repo>`（`scrapling_lf_service.py` + `src\scraplinglf\`），本地配置 `<repo>\config\service.local.json` 指向 U 盘 venv `<zai-root>\envs\scrapling\Scripts\python.exe`。
- 客户端 `TScraplingServiceManager` / `TScraplingFacade.EnsureService` 会自动查找并拉起服务；也可手动启动：
  ```powershell
  cd <repo>
  python scrapling_lf_service.py
  ```
- 测试服务端：`python <repo>\tests\lf_client_smoke.py ipc:scrapling`（应 10/10 PASS）。

## CLI Demo（1508）

```powershell
cd <demo-dir>
.\Binary\_1508_zScrapling_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2 `
  --json=<demo-dir>\Binary\_1508_extract_result.json --log=<demo-dir>\Binary\_1508_extract_run.log
```

`--mode=fetch|extract|links|blob`；`--no-start` 可禁止自动拉起服务；`--base=`、`--endpoint=` 可覆盖服务路径与端点。若手工启动服务，先设置环境变量 `SCRAPLING_LF_ROOT=<repo>`。

## GUI Demo（1509）

```powershell
cd <demo-dir>
.\Binary\_1509_zScrapling_Studio.exe --auto --mode=extract --pages=2 `
  --url=https://quotes.toscrape.com/ --json=<demo-dir>\Binary\_1509_extract_result.json `
  --log=<demo-dir>\Binary\_1509_extract_run.log --shot=<demo-dir>\screenshots\1509_zScrapling_Studio_extract.png
```

界面字段：目标网址、抓取模式（单页抓取 / 规则提取 / 链接发现 / 零拷贝 Blob 验证）、最大页数、开始爬取按钮、状态标签、只读日志框；正文 14pt、标题 15pt 加粗，窗体为 `.lfm` + `.pas` 成对实现（保留 `{$R *.lfm}`）。

## 编译（FPC 3.2.2 / lazbuild）

```powershell
cd <demo-dir>
powershell -File build_q_demo.ps1
```

## 实跑结果（2026-12-25）

- fetch — DEMO_OK，HTTP 200，HTML 已保存到 spool；证据 `Binary\_1508_fetch_run.log`。
- extract — DEMO_OK，items=2 pages=2（每页 10 条 quote）；证据 `Binary\_1508_extract_run.log` / `_1508_extract_result.json`。
- links — DEMO_OK，links=36 pages=2；证据 `Binary\_1508_links_run.log` / `_1508_links_result.json`。
- blob — DEMO_OK，`zero-copy map OK: mapped=True size=11064`；证据 `Binary\_1508_blob_run.log` / `_1508_blob_result.json`。
- GUI auto extract — DEMO_OK，items=2 pages=2，截图 `True 996x719`；证据 `Binary\_1509_extract_run.log` / `screenshots\1509_zScrapling_Studio_extract.png`。

## 与仓库的关系

源码与说明同步存放在 `<repo>\demos\pascal\`；Pascal 库正式副本在 `<pascal-lib>\clients\pascal\`。本目录 `Common\` 是 `<repo>\clients\pascal\` 的拷贝，`Temp\zcore\` 是 Z 核心单元的编译期本地副本，二者不要手改，改源头后重新复制。