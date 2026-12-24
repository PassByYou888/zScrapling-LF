unit Scrapling.Facade;
{ ============================================================================
  Scrapling.Facade - the smallest entry point for Pascal callers of zScrapling-LF.

      F := TScraplingFacade.Create(ExeDir, SCRAPLING_DEFAULT_ENDPOINT, True);
      try
        if not F.EnsureService then Halt(1);
        R := F.Fetch('https://quotes.toscrape.com/');
        if R.Ok then WriteLn(R.Title, ' ', R.HtmlBytes);
      finally
        F.Free;
      end;

  EnsureService probes the endpoint, attaches to a running service or starts
  scrapling_lf_service.py from the repository root (config/service.json).
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings,
  Scrapling.Types, Scrapling.Json, Scrapling.Protocol, Scrapling.Client, Scrapling.Service.Manager;

type
  TScraplingFacade = class(TCore_Object)
  private
    FBaseDir: string;
    FEndpoint: string;
    FAutoStart: Boolean;
    FClient: TScraplingClient;
    FManager: TSCRAPLINGServiceManager;
    FLastMessage: TPascalString;
    FServiceEnsured: Boolean;
    function GetLastMessage: TPascalString;
  public
    constructor Create(const BaseDir: string = ''; const Endpoint: string = SCRAPLING_DEFAULT_ENDPOINT;
      AutoStart: Boolean = True);
    destructor Destroy; override;

    function EnsureService: Boolean;
    function ServiceAlive: Boolean;
    function Info: TSCRAPLINGServiceInfo;
    function Health: TSCRAPLINGHealth;
    function Fetch(const Url: string; SaveBlob: Boolean = False): TSCRAPLINGFetchResult;
    function Extract(const ParamsJson: TPascalString): TSCRAPLINGExtractResult;
    function ExtractUrl(const Url: string; const RulesJson: TPascalString;
      MaxPages: Integer = 1; SaveBlob: Boolean = False): TSCRAPLINGExtractResult;
    function Links(const ParamsJson: TPascalString): TSCRAPLINGLinksResult;
    function LinksUrl(const Url: string; Pattern: string = ''; MaxPages: Integer = 1): TSCRAPLINGLinksResult;
    function StopService: Boolean;

    property Endpoint: string read FEndpoint;
    property Client: TScraplingClient read FClient;
    property Manager: TSCRAPLINGServiceManager read FManager;
    property LastMessage: TPascalString read GetLastMessage;
  end;

implementation

constructor TScraplingFacade.Create(const BaseDir, Endpoint: string; AutoStart: Boolean);
begin
  inherited Create;
  if BaseDir <> '' then
    FBaseDir := BaseDir
  else
    FBaseDir := SCRAPLINGExeDir;
  FEndpoint := Endpoint;
  FAutoStart := AutoStart;
  FLastMessage := '';
  FServiceEnsured := False;
  FClient := TScraplingClient.Create(FEndpoint, SCRAPLING_SERVICE_APP_NAME);
  FManager := nil;
end;

destructor TScraplingFacade.Destroy;
begin
  if FClient <> nil then
    DisposeObject(FClient);
  if FManager <> nil then
    DisposeObject(FManager);
  inherited Destroy;
end;

function TScraplingFacade.GetLastMessage: TPascalString;
begin
  if FLastMessage <> '' then
    Result := FLastMessage
  else if FClient <> nil then
    Result := FClient.LastError
  else
    Result := '';
end;

function TScraplingFacade.ServiceAlive: Boolean;
begin
  Result := (FClient <> nil) and FClient.ServicePresent(8000);
end;

function TScraplingFacade.EnsureService: Boolean;
var
  cfg: TSCRAPLINGServiceConfig;
  msg: TPascalString;
begin
  if FServiceEnsured then
    Exit(True);
  if ServiceAlive then
    begin
      FServiceEnsured := True;
      FLastMessage := 'zScrapling-LF service already running at ' + FEndpoint;
      Exit(True);
    end;
  if not FAutoStart then
    begin
      FLastMessage := 'zScrapling-LF service is not answering at ' + FEndpoint + ' (auto-start disabled)';
      Exit(False);
    end;
  cfg := SCRAPLINGDefaultServiceConfig(FBaseDir, FEndpoint, '');
  FManager := TSCRAPLINGServiceManager.Create(cfg);
  if not FManager.EnsureRunning(msg) then
    begin
      FLastMessage := msg;
      Exit(False);
    end;
  FLastMessage := msg;
  FServiceEnsured := True;
  Result := True;
end;

function TScraplingFacade.Info: TSCRAPLINGServiceInfo;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Info(SCRAPLING_TIMEOUT_INFO_MS);
end;

function TScraplingFacade.Health: TSCRAPLINGHealth;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Health(SCRAPLING_TIMEOUT_INFO_MS);
end;

function TScraplingFacade.Fetch(const Url: string; SaveBlob: Boolean): TSCRAPLINGFetchResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Fetch(Url, SaveBlob, SCRAPLING_TIMEOUT_FETCH_MS);
end;

function TScraplingFacade.Extract(const ParamsJson: TPascalString): TSCRAPLINGExtractResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Extract(ParamsJson, SCRAPLING_TIMEOUT_EXTRACT_MS);
end;

function TScraplingFacade.ExtractUrl(const Url: string; const RulesJson: TPascalString;
  MaxPages: Integer; SaveBlob: Boolean): TSCRAPLINGExtractResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.ExtractUrl(Url, RulesJson, MaxPages, SaveBlob, SCRAPLING_TIMEOUT_EXTRACT_MS);
end;

function TScraplingFacade.Links(const ParamsJson: TPascalString): TSCRAPLINGLinksResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.Links(ParamsJson, SCRAPLING_TIMEOUT_EXTRACT_MS);
end;

function TScraplingFacade.LinksUrl(const Url: string; Pattern: string; MaxPages: Integer): TSCRAPLINGLinksResult;
begin
  if not EnsureService then
    begin
      FillChar(Result, SizeOf(Result), 0);
      Result.Ok := False;
      Result.ErrorCode := 'SERVICE_NOT_READY';
      Result.ErrorMessage := FLastMessage;
      Exit;
    end;
  Result := FClient.LinksUrl(Url, Pattern, MaxPages, SCRAPLING_TIMEOUT_EXTRACT_MS);
end;

function TScraplingFacade.StopService: Boolean;
begin
  Result := False;
  if FManager <> nil then
    Result := FManager.StopService(15000)
  else if FClient <> nil then
    Result := FClient.Shutdown;
end;

end.