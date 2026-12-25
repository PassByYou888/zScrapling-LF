# <demo-dir> 台账

- 所属项目：zScrapling-LF（LingoFuse 服务化爬虫，App `Scrapling`，端点 `ipc:scrapling`，后端 Scrapling 0.5.4）
- 建立日期：2026-12-25
- 库源码：`<repo>\clients\pascal\`（同步副本 `<pascal-lib>\clients\pascal\`）
- 服务端：`<repo>\`
- 构建缓存：`<zai-root>\envs\scrapling`（venv）

## Demo 编号

- 1508 — `_1508_zScrapling_CLI` — 命令行（4 模式）— 通过（2026-12-25）— 证据 `Binary\_1508_{fetch,extract,links,blob}_run.log` + `_result.json`。
- 1509 — `_1509_zScrapling_Studio` — LCL 图形界面（.lfm+.pas，中文 14pt）— 通过（2026-12-25）— 证据 `Binary\_1509_extract_run.log` + `screenshots\1509_zScrapling_Studio_extract.png`。

编号说明：Q 盘 `QPascal_Demo`/`CaptionPascal_Demo` 已用至 1505，zCrawl-LF 用了 1506/1507，本目录顺延从 1508 起。

## 验收摘要

- 1508 四模式均打印 `DEMO_OK`；`blob` 模式输出 `zero-copy map OK: mapped=True size=11064`。
- 1509 `--auto --mode=extract --pages=2` 输出 `items=2 pages=2`、`DEMO_OK`，截图 996x719，中文渲染正常。
- 服务端自检 `<repo>\tests\lf_client_smoke.py` 10/10 PASS。

## 已知事项

- 客户端日志中的 `(0.00s wall)` 为计时字段展示问题（服务端 `elapsed_ms` 与功能正常），后续版本修正。
- 从 SMB 路径首次直接启动新编译的 Studio exe 时，本机可能被系统安全提示拦截；可先把 `Binary\` 复制到本地盘运行（实跑证据即从本地副本生成，服务与截图路径不变）。

## 补充 Demo 验收（2026-12-25，1570–1579）

- **1570 TutorialOutline**：教程目录：梳理 Python 官方教程目录；实跑结果：目录条目 137 条，页面 1；`DEMO_OK`；截图 `screenshots\1570_zScrapling_TutorialOutline.png`。
- **1571 BookPriceCompare**：书价比对：采集 books.toscrape.com 图书与价格；实跑结果：采集 11 本图书，页面 1；`DEMO_OK`；截图 `screenshots\1571_zScrapling_BookPriceCompare.png`。
- **1572 EventScout**：活动侦察：抓取 Python 官方活动；实跑结果：收录 24 场活动，页面 1；`DEMO_OK`；截图 `screenshots\1572_zScrapling_EventScout.png`。
- **1573 TagRanking**：标签排行：统计名言标签热度；实跑结果：标签出现 47 次，独立标签 31 个，页面 2；`DEMO_OK`；截图 `screenshots\1573_zScrapling_TagRanking.png`。
- **1574 ThemeCards**：主题名言卡片：抓取 tag/love 名言；实跑结果：整理 10 张主题卡片；`DEMO_OK`；截图 `screenshots\1574_zScrapling_ThemeCards.png`。
- **1575 LinkAtlas**：链接地图：分类整理链接；实跑结果：链接 28 条（tag=28）；`DEMO_OK`；截图 `screenshots\1575_zScrapling_LinkAtlas.png`。
- **1576 BlobSnapshot**：零拷贝快照：保存网页 Blob 并回读；实跑结果：归档 7830 字节，mmap=True，已写 blob_vault.html；`DEMO_OK`；截图 `screenshots\1576_zScrapling_BlobSnapshot.png`。
- **1577 JobsDigest**：招聘摘要：抓取 Python 官方招聘页；实跑结果：采集 17 个职位，页面 1；`DEMO_OK`；截图 `screenshots\1577_zScrapling_JobsDigest.png`。
- **1578 BatchSitePulse**：批量站点巡检：4 个真实站点 HTTP 检测；实跑结果：巡检 4 站，HTTP 有响应 4 站；`DEMO_OK`；截图 `screenshots\1578_zScrapling_BatchSitePulse.png`。
- **1579 CrawlBench**：抓取基准：fetch 与 1/3 页 extract 耗时；实跑结果：fetch=3125ms；extract 1页=3125ms / 3页=4719ms；`DEMO_OK`；截图 `screenshots\1579_zScrapling_CrawlBench.png`。
- **1580 DelphiCompat**：zScrapling_Compat.exe（Delphi 37 Win64 控制台）；dcc64 编译通过并实跑：DELPHI_COMPAT_OK，BLOB mapped=True size=11064。

新增 GUI 均为 `.lfm` + `.pas` 成对实现并通过实机复验，源码与截图已同步到 `demos\pascal\`；Q 盘工作副本保留各自的 `result.json` 与 `run.log`。
