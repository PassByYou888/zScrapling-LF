# zScrapling-LF

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net](https://zpascal.net) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/zScrapling-LF/issues)

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

**面向 Pascal 的本地网页抓取服务：输入网址与规则，输出结构化条目、页面链接或整页 HTML；Scrapling 负责抓取，LingoFuse 负责跨语言 IPC，大结果走 spool 文件 + mmap 零拷贝。**

zScrapling-LF 是 z 系列独立仓库。服务端是一个常驻 Python 进程（`App Scrapling`，端点 `ipc:scrapling`），把 Scrapling 0.5.4 封装成语义明确的 JSON API：`scrapling.info`、`scrapling.health`、`scrapling.ping`、`scrapling.fetch`、`scrapling.extract`、`scrapling.links`、`scrapling.bye`、`scrapling.shutdown`。每个抓取任务在独立子进程中运行 `python -m scraplinglf.worker`，在独立子进程中运行，隔离网络请求与解析异常；单任务超时与并发数都有上限，不会因一个站点卡死整个服务。Pascal 客户端由 7 个 `Scrapling.*.pas` 单元组成，同时附带 13 个已实跑 Demo：命令行 Demo 1508、LCL Studio Demo 1509、10 个实际应用 LCL 窗口 Demo 1570–1579，以及 1 个 Delphi 兼容程序 1580。

协议与零拷贝设计从第一天就与语言无关：服务端返回 JSON envelope，`save_blob=true` 时大 payload（整页 HTML 或 items JSON）写入 spool 文件并返回 `{blob:{path,name,size,sha256,mime}}`，Pascal 侧用 Windows `CreateFileMappingW` + `MapViewOfFile` 直接映射读取。以后接入 C++、Go、Rust、C# 等 30 多种语言时，只需各自实现同一套 JSON envelope 与文件映射，不需要改服务端。

## 本版本验证结果

以下数字均来自 2026-12-25 在单台 Windows x64 机器上的真实运行：

- U 盘 `<zai-root>\tests\scrapling_smoke.py` 用 Scrapling 0.5.4（Python 3.14）实爬 `https://quotes.toscrape.com/` 10 页，得到 100 条 quote，输出 `SMOKE_OK items=100`。
- `python tests\lf_client_smoke.py ipc:scrapling` → `SMOKE PASS passed=10/10`，覆盖 info、health、ping、fetch、fetch+save_blob、extract、extract+save_blob、links、非法 URL 报错、非法规则报错。
- Pascal CLI Demo 1508 四种模式实跑均为 `DEMO_OK`：`fetch`（HTTP 200）、`extract`（items=2，pages=2，每页 10 条）、`links`、`blob`（日志 `zero-copy map OK: mapped=True size=11064`）。
- Pascal LCL Demo 1509 `--auto --mode=extract --pages=2` → `items=2 pages=2`、`DEMO_OK`，截图 `True 996x719`，中文界面渲染正常。
- 2026-12-25 补充 1570–1579 十个实际应用 GUI 全部 `DEMO_OK`（教程目录 137 条、图书比价 11 本、活动 24 场、标签排行 31 标签、主题卡片 10 张、链接地图 28 条、Blob 快照 7830 字节、职位 17 条、4 站巡检全通、性能基准 3 组耗时），1580 Delphi 兼容程序 `DELPHI_COMPAT_OK`；截图见 `demos\pascal\screenshots\`，台账见 `demos\pascal\LEDGER.md`。
- FPC 3.2.2 + Lazarus `lazbuild` 编译 CLI 与 Studio 工程均通过，退出码 0。
- `python -m compileall src scrapling_lf_service.py` 通过。

零拷贝当前实现为「spool 文件 + 客户端内存映射」，不依赖共享内存协议扩展；该边界如实说明，不作为 ABI 级零拷贝宣传。

## 环境要求

- Windows x64（零拷贝映射使用 Windows API；非 Windows 下客户端退化为读入内存）。
- Python 3.11–3.14 之一，安装 `requirements\worker-scrapling.txt`（`scrapling[fetchers]==0.5.4`）；本版本在 Python 3.14 上验证。
- LingoFuse 运行时 DLL：`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`，放在 `deploy\` 或 Demo 的 `Binary\` 目录，不提交进 Git。
- 编译 Pascal 需要 Lazarus 2.x（FPC 3.2.2）与 Z 核心单元（`Z.Core` 等，来自本机核心库，编译期复制到 `Temp\zcore`，不随仓库分发）。

## 快速开始（Windows）

1. **准备 Python 环境**（可放在 U 盘 zAI_Build 目录）：
   ```powershell
   python -m venv <zai-root>\envs\scrapling
   <zai-root>\envs\scrapling\Scripts\python.exe -m pip install -r requirements\worker-scrapling.txt
   ```
2. **写本地配置** `config\service.local.json`（已在 `.gitignore` 中）：
   ```json
   { "python_candidates": ["<zai-root>/envs/scrapling/Scripts/python.exe"] }
   ```
   不写时默认使用当前启动服务的 Python 解释器。
3. **启动服务**：
   ```powershell
   python scrapling_lf_service.py
   ```
   日志写入 `logs\service.log`（标准输出/错误在 `logs\service_out.log`、`logs\service_err.log`）；pid 写入 `logs\service.pid`。
4. **自检**：
   ```powershell
   python tests\lf_client_smoke.py ipc:scrapling
   python tests\lf_client_smoke.py ipc:scrapling --shutdown-server
   ```
5. **编译并运行 Pascal Demo**（源码在 `demos\pascal\`，Q 盘工作副本在 `<demo-dir>`）：
   ```powershell
   lazbuild <demo-dir>\_1508_zScrapling_CLI\zScrapling_CLI.lpi
   lazbuild <demo-dir>\_1509_zScrapling_Studio\zScrapling_Studio.lpi
   <demo-dir>\Binary\_1508_zScrapling_CLI_run.exe --mode=extract --url=https://quotes.toscrape.com/ --max-pages=2
   <demo-dir>\Binary\_1509_zScrapling_Studio.exe --auto --mode=extract --pages=2
   ```
   客户端会自动查找 `<repo>\scrapling_lf_service.py` 并拉起服务，可用 `--base=`、`--endpoint=`、`--no-start` 覆盖。

## 服务 API 摘要

请求为 LingoFuse call：`app=Scrapling`，API 名如 `scrapling.extract`，参数是 JSON 对象；响应统一为 `{ "ok": true, "v": 1, "api": "...", "data": {...}, "meta": {...} }` 或 `{ "ok": false, "v": 1, "error": {"code":"...","message":"...","detail":"..."} }`。

- `scrapling.info` — 名称、版本、App、端点、后端与 Scrapling 版本、并发上限。
- `scrapling.health` — `status`、`backend_ready`、`active`、`jobs`、`ok`、`failed`、`uptime_s`。
- `scrapling.ping` — `{pong:true, ts}`。
- `scrapling.fetch` — `{url, save_blob?, timeout_s?}`；返回状态码、最终 URL、HTML 长度/前若干字符，或 `save_blob=true` 时返回 `blob` 引用。
- `scrapling.extract` — `{url | urls[], rules:[{name, selector, attr?, all?, regex?, join?}], follow?:{enabled, selector?, pattern?, max_pages?, same_domain?}, save_blob?, timeout_s?}`；返回 `items` 或 `items_blob`、`items_count`、`pages_crawled`、`duration_ms`。
- `scrapling.links` — `{url, follow?:{selector?, pattern?, max_pages?, same_domain?}}`；返回去重后的链接列表、`pages_crawled`。
- `scrapling.bye` — 客户端告别（不计入错误）。
- `scrapling.shutdown` — 请求服务正常退出。

错误码：`BAD_REQUEST`、`INVALID_URL`、`INVALID_RULE`、`BACKEND_UNAVAILABLE`、`JOB_TIMEOUT`、`JOB_FAILED`、`TOO_MANY_URLS`、`BUSY`、`INTERNAL`。完整字段与示例见 `docs\API.md`。

## 仓库结构

- `scrapling_lf_service.py` — 服务入口（LingoFuse App `Scrapling`）。
- `src\scraplinglf\` — `config.py`、`proto.py`、`rules.py`、`worker.py`（Scrapling Fetcher 子进程，独立进程隔离）、`engine.py`（任务队列、信号量并发、超时、spool 清理）、`lfbridge.py`（LingoFuse Python 绑定封装）。
- `config\service.json` — 公共配置；`config\service.local.json` — 本机解释器路径（忽略提交）。
- `clients\pascal\` — Pascal 客户端库：`Scrapling.Types`、`Scrapling.Json`、`Scrapling.Protocol`、`Scrapling.Client`、`Scrapling.Blob`、`Scrapling.Service.Manager`、`Scrapling.Facade` 与 `lf\` 绑定；正式副本另放 `E 盘 zScrapling-LF\clients\pascal\`。
- `demos\pascal\` — Demo 源码、说明与截图（1508 CLI、1509 Studio）。
- `tests\` — `lf_client_smoke.py`（10 项服务冒烟）。
- `deploy\` — 本地 DLL 目录（忽略提交）。
- `docs\` — `API.md`、`PASCAL_CLIENT.md`、`BUILD_AND_RUN.md`、`ECOSYSTEM.md`。
- `scripts\`、`source-data\`、`requirements\`、`LICENSES\`、`THIRD_PARTY_NOTICES.md`、`LICENSE`、`llms.txt`。

## 依赖关系

- Python 运行时依赖：`scrapling[fetchers]==0.5.4`（BSD-3-Clause）及其传递依赖（curl_cffi、lxml、cssselect、msgspec、tld、w3lib、protego、anyio、playwright、patchright、browserforge、apify-fingerprint-datapoints 等，随 pip 安装）；服务端不依赖任何模型权重或 GPU。
- LingoFuse：Python 侧从本机已安装的 `lingofuse` 包导入绑定（MIT，作者 Lao Zhang，不随仓库分发），原生侧使用 `deploy\` 中四个 DLL（不随 Git 分发，由本机 LingoFuse 发行目录复制）；Pascal 侧使用 `clients\pascal\lf\lingofuse_import.pas` 与 `lingofuse_helper.pas`（MIT，未修改）。
- Pascal 编译依赖：FPC 3.2.2、Lazarus LCL（Demo 1509）、Z 核心单元（`Z.Core` 等，来自本机核心库，不随仓库分发）。
- 参考项目：zCaption-LF（服务骨架、Pascal 客户端单元风格与 Q 盘 Demo 布局）、zTTS / TTS-LF；上游 Scrapling 0.5.4（https://github.com/D4Vinci/Scrapling）。

## 技术体系构成

- **S07 跨语言 RPC 与分布式系统** — LingoFuse 服务（App `Scrapling`，端点 `ipc:scrapling`）、JSON envelope v1 协议、Pascal 客户端 7 单元、服务自动拉起管理与零拷贝 Blob 映射。
- **网页抓取与结构化提取** — Scrapling 0.5.4 子进程 worker、CSS/XPath 规则提取、正则后处理、翻页/链接发现、并发信号量与任务超时、spool 大结果文件与哈希校验。

## 代码量统计

只统计仓库内源码文件（排除 `Binary`、`Temp`、`logs`、`deploy`、`spool`、`__pycache__`、配置文件与文档、图片）。统计口径：物理行数；代码行排除空行与纯注释行。

- 共 34 个代码文件，15,249 物理行，12,538 代码行。
- Pascal：22 个文件，13,699 物理行，11,190 代码行（客户端 7 单元、LingoFuse 绑定 2 单元、Demo 1508/1509 与 `ScraplingDemo.Kit`、`demos\pascal\Common` 库副本）。
- Python：9 个文件，1,315 物理行，1,124 代码行（服务入口、`src\scraplinglf\*`、`tests\lf_client_smoke.py`）。
- PowerShell：2 个文件，68 物理行，57 代码行（`scripts\start_service.ps1`、`demos\pascal\build_demo.ps1`）。
- Lazarus 窗体：1 个文件，167 物理行（`zScraplingStudio.Form.lfm`）。

## AI 重生成成本假设估算

以下为假设性估算，不代表实际发生费用，代码不一定全部由 AI 生成。沿用保守口径：阅读按 20 倍输入 token、生成按 8 倍输出 token 计。

- 工程输入约 182,000 × 20 = 3,640,000 tokens；输出约 182,000 × 8 = 1,456,000 tokens。
- 低价编码套餐价格约 CNY 184 / 464k 源 token：约 CNY 72（USD 10）。
- 高档前沿模型价格约 CNY 395 / 464k 源 token：约 CNY 155（USD 22）。
- 另需人工审阅、U 盘虚拟环境搭建、真实站点抓取调试与多轮编译验证，均未计入上述金额。

## Demo 与真实截图

Demo 编号沿用 z 系列 Q 盘约定：1508 命令行、1509 Studio 图形界面；均基于真实站点 `https://quotes.toscrape.com/` 与真实 LingoFuse 服务运行。

**1508 zScrapling CLI** — 支持 `fetch`、`extract`、`links`、`blob` 四种模式，输出结果 JSON 与运行日志；`blob` 模式验证 spool 文件内存映射零拷贝。源码与实跑证据在 `demos\pascal\_1508_zScrapling_CLI\`、`<demo-dir>\Binary\_1508_*`。

**1509 zScrapling Studio** — LCL 图形界面（`.lfm` + `.pas` 成对，中文 14pt），可输入网址、选择抓取模式与最大页数并查看日志；`--auto` 自动运行并保存截图。

![zScrapling Studio demo 1509](demos/pascal/screenshots/1509_zScrapling_Studio_extract.png)

## 关于作者

**老张（Lao Zhang）** — 独立开发者，z 系列开源工具。

- QQ: 600585
- GitHub: [PassByYou888](https://github.com/PassByYou888)
- ModelScope: [PassByYou888](https://www.modelscope.cn/models/PassByYou888)
