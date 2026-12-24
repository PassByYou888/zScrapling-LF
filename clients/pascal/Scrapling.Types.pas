unit Scrapling.Types;
{ ============================================================================
  Scrapling.Types - value types shared by every unit of the zScrapling-LF Pascal
  interface (App "Scrapling", endpoint ipc:scrapling, protocol v1, Scrapling backend).

  Nothing here knows about LingoFuse, JSON or a GUI, so the unit compiles
  unchanged under Delphi and FPC/Lazarus.
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings;

const
  SCRAPLING_DEFAULT_ENDPOINT   = 'ipc:scrapling';
  SCRAPLING_SERVICE_APP_NAME   = 'Scrapling';
  SCRAPLING_PROTOCOL_VERSION   = 1;
  SCRAPLING_SERVICE_VERSION    = '0.1.0';

  SCRAPLING_API_INFO     = 'scrapling.info';
  SCRAPLING_API_HEALTH   = 'scrapling.health';
  SCRAPLING_API_PING     = 'scrapling.ping';
  SCRAPLING_API_FETCH    = 'scrapling.fetch';
  SCRAPLING_API_EXTRACT  = 'scrapling.extract';
  SCRAPLING_API_LINKS    = 'scrapling.links';
  SCRAPLING_API_BYE      = 'scrapling.bye';
  SCRAPLING_API_SHUTDOWN = 'scrapling.shutdown';

  SCRAPLING_TIMEOUT_FAST_MS    = 15000;
  SCRAPLING_TIMEOUT_INFO_MS    = 15000;
  SCRAPLING_TIMEOUT_FETCH_MS   = 90000;
  SCRAPLING_TIMEOUT_EXTRACT_MS = 180000;
  SCRAPLING_TIMEOUT_STARTUP_MS = 60000;

  SCRAPLING_EXIT_NOT_READY = 3;

type
  TSCRAPLINGBlobRef = record
    Present: Boolean;
    Path: TPascalString;
    Name: TPascalString;
    Mime: TPascalString;
    Sha256: TPascalString;
    Size: Int64;
    function Summary: TPascalString;
  end;

  TSCRAPLINGServiceInfo = record
    Ok: Boolean;
    Service: TPascalString;
    Version: TPascalString;
    App: TPascalString;
    Endpoint: TPascalString;
    Backend: TPascalString;
    BackendVersion: TPascalString;
    Python: TPascalString;
    SpoolDir: TPascalString;
    MaxParallel: Integer;
    Clients: Integer;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TSCRAPLINGHealth = record
    Ok: Boolean;
    Status: TPascalString;
    BackendReady: Boolean;
    ActiveJobs: Integer;
    JobsTotal: Integer;
    JobsOk: Integer;
    JobsFailed: Integer;
    UptimeS: Double;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TSCRAPLINGBoolResult = record
    Ok: Boolean;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
  end;

  TSCRAPLINGFetchResult = record
    Ok: Boolean;
    Url: TPascalString;
    Status: Integer;
    Title: TPascalString;
    Html: TPascalString;
    HtmlBytes: Integer;
    LinksCount: Integer;
    ContentType: TPascalString;
    Blob: TSCRAPLINGBlobRef;
    CloseReason: TPascalString;
    ElapsedMs: Double;
    WallMs: Double;
    JobId: TPascalString;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TSCRAPLINGExtractResult = record
    Ok: Boolean;
    ItemsJson: TPascalString;   { JSON array text; empty when save_blob=true }
    ItemsCount: Integer;
    PagesCrawled: Integer;
    Blob: TSCRAPLINGBlobRef;
    CloseReason: TPascalString;
    ElapsedMs: Double;
    WallMs: Double;
    JobId: TPascalString;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

  TSCRAPLINGLinksResult = record
    Ok: Boolean;
    LinksJson: TPascalString;   { JSON array text; empty when save_blob=true }
    LinksCount: Integer;
    PagesCrawled: Integer;
    Blob: TSCRAPLINGBlobRef;
    CloseReason: TPascalString;
    ElapsedMs: Double;
    WallMs: Double;
    JobId: TPascalString;
    ErrorCode: TPascalString;
    ErrorMessage: TPascalString;
    RawJSON: TPascalString;
    function Summary: TPascalString;
  end;

implementation

function TSCRAPLINGBlobRef.Summary: TPascalString;
begin
  if not Present then
    Exit('(no blob)');
  Result := 'blob ' + Name + '  ' + IntToStr(Size) + ' bytes  sha256=' + Copy(Sha256.Text, 1, 12) + '...';
end;

function TSCRAPLINGServiceInfo.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'INFO FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'zScrapling-LF ' + Version + '  app=' + App + '  backend=' + Backend + ' ' + BackendVersion +
    '  endpoint=' + Endpoint + '  max_parallel=' + IntToStr(MaxParallel);
end;

function TSCRAPLINGHealth.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'HEALTH FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'status=' + Status + ' backend_ready=' + BoolToStr(BackendReady, True) +
    ' active=' + IntToStr(ActiveJobs) + ' jobs=' + IntToStr(JobsTotal) +
    ' ok=' + IntToStr(JobsOk) + ' failed=' + IntToStr(JobsFailed) +
    ' uptime=' + FormatFloat('0.0', UptimeS) + 's';
end;

function TSCRAPLINGFetchResult.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'FETCH FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  if Blob.Present then
    Result := 'HTTP ' + IntToStr(Status) + ' "' + Title + '"  ' + Blob.Summary +
      '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)'
  else
    Result := 'HTTP ' + IntToStr(Status) + ' "' + Title + '"  html=' + IntToStr(HtmlBytes) +
      ' bytes  links=' + IntToStr(LinksCount) +
      '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)';
end;

function TSCRAPLINGExtractResult.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'EXTRACT FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'items=' + IntToStr(ItemsCount) + '  pages=' + IntToStr(PagesCrawled) +
    '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)';
  if Blob.Present then
    Result := Result + '  ' + Blob.Summary;
end;

function TSCRAPLINGLinksResult.Summary: TPascalString;
begin
  if not Ok then
    begin
      Result := 'LINKS FAILED: ' + ErrorCode + ': ' + ErrorMessage;
      Exit;
    end;
  Result := 'links=' + IntToStr(LinksCount) + '  pages=' + IntToStr(PagesCrawled) +
    '  (' + FormatFloat('0.00', WallMs / 1000.0) + 's wall)';
  if Blob.Present then
    Result := Result + '  ' + Blob.Summary;
end;

end.