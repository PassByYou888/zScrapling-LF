program zScrapling_BatchSitePulse;
{ ============================================================================
  _1578_zScrapling_BatchSitePulse - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingBatchSitePulse.Form.lfm and is paired with zScraplingBatchSitePulse.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingBatchSitePulse.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1578_zScrapling_BatchSitePulse';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingBatchSitePulse, frmzScraplingBatchSitePulse);
  Application.Run;
end.
