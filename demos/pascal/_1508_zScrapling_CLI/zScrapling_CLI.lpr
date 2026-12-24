program zScrapling_CLI;
{ ============================================================================
  _1508_zScrapling_CLI - console demo for the zScrapling-LF service (App "Scrapling").

  URL in, structured result out, through the Pascal client, LingoFuse IPC and
  the Scrapy backend running in the zScrapling-LF service.

  Usage:
    _1508_zScrapling_CLI.exe                              (default: fetch quotes.toscrape.com)
    _1508_zScrapling_CLI.exe --mode=extract --max-pages=2
    _1508_zScrapling_CLI.exe --mode=links  --max-pages=1
    _1508_zScrapling_CLI.exe --mode=blob                  (zero-copy mmap proof)
    options: --url=<url> --endpoint=ipc:scrapling --json=<out.json> --log=<run.log>
             --base=<repo root> --no-start --auto

  Exit codes: 0 success, 1 scrapling failure, 2 bad arguments, 3 service not ready.
  ============================================================================ }
{$mode delphi}{$H+}

uses
  SysUtils, Classes, Windows,
  Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Json, Z.UnicodeMixedLib,
  Scrapling.Types, Scrapling.Json, Scrapling.Protocol, Scrapling.Client, Scrapling.Blob,
  Scrapling.Service.Manager, Scrapling.Facade;

const
  DEFAULT_URL = 'https://quotes.toscrape.com/';
  RULES_QUOTES =
    '[{"name":"quote","selector":"div.quote span.text::text","all":true},' +
    '{"name":"author","selector":"div.quote small.author::text","all":true},' +
    '{"name":"top_tag","selector":"div.quote a.tag::text"}]';

var
  GUrl, GMode, GEndpoint, GJsonOut, GLogPath, GBaseDir: string;
  GMaxPages: Integer;
  GNoStart: Boolean;
  GLog: TStringList;

procedure LogLine(const S: string);
begin
  if GLog <> nil then
    GLog.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + S);
  WriteLn(S);
end;

function HasFlag(const Name: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), '--' + Name) then
      Exit(True);
end;

procedure SaveText(const Path, Content: string);
var
  fs: TFileStream;
  b: TBytes;
begin
  if Path = '' then
    Exit;
  fs := TFileStream.Create(Path, fmCreate);
  try
    b := TEncoding.UTF8.GetBytes(Content);
    if Length(b) > 0 then
      fs.WriteBuffer(b[0], Length(b));
  finally
    fs.Free;
  end;
end;

function BuildResultJson(const Mode: string; Ok: Boolean; Summary, Payload: string): string;
begin
  Result := '{"ok":' + BoolToStr(Ok, True) + ',"mode":"' + Mode + '","summary":' + '"' +
    StringReplace(Summary, '"', '\"', [rfReplaceAll]) + '","ts":"' +
    FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '","payload":' + Payload + '}';
end;

function DoFetch(F: TScraplingFacade): Boolean;
var
  R: TSCRAPLINGFetchResult;
  payload: string;
begin
  R := F.Fetch(GUrl, False);
  if not R.Ok then
    begin
      LogLine('FETCH FAILED: ' + R.ErrorCode + ': ' + R.ErrorMessage);
      Exit(False);
    end;
  LogLine(R.Summary);
  LogLine('title=' + R.Title.Text + ' content_type=' + R.ContentType.Text);
  payload := Copy(R.RawJSON.Text, 1, MaxInt);
  SaveText(GJsonOut, BuildResultJson('fetch', True, R.Summary.Text, payload));
  Result := True;
end;

function DoBlob(F: TScraplingFacade): Boolean;
var
  R: TSCRAPLINGFetchResult;
  V: TScraplingBlobView;
  ok: Boolean;
  head: string;
  payload: string;
