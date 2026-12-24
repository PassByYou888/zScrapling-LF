unit zScraplingStudio.Form;
{ ============================================================================
  zScraplingStudio.Form - LCL GUI demo for the zScrapling-LF service (App "Scrapling").

  Left: URL, mode, page limit and the scrapling log.  The form layout lives in
  zScraplingStudio.Form.lfm (component names below match the .lfm 1:1); this unit
  only wires behaviour.

  --auto mode (for headless/CI evidence):
    zScrapling_Studio.exe --auto --mode=extract --pages=2 --url=... --base=<repo>
                      --json=<result.json> --log=<run.log> --shot=<screen.png>
  ============================================================================ }
{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Controls, Forms, StdCtrls, ExtCtrls, Graphics, Dialogs, Windows,
  Z.Core, Z.PascalStrings, Z.UPascalStrings,
  Scrapling.Types, Scrapling.Json, Scrapling.Facade, Scrapling.Blob, ScraplingDemo.Kit;

type
  TfrmScraplingStudio = class(TForm)
    pnlHeader: TPanel;
    lblTitle: TLabel;
    lblSub: TLabel;
    pnlBody: TPanel;
    lblUrl: TLabel;
    edtUrl: TEdit;
    lblMode: TLabel;
    cboMode: TComboBox;
    lblPages: TLabel;
    edtPages: TEdit;
    lblHint: TLabel;
    btnRun: TButton;
    lblStatus: TLabel;
    memLog: TMemo;
    tmrAuto: TTimer;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnRunClick(Sender: TObject);
    procedure tmrAutoTimer(Sender: TObject);
  private
    FFacade: TScraplingFacade;
    FAuto: Boolean;
    FRunning: Boolean;
    FBase: string;
    FJsonPath, FLogPath, FShotPath: string;
    FLog: TStringList;
    FLastOk: Boolean;
    FLastSummary: string;
    procedure AppendLog(const S: string);
    procedure SetStatus(const S: string);
    function RunScrapling: Boolean;
    procedure SaveEvidence;
  end;

var
  frmScraplingStudio: TfrmScraplingStudio;

implementation

{$R *.lfm}

const
  RULES_QUOTES =
    '[{"name":"quote","selector":"div.quote span.text::text","all":true},' +
    '{"name":"author","selector":"div.quote small.author::text","all":true},' +
    '{"name":"top_tag","selector":"div.quote a.tag::text"}]';

procedure TfrmScraplingStudio.AppendLog(const S: string);
begin
  if memLog <> nil then
    memLog.Lines.Add(S);
  if FLog <> nil then
    begin
      FLog.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + ' ' + S);
      if FLogPath <> '' then
        try
          FLog.SaveToFile(FLogPath);
        except
        end;
    end;
end;

procedure TfrmScraplingStudio.SetStatus(const S: string);
begin
  if lblStatus <> nil then
    lblStatus.Caption := S;
  lblStatus.Update;
  Application.ProcessMessages;
end;

procedure TfrmScraplingStudio.FormCreate(Sender: TObject);
var
  m: string;
  p: Integer;
begin
  FAuto := HasCmd('auto');
  FRunning := False;
  FLastOk := False;
  FLastSummary := '';
  FBase := CmdValue('base', '');
  FJsonPath := CmdValue('json', CapSideFile('result.json'));
  FLogPath := CmdValue('log', CapSideFile('run.log'));
  FShotPath := CmdValue('shot', CapSideFile('screen.png'));
  FLog := TStringList.Create;
  edtUrl.Text := CmdValue('url', 'https://quotes.toscrape.com/');
  edtPages.Text := CmdValue('pages', '2');
  m := LowerCase(CmdValue('mode', 'fetch'));
  if (m = 'extract') or (m = '1') then
    cboMode.ItemIndex := 1
  else if (m = 'links') or (m = '2') then
    cboMode.ItemIndex := 2
  else if (m = 'blob') or (m = '3') then
    cboMode.ItemIndex := 3
  else
    cboMode.ItemIndex := 0;
  if FBase = '' then
    FBase := ExtractFileDir(ExtractFileDir(ParamStr(0)));
  FFacade := TScraplingFacade.Create(FBase, SCRAPLING_DEFAULT_ENDPOINT, True);
  AppendLog('zScrapling-LF Studio 已启动；服务端点 ipc:scrapling；基目录 ' + FBase);
  if FAuto then
    begin
      tmrAuto.Enabled := True;
      SetStatus('自动模式：准备爬取…');
    end
  else
    SetStatus('就绪：等待开始');
  p := 0;
  if p > 0 then ;
