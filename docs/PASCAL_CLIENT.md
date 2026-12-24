# zScrapling-LF Pascal 客户端

库源码：`<repo>\clients\pascal\`；正式副本：`E 盘 zScrapling-LF\clients\pascal\`；Demo 内副本：`<demo-dir>\Common\`（由 `clients\pascal\` 复制）。

## 单元

- `Scrapling.Types.pas` — 常量、记录：`TSCRAPLINGServiceInfo`、`TSCRAPLINGHealth`、`TSCRAPLINGBlobRef`、`TSCRAPLINGFetchResult`、`TSCRAPLINGExtractResult`、`TSCRAPLINGLinksResult`。
- `Scrapling.Json.pas` — `TZ_JsonObject` 辅助与 `SCRAPLINGJsonArrayText`。
- `Scrapling.Protocol.pas` — 请求包装与响应解析。
- `Scrapling.Client.pas` — `TScraplingClient`：`Connect`、`Sync`、`Disconnect`、`ServicePresent`、`WaitForApi`、`Ping`、`CallRaw`、`CallRawText`、`CallRawParams`、`Info`、`Health`、`Fetch`、`Extract`、`ExtractUrl`、`Links`、`LinksUrl`、`Bye`、`Shutdown`。
- `Scrapling.Blob.pas` — `TScraplingBlobView`：Windows `CreateFileW` + `GetFileSize` + `CreateFileMappingW` + `MapViewOfFile` 零拷贝映射；非 Windows 退化为读入内存。`OpenRef(BlobRef)` 打开映射。
- `Scrapling.Service.Manager.pas` — `TScraplingServiceManager`：查找 `scrapling_lf_service.py` 与解释器、`TShellRunner` 启动服务、`EnsureRunning`。
- `Scrapling.Facade.pas` — `TScraplingFacade`：`EnsureService`、`Info`、`Health`、`Fetch`、`Extract`、`ExtractUrl`、`Links`、`LinksUrl`、`StopService`。
- `lf\lingofuse_import.pas`、`lf\lingofuse_helper.pas` — LingoFuse Pascal 绑定（MIT，未修改）。

## 最小用法

```pascal
uses Scrapling.Facade, Scrapling.Types, Scrapling.Blob;

var F: TScraplingFacade; E: TSCRAPLINGExtractResult; B: TScraplingBlobView;
begin
  F := TScraplingFacade.Create;
  try
    F.EnsureService;                     // 找到并拉起本地服务
    E := F.ExtractUrl('https://quotes.toscrape.com/', [], True); // 示例：规则为空时返回基本信息
    // 正式提取请构造 TSCRAPLINGRule 数组并调用 ExtractUrl(url, rules, saveBlob)
  finally
    F.Free;
  end;
end;
```

说明：`TScraplingFacade.ExtractUrl` 的规则数组类型与字段以 `Scrapling.Types.pas` 为准（`name/selector/attr/all/regex/join`）。

## 零拷贝读取 Blob

```pascal
var View: TScraplingBlobView;
begin
  if View.OpenRef(E.ItemsBlob) then
  try
    // View.Data / View.Size 指向映射内存，只读使用
  finally
    View.Close;
  end;
end;
```

Demo 1508 的 `blob` 模式实跑日志：`zero-copy map OK: mapped=True size=11064 ptr=0x00000000056D0000 path=<repo>/spool/blob_e2b927bab6d7.html`。

## 编译

```powershell
fpc -Mobjfpc -Sh -Fu<zcore> -Fu <repo>\clients\pascal -Fu <repo>\clients\pascal\lf `
  -FU <repo>\Temp\dcu\client Scrapling.Facade.pas
```

`<zcore>` 为从本机核心库复制的 Z 核心单元目录（编译期本地暂存，不随仓库分发）。

## 已知小问题

- `TScraplingClient.Extract/Fetch` 返回的 `WallMs` 在日志中显示 `0.00s wall`（实际请求耗时正常，服务端 `meta.elapsed_ms` 正确）；后续版本修正。