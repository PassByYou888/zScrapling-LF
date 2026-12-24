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