end;

procedure TfrmScraplingStudio.FormDestroy(Sender: TObject);
begin
  if FFacade <> nil then
    FFacade.Free;
  if FLog <> nil then
    FLog.Free;
end;

procedure TfrmScraplingStudio.tmrAutoTimer(Sender: TObject);
begin
  tmrAuto.Enabled := False;
  RunScrapling;
  if FAuto then
    begin
      Application.ProcessMessages;
      Sleep(400);
      Application.ProcessMessages;
      SaveEvidence;
      Close;
    end;
end;

procedure TfrmScraplingStudio.btnRunClick(Sender: TObject);
begin
  if FRunning then
    Exit;
  RunScrapling;
end;

function TfrmScraplingStudio.RunScrapling: Boolean;
var
  url: string;
  pages: Integer;
  modeIdx: Integer;
  info: TSCRAPLINGServiceInfo;
  fr: TSCRAPLINGFetchResult;
  er: TSCRAPLINGExtractResult;
  lr: TSCRAPLINGLinksResult;
  params: string;
  v: TScraplingBlobView;
  ok: Boolean;
  head: string;
begin
  Result := False;
  if FRunning then
    Exit;
  FRunning := True;
  btnRun.Enabled := False;
  try
    url := Trim(edtUrl.Text);
    pages := StrToIntDef(Trim(edtPages.Text), 2);
    if pages < 1 then pages := 1;
    if pages > 50 then pages := 50;
    modeIdx := cboMode.ItemIndex;
    FLastOk := False;
    FLastSummary := '';
    AppendLog('--- 开始：mode=' + IntToStr(modeIdx) + ' url=' + url + ' max_pages=' + IntToStr(pages));
    SetStatus('连接 zScrapling-LF 服务…');
    if not FFacade.EnsureService then
      begin
        AppendLog('服务不可用：' + FFacade.LastMessage.Text);
        SetStatus('失败：服务不可用');
        Exit;
      end;
    info := FFacade.Info;
    AppendLog('服务：' + info.Summary);
    ok := False;
    if modeIdx = 1 then
      begin
        SetStatus('规则提取中（最多 ' + IntToStr(pages) + ' 页）…');
        params := '{"url":"' + url + '","max_pages":' + IntToStr(pages) +
          ',"follow":{"enabled":' + BoolToStr(pages > 1, True) +
          ',"max_pages":' + IntToStr(pages) +
          ',"selector":"li.next a::attr(href)","same_domain":true},"rules":' + RULES_QUOTES + '}';
        er := FFacade.Extract(TPascalString(params));
        ok := er.Ok;
        if ok then
          begin
            AppendLog('提取：' + er.Summary);
            AppendLog('items: ' + Copy(er.ItemsJson.Text, 1, 600));
            FLastSummary := er.Summary.Text;
            FJsonPath := FJsonPath;
          end
        else
          AppendLog('提取失败：' + er.ErrorCode + ': ' + er.ErrorMessage);
      end
    else if modeIdx = 2 then
      begin
        SetStatus('链接发现中（最多 ' + IntToStr(pages) + ' 页）…');
        lr := FFacade.LinksUrl(url, 'tag/', pages);
        ok := lr.Ok;
        if ok then
          begin
            AppendLog('链接：' + lr.Summary);
            AppendLog('links: ' + Copy(lr.LinksJson.Text, 1, 600));
            FLastSummary := lr.Summary.Text;
          end
        else
          AppendLog('链接失败：' + lr.ErrorCode + ': ' + lr.ErrorMessage);
      end
    else if modeIdx = 3 then
      begin
        SetStatus('零拷贝 Blob 抓取中…');
        fr := FFacade.Fetch(url, True);
        ok := fr.Ok;
        if ok then
          begin
            AppendLog('抓取：' + fr.Summary);
            v := TScraplingBlobView.Create;
            try
              if v.OpenRef(fr.Blob) then
                begin
                  AppendLog(Format('零拷贝映射：mapped=%s size=%d ptr=0x%p', [BoolToStr(v.IsMapped, True), v.Size, Pointer(v.Data)]));
                  if (v.Data <> nil) and (v.Size > 0) then
                    begin
                      head := string(AnsiString(Copy(PAnsiChar(v.Data), 1, 80)));
                      AppendLog('映射首 80 字节：' + StringReplace(head, #10, ' ', [rfReplaceAll]));
                    end;
                  FLastSummary := fr.Summary.Text + Format(' | mmap_size=%d', [v.Size]);
                end
              else
                begin
                  AppendLog('映射失败：' + fr.Blob.Path.Text);
                  ok := False;
                end;
            finally
              v.Free;
            end;
          end
        else
          AppendLog('抓取失败：' + fr.ErrorCode + ': ' + fr.ErrorMessage);
      end
    else
      begin
        SetStatus('单页抓取中…');
        fr := FFacade.Fetch(url, False);
        ok := fr.Ok;
        if ok then
          begin
            AppendLog('抓取：' + fr.Summary);
            AppendLog('标题：' + fr.Title.Text + '  Content-Type：' + fr.ContentType.Text);
            AppendLog('HTML 预览：' + Copy(StringReplace(fr.Html.Text, #10, ' ', [rfReplaceAll]), 1, 300));
            FLastSummary := fr.Summary.Text;
          end
        else
          AppendLog('抓取失败：' + fr.ErrorCode + ': ' + fr.ErrorMessage);
      end;
    FLastOk := ok;
    if ok then
      begin
        SetStatus('完成：' + FLastSummary);
        AppendLog('DEMO_OK');
      end
    else
      begin
        SetStatus('失败：' + FLastSummary);
        AppendLog('DEMO_FAILED');
      end;
    Result := ok;
  finally
    btnRun.Enabled := True;
    FRunning := False;
  end;
end;

procedure TfrmScraplingStudio.SaveEvidence;
var
  detail: string;
  root: string;
  fs: TFileStream;
  b: TBytes;
  json: string;
begin
  try
    if CapCaptureForm(Self, FShotPath, detail) then
      AppendLog('截图：' + FShotPath + ' [' + detail + ']')
    else
      AppendLog('截图失败：' + detail);
  except
    on e: Exception do
      AppendLog('截图异常：' + e.Message);
  end;
  json := '{"ok":' + BoolToStr(FLastOk, True) + ',"mode_index":' + IntToStr(cboMode.ItemIndex) +
    ',"url":"' + StringReplace(Trim(edtUrl.Text), '\', '\\', [rfReplaceAll]) + '"' +
    ',"pages":' + IntToStr(StrToIntDef(Trim(edtPages.Text), 0)) +
    ',"summary":"' + StringReplace(FLastSummary, '"', '\"', [rfReplaceAll]) + '"' +
    ',"screenshot":"' + StringReplace(FShotPath, '\', '\\', [rfReplaceAll]) + '"' +
    ',"ts":"' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '"}';
  try
    fs := TFileStream.Create(FJsonPath, fmCreate);
    try
      b := TEncoding.UTF8.GetBytes(json);
      if Length(b) > 0 then
        fs.WriteBuffer(b[0], Length(b));
    finally
      fs.Free;
    end;
  except
  end;
  try
    FLog.SaveToFile(FLogPath);
  except
  end;
  root := '';
  if root <> '' then ;
end;

end.