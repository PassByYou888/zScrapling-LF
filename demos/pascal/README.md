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


## 2026-12-25 补充实际应用 Demo（1570–1580，实跑与截图）

本次全部新增 Demo 均按知识库 UI 刚性红线用 `.lfm` + `.pas` 成对实现（`{$R *.lfm}`、`Application.Scaled := False`、正文 `Font.Height = -16`），全部经 `lazbuild` 编译并通过 `--auto` 实跑，日志末尾 `DEMO_OK`；截图为真实窗口 PNG（归档在 `screenshots\`），业务导出文件写在 Q 盘工作副本的 `Binary\`。

- **1570 `_1570_zScrapling_TutorialOutline`** — 教程目录：梳理 Python 官方教程目录；实跑：目录条目 137 条，页面 1；截图 `screenshots\1570_zScrapling_TutorialOutline.png`。
- **1571 `_1571_zScrapling_BookPriceCompare`** — 书价比对：采集 books.toscrape.com 图书与价格；实跑：采集 11 本图书，页面 1；截图 `screenshots\1571_zScrapling_BookPriceCompare.png`。
- **1572 `_1572_zScrapling_EventScout`** — 活动侦察：抓取 Python 官方活动；实跑：收录 24 场活动，页面 1；截图 `screenshots\1572_zScrapling_EventScout.png`。
- **1573 `_1573_zScrapling_TagRanking`** — 标签排行：统计名言标签热度；实跑：标签出现 47 次，独立标签 31 个，页面 2；截图 `screenshots\1573_zScrapling_TagRanking.png`。
- **1574 `_1574_zScrapling_ThemeCards`** — 主题名言卡片：抓取 tag/love 名言；实跑：整理 10 张主题卡片；截图 `screenshots\1574_zScrapling_ThemeCards.png`。
- **1575 `_1575_zScrapling_LinkAtlas`** — 链接地图：分类整理链接；实跑：链接 28 条（tag=28）；截图 `screenshots\1575_zScrapling_LinkAtlas.png`。
- **1576 `_1576_zScrapling_BlobSnapshot`** — 零拷贝快照：保存网页 Blob 并回读；实跑：归档 7830 字节，mmap=True，已写 blob_vault.html；截图 `screenshots\1576_zScrapling_BlobSnapshot.png`。
- **1577 `_1577_zScrapling_JobsDigest`** — 招聘摘要：抓取 Python 官方招聘页；实跑：采集 17 个职位，页面 1；截图 `screenshots\1577_zScrapling_JobsDigest.png`。
- **1578 `_1578_zScrapling_BatchSitePulse`** — 批量站点巡检：4 个真实站点 HTTP 检测；实跑：巡检 4 站，HTTP 有响应 4 站；截图 `screenshots\1578_zScrapling_BatchSitePulse.png`。
- **1579 `_1579_zScrapling_CrawlBench`** — 抓取基准：fetch 与 1/3 页 extract 耗时；实跑：fetch=3125ms；extract 1页=3125ms / 3页=4719ms；截图 `screenshots\1579_zScrapling_CrawlBench.png`。
- **1580 Delphi 兼容** — zScrapling_Compat.exe（Delphi 37 Win64 控制台）；实跑：DELPHI_COMPAT_OK，BLOB mapped=True size=11064。

常用运行方式（示例）：

```powershell
.\Binary\_1570_zScrapling_TutorialOutline.exe --auto --base=<demo-dir> --json=result.json --log=run.log --shot=screen.png
```

每个新增 GUI Demo 都接受 `--auto --base=<demo-dir> --json=<result.json> --log=<run.log> --shot=<screen.png>`，并支持 `--url=` / `--input1=` / `--extra=` / `--input2=` 覆盖默认输入；默认值均指向可访问的真实公开站点，可直接点击窗口按钮复跑。
