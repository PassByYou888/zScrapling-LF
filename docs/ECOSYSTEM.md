# 爬虫开源生态与 zScrapling-LF 的后续接入

本页为仓库内的精简版；完整索引（1016 条去重仓库、分类榜、Top 100、CSV）在知识库：

- `<kb>\70_L5_AI\爬虫开源生态索引.md`
- `<kb>\70_L5_AI\爬虫开源生态索引.csv`
- 原始数据与脚本：`<work>\raw_search*.json`、`merge_index.py`

## 为什么第二个接 Scrapling

- 110k star、BSD-3-Clause、Python 智能抓取库，自适应元素定位、自带 Fetcher（基于 curl_cffi 的浏览器指纹 HTTP 客户端），无模型权重、纯 CPU，适合作为独立于 Scrapy 的第二个轻量后端。
- 每个 job 仍用独立子进程 `python -m scraplinglf.worker`，通过 JSON 文件交换 job/result；网络错误、解析异常与 worker 崩溃都不会影响常驻服务。
- 服务端协议与客户端语言解耦：同一套 JSON envelope + spool Blob 约定，后续 C++/Go/Rust/C# 等 30 多种语言只需实现客户端。

## 首批接入顺位（一次一个）

1. **Scrapy（已接入，zCrawl-LF v0.1.0）** — 通用抓取框架，IPC `ipc:crawl`。
2. **D4Vinci/Scrapling（已接入，zScrapling-LF v0.1.0）** — 自适应选择器抓取，curl_cffi Fetcher，适合做轻量规则提取后端，IPC `ipc:scrapling`。
3. **adbar/trafilatura**（Apache-2.0，7.4k star）— 纯 Python 正文提取，零模型、CPU 友好。
4. **yt-dlp/yt-dlp**（Unlicense，218k star）— 音视频下载，纯 Python，媒体类首选。
5. **unclecode/crawl4ai**（Apache-2.0，89k star）— LLM 友好型抓取，依赖 Playwright，体量大，作为「AI 抓取」独立后端评估。
6. **gocolly/colly**（Apache-2.0，25.6k star）— Go 爬虫框架，可验证非 Python 后端的协议语言无关性。
7. **projectdiscovery/katana**（MIT，18k star）— Go 链接发现爬虫，作为链接发现专项后端评估。
8. **dgtlmoon/changedetection.io**（Apache-2.0，36.6k star）— 网页变更监控，作为监控场景候选。
9. **DIYgod/RSSHub**（AGPL-3.0，47.8k star）— 仅作内容源补充，非核心抓取。
10. **browserless/browserless**（14k star）— 浏览器池参考，非纯抓取内核。

不适合作为首批的：firecrawl/firecrawl（AGPL-3.0 + 商业依赖重，热度高但主要作为 API 协议参照）、scrapyd（我们已有自己的 worker 隔离方案）、crawlab（管理平台而非抓取内核）、MediaCrawler 类需登录态/平台合规风险高的项目。

## 每个项目的接入流程（严格串行）

1. 读知识库工艺：zAI_Build 落地、LingoFuse 服务化范式、Q 盘 Demo 生产工艺、ModelScope 提交工艺（仅当有第三方模型权重）。
2. U 盘（`<zai-root>\`）建 venv + 真实站点冒烟，必须实际抓到数据。
3. 有模型权重时走 ModelScope 流程；纯代码爬虫跳过。
4. LingoFuse 服务（`ipc:<app>`）+ 语言无关 JSON envelope + spool 文件零拷贝接口。
5. Pascal 客户端库放 `E 盘 <项目>-LF\clients\pascal\`。
6. Q/S 盘 Demo：CLI + LCL GUI（`.lfm`+`.pas` 成对，正文 ≥12pt），编号顺延，实跑 `DEMO_OK` 并截图。
7. 全部 Demo 跑通后才提交 GitHub/Gitee 与网站项目页/更新日志。