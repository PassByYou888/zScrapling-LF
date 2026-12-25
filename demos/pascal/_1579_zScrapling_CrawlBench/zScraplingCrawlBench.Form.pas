unit zScraplingCrawlBench.Form;
{ 多页抓取基准 - zScrapling-LF 实际应用 Demo 1579：对比单页 fetch 与 1..3 页 extract 的耗时并导出 CSV }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, Graphics, Dialogs,
  Z.Core, Z.PascalStrings, Z.UPascalStrings,
  Scrapling.Types, Scrapling.Facade, ScraplingBackfill.Work, ScraplingDemo.Kit;

type
  TfrmzScraplingCrawlBench = class(TForm)
    pnlHeader: TPanel;
    lblTitle: TLabel;
    lblSub: TLabel;
    pnlBody: TPanel;
    lblInput1: TLabel;
    edtInput1: TEdit;
    lblInput2: TLabel;
    edtInput2: TEdit;
    btnRun: TButton;
    lblHint: TLabel;
    lblStatus: TLabel;
    memLog: TMemo;
    tmrAuto: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnRunClick(Sender: TObject);
    procedure tmrAutoTimer(Sender: TObject);
  private
    FFacade: TScraplingFacade;
    FAuto, FRunning, FLastOk: Boolean;
    FBase, FJsonPath, FLogPath, FShotPath: string;
    FLog: TStringList;
    FLastSummary: string;
    procedure AppendLog(const S: string);
    procedure SetStatus(const S: string);
    function RunWork: Boolean;
    procedure SaveEvidence;
  end;

var
  frmzScraplingCrawlBench: TfrmzScraplingCrawlBench;

implementation

{$R *.lfm}

procedure TfrmzScraplingCrawlBench.AppendLog(const S: string);
begin
  if memLog <> nil then memLog.Lines.Add(S);
  if FLog <> nil then
    begin
      FLog.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + S);
      if FLogPath <> '' then try FLog.SaveToFile(FLogPath); except end;
    end;
end;

procedure TfrmzScraplingCrawlBench.SetStatus(const S: string);
begin
  if lblStatus <> nil then lblStatus.Caption := S;
  Application.ProcessMessages;
end;

procedure TfrmzScraplingCrawlBench.FormCreate(Sender: TObject);
begin
  FAuto := HasCmd('auto'); FRunning := False; FLastOk := False; FLastSummary := '';
  FBase := CmdValue('base', '');
  FJsonPath := CmdValue('json', CapSideFile('result.json'));
  FLogPath := CmdValue('log', CapSideFile('run.log'));
  FShotPath := CmdValue('shot', CapSideFile('screen.png'));
  FLog := TStringList.Create;
  edtInput1.Text := CmdValue('url', 'https://quotes.toscrape.com/');
  edtInput2.Text := CmdValue('extra', '3');
  if FBase = '' then FBase := ExtractFileDir(ExtractFileDir(ParamStr(0)));
  FFacade := TScraplingFacade.Create(FBase, SCRAPLING_DEFAULT_ENDPOINT, True);
  AppendLog('多页抓取基准 已启动；端点 ipc:scrapling；基目录 ' + FBase);
  AppendLog('点击路径：输入参数 → 点击“运行抓取基准” → 查看日志与导出文件');
  if FAuto then begin tmrAuto.Enabled := True; SetStatus('自动模式：准备执行…'); end
  else SetStatus('就绪：填写参数后点击“运行抓取基准”');
end;

procedure TfrmzScraplingCrawlBench.FormDestroy(Sender: TObject);
begin
  if FFacade <> nil then FFacade.Free;
  if FLog <> nil then FLog.Free;
end;

procedure TfrmzScraplingCrawlBench.tmrAutoTimer(Sender: TObject);
begin
  tmrAuto.Enabled := False;
  RunWork;
  Application.ProcessMessages; Sleep(500); Application.ProcessMessages;
  SaveEvidence;
  Close;
end;

procedure TfrmzScraplingCrawlBench.btnRunClick(Sender: TObject);
begin
  if not FRunning then RunWork;
end;

function TfrmzScraplingCrawlBench.RunWork: Boolean;
var
  info: TSCRAPLINGServiceInfo;
  wl: TStringList;
  i: Integer;
  ok: Boolean;
begin
  Result := False;
  if FRunning then Exit;
  FRunning := True; btnRun.Enabled := False;
  wl := TStringList.Create;
  try
    try
      FLastOk := False; FLastSummary := '';
      AppendLog('--- 多页抓取基准：' + Trim(edtInput1.Text));
      SetStatus('连接 zScrapling-LF 服务…');
      if not FFacade.EnsureService then
        begin
          AppendLog('服务不可用：' + FFacade.LastMessage.Text);
          FLastSummary := '服务不可用'; SetStatus('失败：服务不可用'); Exit;
        end;
      info := FFacade.Info;
      AppendLog('服务：' + info.Summary);
      SetStatus('执行中，请稍候…');
      ok := RunScraplingScenario('speedladder', edtInput1.Text, edtInput2.Text,
        ExtractFilePath(ParamStr(0)), FFacade, wl, FLastSummary);
      for i := 0 to wl.Count - 1 do AppendLog(wl[i]);
      FLastOk := ok;
      if ok then begin SetStatus('完成：' + FLastSummary); AppendLog('DEMO_OK'); end
      else begin SetStatus('失败：' + FLastSummary); AppendLog('DEMO_FAILED'); end;
      Result := ok;
    except
      on e: Exception do
        begin
          AppendLog('异常：' + e.Message);
          FLastSummary := '异常：' + e.Message;
          SetStatus('异常：' + e.Message);
        end;
    end;
  finally
    wl.Free;
    btnRun.Enabled := True; FRunning := False;
  end;
end;

procedure TfrmzScraplingCrawlBench.SaveEvidence;
var detail, json: string;
begin
  try
    if CapCaptureForm(Self, FShotPath, detail) then AppendLog('截图：' + FShotPath + ' [' + detail + ']')
    else AppendLog('截图失败：' + detail);
  except on e: Exception do AppendLog('截图异常：' + e.Message); end;
  json := '{"ok":' + BoolWord(FLastOk) + ',"scenario":' + JsonQuote('speedladder') +
    ',"input1":' + JsonQuote(edtInput1.Text) + ',"input2":' + JsonQuote(edtInput2.Text) +
    ',"summary":' + JsonQuote(FLastSummary) + ',"screenshot":' + JsonQuote(FShotPath) +
    ',"ts":' + JsonQuote(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now)) + '}';
  CapWriteText(FJsonPath, json);
  try FLog.SaveToFile(FLogPath); except end;
end;

end.
