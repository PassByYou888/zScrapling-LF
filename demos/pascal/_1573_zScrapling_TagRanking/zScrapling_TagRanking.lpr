program zScrapling_TagRanking;
{ ============================================================================
  _1573_zScrapling_TagRanking - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingTagRanking.Form.lfm and is paired with zScraplingTagRanking.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingTagRanking.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1573_zScrapling_TagRanking';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingTagRanking, frmzScraplingTagRanking);
  Application.Run;
end.
