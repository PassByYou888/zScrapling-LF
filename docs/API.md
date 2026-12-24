# zScrapling-LF Service API

LingoFuse App: `Scrapling`；endpoint: `ipc:scrapling`；协议版本: v1。

## 传输与信封

每次调用通过 LingoFuse string-bytes 句柄传输 UTF-8 JSON 文本。

请求：

```json
{"v":1, "seq":7, "data": {"url":"https://quotes.toscrape.com/", "save_blob":true}}
```

成功响应：

```json
{"ok":true, "v":1, "api":"scrapling.extract", "data":{...},
 "meta":{"elapsed_ms":8123.4, "uid":"...", "ts":1766..., "api":"scrapling.extract"}}
```

失败响应：

```json
{"ok":false, "v":1, "api":"scrapling.extract",
 "error":{"code":"INVALID_RULE", "message":"...", "detail":"..."},
 "meta":{...}}
```

错误码：`BAD_REQUEST`、`INVALID_URL`、`INVALID_RULE`、`BACKEND_UNAVAILABLE`、`JOB_TIMEOUT`、`JOB_FAILED`、`TOO_MANY_URLS`、`HTTP_ERROR`、`BUSY`、`INTERNAL`。

## API 列表

### scrapling.info

返回 `{name, version, app, endpoint, backend, backend_version, max_parallel}`。`name` 为 `zScrapling-LF`，`app` 为 `Scrapling`，`backend` 为 `scrapling`。

### scrapling.health

返回 `{status, backend_ready, active, jobs, ok, failed, uptime_s}`。`status` 为 `ready` 时服务可接单。

### scrapling.ping

返回 `{pong:true, ts}`。

### scrapling.fetch

请求字段：

- `url`（必填，字符串，仅 http/https）
- `save_blob`（可选，bool，默认 false）
- `timeout_s`（可选，数值）

返回字段（内联）：`url`、`status`、`final_url`、`content_type`、`html_len`、`html`（截断后的预览）、`duration_ms`。

`save_blob=true` 时返回 `blob:{path,name,size,sha256,mime}`，不内联大文本。

### scrapling.extract

请求字段：

- `url` 或 `urls`（二选一；`urls` 为字符串数组，过多返回 `TOO_MANY_URLS`）
- `rules`：数组，每项 `{name, selector, attr?, all?, regex?, join?}`
  - `selector`：CSS 或 XPath（含 `/` 或 `(` 时按 XPath 处理）
  - `attr`：取属性名（如 `href`、`src`）；省略取文本
  - `all`：bool，是否返回数组
  - `regex`、`join`：可选后处理
- `follow`：`{enabled, selector?, pattern?, max_pages?, same_domain?}`；`selector` 为下一页链接选择器（示例 `li.next a::attr(href)`），调度时按 `max_pages` 封顶
- `save_blob`（可选，bool）
- `timeout_s`（可选，数值）

返回字段：`items`（或 `items_blob` + `items_count`）、`items_count`、`pages_crawled`、`duration_ms`。每个 item 含抓取元字段 `_url`、`_status`、`_depth` 及规则字段。

### scrapling.links

请求字段：`url`、`follow:{enabled, selector?, pattern?, max_pages?, same_domain?}`、`timeout_s?`。

返回字段：`url`、`links`（去重数组）、`links_count`、`pages_crawled`、`duration_ms`。

### scrapling.bye / scrapling.shutdown

`scrapling.bye` 为客户端告别；`scrapling.shutdown` 请求服务正常退出。

## 零拷贝 Blob 约定

当 `save_blob=true` 且结果较大时，服务端把完整 payload 写入 `<repo>/spool/blob_<hash>.html` 或 `items_<hash>.json`，返回：

```json
{"blob":{"path":"<repo>/spool/blob_e2b927bab6d7.html",
         "name":"blob_e2b927bab6d7.html","size":11064,
         "sha256":"...","mime":"text/html"}}
```

客户端拿到 `path` 后直接 `CreateFileW` + `CreateFileMappingW` + `MapViewOfFile`，不把文件内容再拷一次；`Scrapling.Blob.pas` 的 `TScraplingBlobView` 已封装（见 `docs/PASCAL_CLIENT.md`）。spool 目录由服务按 24 小时清理。

## 语言无关性

协议只有「UTF-8 JSON + 字符串句柄 + 本地文件路径」三类约定：

- 其他语言客户端只需能调用 LingoFuse（或以本地 socket/命名管道桥接），发送同一信封即可。
- 大结果统一走 blob 文件路径，各语言用各自的内存映射 API 读取。
- 服务端不感知客户端语言；新增语言不改动 `scrapling_lf_service.py` 与 `src/scraplinglf/`。