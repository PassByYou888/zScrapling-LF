unit Scrapling.Protocol;
{ ============================================================================
  Scrapling.Protocol - request builders and response parsers for the zScrapling-LF
  v1 JSON envelope (scrapling_lf_service.py, App "Scrapling", protocol v1).

  Envelope (JSON objects, shown here without braces):
      success  ok=true, v=1, api, data, meta
      failure  ok=false, v=1, api, error.code, error.message, meta
  Parsers never raise: a malformed payload fills Ok=False with an error text.
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Json, Z.UnicodeMixedLib, Z.ListEngine,
  Scrapling.Types, Scrapling.Json;

function SCRAPLINGWrapRequest(const Params: TZ_JsonObject; Seq: Integer = 0): TZ_JsonObject;
function SCRAPLINGBuildUrlRequest(const Url: string; SaveBlob: Boolean; Seq: Integer = 0): TZ_JsonObject;
function SCRAPLINGBuildExtractRequest(const ParamsJson: TPascalString; Seq: Integer = 0): TZ_JsonObject;
function SCRAPLINGBuildLinksRequest(const ParamsJson: TPascalString; Seq: Integer = 0): TZ_JsonObject;

function SCRAPLINGEnvelopeOk(root: TZ_JsonObject): Boolean;
procedure SCRAPLINGReadError(root: TZ_JsonObject; out Code, Msg: TPascalString);
procedure SCRAPLINGParseBlob(root: TZ_JsonObject; out Blob: TSCRAPLINGBlobRef);

function SCRAPLINGParseInfo(root: TZ_JsonObject; const Raw: TPascalString): TSCRAPLINGServiceInfo;
function SCRAPLINGParseHealth(root: TZ_JsonObject; const Raw: TPascalString): TSCRAPLINGHealth;
function SCRAPLINGParseFetch(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TSCRAPLINGFetchResult;
function SCRAPLINGParseExtract(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TSCRAPLINGExtractResult;
function SCRAPLINGParseLinks(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TSCRAPLINGLinksResult;

implementation

{ ---------------------------------------------------------------- builders }

function SCRAPLINGWrapRequest(const Params: TZ_JsonObject; Seq: Integer): TZ_JsonObject;
var
  inner: TZ_JsonString;
  dataObj: TZ_JsonObject;
begin
  Result := TZ_JsonObject.Create;
  Result.I['v'] := SCRAPLING_PROTOCOL_VERSION;
  Result.I['seq'] := Seq;
  if Params = nil then
    Exit;
  inner := Params.ToJSONString(False);
  dataObj := Result.O['data'];
  dataObj.ParseText(inner, True);
end;

function SCRAPLINGJsonObjectFromText(const Text: TPascalString): TZ_JsonObject;
begin
  Result := TZ_JsonObject.Create;
  if (Text <> '') and (Trim(Text.Text) <> '') then
    try
      Result.ParseText(Text.Text, True);
    except
    end;
end;

function SCRAPLINGBuildUrlRequest(const Url: string; SaveBlob: Boolean; Seq: Integer): TZ_JsonObject;
var
  params: TZ_JsonObject;
begin
  params := SCRAPLINGNewObject;
  try
    SCRAPLINGSetS(params, 'url', Url);
    if SaveBlob then
      SCRAPLINGSetB(params, 'save_blob', True);
    Result := SCRAPLINGWrapRequest(params, Seq);
  finally
    DisposeObject(params);
  end;
end;

function SCRAPLINGBuildExtractRequest(const ParamsJson: TPascalString; Seq: Integer): TZ_JsonObject;
begin
  Result := SCRAPLINGWrapRequest(SCRAPLINGJsonObjectFromText(ParamsJson), Seq);
end;

function SCRAPLINGBuildLinksRequest(const ParamsJson: TPascalString; Seq: Integer): TZ_JsonObject;
begin
  Result := SCRAPLINGWrapRequest(SCRAPLINGJsonObjectFromText(ParamsJson), Seq);
end;

{ ---------------------------------------------------------------- envelope }

function SCRAPLINGEnvelopeOk(root: TZ_JsonObject): Boolean;
begin
  Result := (root <> nil) and SCRAPLINGGetB(root, 'ok', False);
end;

procedure SCRAPLINGReadError(root: TZ_JsonObject; out Code, Msg: TPascalString);
var
  err: TZ_JsonObject;
begin
  Code := '';
  Msg := '';
  if root = nil then
    Exit;
  err := SCRAPLINGObj(root, 'error');
  if err <> nil then
    begin
      Code := SCRAPLINGGetS(err, 'code');
      Msg := SCRAPLINGGetS(err, 'message');
      if SCRAPLINGGetS(err, 'detail') <> '' then
        Msg := Msg + ' [' + Copy(SCRAPLINGGetS(err, 'detail').Text, 1, 400) + ']';
    end
  else
    Msg := SCRAPLINGGetS(root, 'message');
end;

procedure SCRAPLINGParseBlob(root: TZ_JsonObject; out Blob: TSCRAPLINGBlobRef);
var
  b: TZ_JsonObject;
begin
  Blob.Present := False;
  Blob.Path := '';
  Blob.Name := '';
  Blob.Mime := '';
  Blob.Sha256 := '';
  Blob.Size := 0;
  if root = nil then
    Exit;
  b := SCRAPLINGObj(root, 'blob');
  if b = nil then
    Exit;
  Blob.Path := SCRAPLINGGetS(b, 'path');
  Blob.Name := SCRAPLINGGetS(b, 'name');
  Blob.Mime := SCRAPLINGGetS(b, 'mime');
  Blob.Sha256 := SCRAPLINGGetS(b, 'sha256');
  Blob.Size := SCRAPLINGGetI64(b, 'size', 0);
  Blob.Present := Blob.Path <> '';
end;

{ ---------------------------------------------------------------- parsers }

function SCRAPLINGParseInfo(root: TZ_JsonObject; const Raw: TPascalString): TSCRAPLINGServiceInfo;
var
  data: TZ_JsonObject;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := SCRAPLINGEnvelopeOk(root);
  if not Result.Ok then
    begin
      SCRAPLINGReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := SCRAPLINGObj(root, 'data');
  Result.Service := SCRAPLINGGetS(data, 'service');
  Result.Version := SCRAPLINGGetS(data, 'version');
  Result.App := SCRAPLINGGetS(data, 'app');
  Result.Endpoint := SCRAPLINGGetS(data, 'endpoint');
  Result.Backend := SCRAPLINGGetS(data, 'backend');
  Result.BackendVersion := SCRAPLINGGetS(data, 'backend_version');
  Result.Python := SCRAPLINGGetS(data, 'python');
  Result.SpoolDir := SCRAPLINGGetS(data, 'spool_dir');
  Result.MaxParallel := SCRAPLINGGetI(data, 'max_parallel', 0);
  Result.Clients := SCRAPLINGGetI(data, 'clients', 0);
end;

function SCRAPLINGParseHealth(root: TZ_JsonObject; const Raw: TPascalString): TSCRAPLINGHealth;
var
  data: TZ_JsonObject;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := SCRAPLINGEnvelopeOk(root);
  if not Result.Ok then
    begin
      SCRAPLINGReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := SCRAPLINGObj(root, 'data');
  Result.Status := SCRAPLINGGetS(data, 'status');
  Result.BackendReady := SCRAPLINGGetB(data, 'backend_ready', False);
  Result.ActiveJobs := SCRAPLINGGetI(data, 'active_jobs', 0);
  Result.JobsTotal := SCRAPLINGGetI(data, 'jobs_total', 0);
  Result.JobsOk := SCRAPLINGGetI(data, 'jobs_ok', 0);
  Result.JobsFailed := SCRAPLINGGetI(data, 'jobs_failed', 0);
  Result.UptimeS := SCRAPLINGGetF(data, 'uptime_s', 0);
end;

function SCRAPLINGParseFetch(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TSCRAPLINGFetchResult;
var
  data: TZ_JsonObject;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  Result.WallMs := WallMs;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := SCRAPLINGEnvelopeOk(root);
  if not Result.Ok then
    begin
      SCRAPLINGReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := SCRAPLINGObj(root, 'data');
  Result.Url := SCRAPLINGGetS(data, 'url');
  Result.Status := SCRAPLINGGetI(data, 'status', 0);
  Result.Title := SCRAPLINGGetS(data, 'title');
  Result.Html := SCRAPLINGGetS(data, 'html');
  Result.HtmlBytes := SCRAPLINGGetI(data, 'html_bytes', 0);
  Result.LinksCount := SCRAPLINGGetI(data, 'links_count', 0);
  Result.ContentType := SCRAPLINGGetS(data, 'content_type');
  Result.CloseReason := SCRAPLINGGetS(data, 'close_reason');
  Result.ElapsedMs := SCRAPLINGGetF(data, 'elapsed_ms', 0);
  Result.JobId := SCRAPLINGGetS(data, 'job_id');
  SCRAPLINGParseBlob(data, Result.Blob);
end;

function SCRAPLINGParseExtract(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TSCRAPLINGExtractResult;
var
  data: TZ_JsonObject;
  arr: TZ_JsonArray;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  Result.WallMs := WallMs;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := SCRAPLINGEnvelopeOk(root);
  if not Result.Ok then
    begin
      SCRAPLINGReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := SCRAPLINGObj(root, 'data');
  Result.ItemsCount := SCRAPLINGGetI(data, 'items_count', 0);
  Result.PagesCrawled := SCRAPLINGGetI(data, 'pages_crawled', 0);
  Result.CloseReason := SCRAPLINGGetS(data, 'close_reason');
  Result.ElapsedMs := SCRAPLINGGetF(data, 'elapsed_ms', 0);
  Result.JobId := SCRAPLINGGetS(data, 'job_id');
  SCRAPLINGParseBlob(data, Result.Blob);
  if data <> nil then
    begin
      arr := SCRAPLINGArr(data, 'items');
      if arr <> nil then
        Result.ItemsJson := SCRAPLINGJsonArrayText(arr);
    end;
end;

function SCRAPLINGParseLinks(root: TZ_JsonObject; WallMs: Double; const Raw: TPascalString): TSCRAPLINGLinksResult;
var
  data: TZ_JsonObject;
  arr: TZ_JsonArray;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.RawJSON := Raw;
  Result.WallMs := WallMs;
  if root = nil then
    begin
      Result.ErrorCode := 'NO_RESPONSE';
      Result.ErrorMessage := Raw;
      Exit;
    end;
  Result.Ok := SCRAPLINGEnvelopeOk(root);
  if not Result.Ok then
    begin
      SCRAPLINGReadError(root, Result.ErrorCode, Result.ErrorMessage);
      Exit;
    end;
  data := SCRAPLINGObj(root, 'data');
  Result.LinksCount := SCRAPLINGGetI(data, 'links_count', 0);
  Result.PagesCrawled := SCRAPLINGGetI(data, 'pages_crawled', 0);
  Result.CloseReason := SCRAPLINGGetS(data, 'close_reason');
  Result.ElapsedMs := SCRAPLINGGetF(data, 'elapsed_ms', 0);
  Result.JobId := SCRAPLINGGetS(data, 'job_id');
  SCRAPLINGParseBlob(data, Result.Blob);
  if data <> nil then
    begin
      arr := SCRAPLINGArr(data, 'links');
      if arr <> nil then
        Result.LinksJson := SCRAPLINGJsonArrayText(arr);
    end;
end;

end.