begin
  R := F.Fetch(GUrl, True);
  if not R.Ok then
    begin
      LogLine('BLOB FETCH FAILED: ' + R.ErrorCode + ': ' + R.ErrorMessage);
      Exit(False);
    end;
  LogLine(R.Summary);
  V := TScraplingBlobView.Create;
  try
    ok := V.OpenRef(R.Blob);
    if not ok then
      begin
        LogLine('zero-copy map FAILED for ' + R.Blob.Path.Text);
        Exit(False);
      end;
    LogLine(Format('zero-copy map OK: mapped=%s size=%d ptr=0x%p path=%s',
      [BoolToStr(V.IsMapped, True), V.Size, Pointer(V.Data), V.Path]));
    if (V.Data <> nil) and (V.Size > 0) then
      begin
        head := string(AnsiString(Copy(PAnsiChar(V.Data), 1, 60)));
        LogLine('first 60 bytes (read directly from mapping, no copy): ' + StringReplace(head, #10, ' ', [rfReplaceAll]));
      end;
    payload := '{"blob_size":' + IntToStr(V.Size) + ',"mapped":' + BoolToStr(V.IsMapped, True) +
      ',"blob_path":"' + StringReplace(V.Path, '\', '\\', [rfReplaceAll]) + '"}';
    SaveText(GJsonOut, BuildResultJson('blob', True, R.Summary.Text, payload));
    Result := True;
  finally
    V.Free;
  end;
end;

function DoExtract(F: TScraplingFacade): Boolean;
var
  params: string;
  R: TSCRAPLINGExtractResult;
  payload: string;
begin
  params := '{"url":"' + GUrl + '","max_pages":' + IntToStr(GMaxPages) +
    ',"follow":{"enabled":' + BoolToStr(GMaxPages > 1, True) +
    ',"max_pages":' + IntToStr(GMaxPages) +
    ',"selector":"li.next a::attr(href)","same_domain":true},"rules":' + RULES_QUOTES + '}';
  R := F.Extract(TPascalString(params));
  if not R.Ok then
    begin
      LogLine('EXTRACT FAILED: ' + R.ErrorCode + ': ' + R.ErrorMessage);
      Exit(False);
    end;
  LogLine(R.Summary);
  LogLine('items_json (first 300 chars): ' + Copy(R.ItemsJson.Text, 1, 300));
  payload := R.ItemsJson.Text;
  if payload = '' then
    payload := 'null';
  SaveText(GJsonOut, BuildResultJson('extract', True, R.Summary.Text, payload));
  Result := True;
end;

function DoLinks(F: TScraplingFacade): Boolean;
var
  R: TSCRAPLINGLinksResult;
  payload: string;
begin
  R := F.LinksUrl(GUrl, 'tag/', GMaxPages);
  if not R.Ok then
    begin
      LogLine('LINKS FAILED: ' + R.ErrorCode + ': ' + R.ErrorMessage);
      Exit(False);
    end;
  LogLine(R.Summary);
  LogLine('links_json (first 300 chars): ' + Copy(R.LinksJson.Text, 1, 300));
  payload := R.LinksJson.Text;
  if payload = '' then
    payload := 'null';
  SaveText(GJsonOut, BuildResultJson('links', True, R.Summary.Text, payload));
  Result := True;
end;

var
  F: TScraplingFacade;
  info: TSCRAPLINGServiceInfo;
  health: TSCRAPLINGHealth;
  ok: Boolean;
  i: Integer;
  exitCode: Integer;
begin
  GUrl := DEFAULT_URL;
  GMode := 'fetch';
  GEndpoint := SCRAPLING_DEFAULT_ENDPOINT;
  GMaxPages := 1;
  GJsonOut := '';
  GLogPath := '';
  GBaseDir := '';
  GNoStart := False;
  exitCode := 1;
  for i := 1 to ParamCount do
    begin
      if Copy(ParamStr(i), 1, 6) = '--url=' then GUrl := Copy(ParamStr(i), 7, MaxInt)
      else if Copy(ParamStr(i), 1, 7) = '--mode=' then GMode := LowerCase(Copy(ParamStr(i), 8, MaxInt))
      else if Copy(ParamStr(i), 1, 11) = '--endpoint=' then GEndpoint := Copy(ParamStr(i), 12, MaxInt)
      else if Copy(ParamStr(i), 1, 7) = '--json=' then GJsonOut := Copy(ParamStr(i), 8, MaxInt)
      else if Copy(ParamStr(i), 1, 6) = '--log=' then GLogPath := Copy(ParamStr(i), 7, MaxInt)
      else if Copy(ParamStr(i), 1, 7) = '--base=' then GBaseDir := Copy(ParamStr(i), 8, MaxInt)
      else if Copy(ParamStr(i), 1, 12) = '--max-pages=' then GMaxPages := StrToIntDef(Copy(ParamStr(i), 13, MaxInt), 1)
      else if SameText(ParamStr(i), '--no-start') then GNoStart := True;
    end;
  if (GMode <> 'fetch') and (GMode <> 'extract') and (GMode <> 'links') and (GMode <> 'blob') then
    begin
      WriteLn('bad --mode: ', GMode);
      ExitCode := 2;
      Exit;
    end;
  if GMaxPages < 1 then GMaxPages := 1;
  if GMaxPages > 50 then GMaxPages := 50;

  GLog := TStringList.Create;
  try
    LogLine('zScrapling-LF Pascal demo  mode=' + GMode + ' url=' + GUrl);
    if GBaseDir = '' then
      GBaseDir := ExtractFileDir(ExtractFileDir(ParamStr(0)));
    F := TScraplingFacade.Create(GBaseDir, GEndpoint, not GNoStart);
    try
      if not F.EnsureService then
        begin
          LogLine('SERVICE NOT READY: ' + F.LastMessage.Text);
          exitCode := 3;
        end
      else
        begin
          info := F.Info;
          LogLine('service: ' + info.Summary);
          health := F.Health;
          LogLine('health: ' + health.Summary);
          if GMode = 'extract' then
            ok := DoExtract(F)
          else if GMode = 'links' then
            ok := DoLinks(F)
          else if GMode = 'blob' then
            ok := DoBlob(F)
          else
            ok := DoFetch(F);
          if ok then
            begin
              LogLine('DEMO_OK');
              exitCode := 0;
            end
          else
            begin
              LogLine('DEMO_FAILED');
              exitCode := 1;
            end;
          if GLogPath <> '' then
            SaveText(GLogPath, GLog.Text);
        end;
    finally
      F.Free;
    end;
  finally
    if (GLogPath <> '') and (GLog <> nil) and (GLog.Count > 0) and (not FileExists(GLogPath)) then
      SaveText(GLogPath, GLog.Text);
    GLog.Free;
  end;
  ExitCode := exitCode;
end.