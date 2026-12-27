program zScrapling_EventScout;
{ ============================================================================
  _1572_zScrapling_EventScout - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingEventScout.Form.lfm and is paired with zScraplingEventScout.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingEventScout.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1572_zScrapling_EventScout';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingEventScout, frmzScraplingEventScout);
  Application.Run;
end.
