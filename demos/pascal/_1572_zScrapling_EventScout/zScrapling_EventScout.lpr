program zScrapling_EventScout;
{ ============================================================================
  _1572_zScrapling_EventScout - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingEventScout.Form.lfm and is paired with zScraplingEventScout.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingEventScout.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1572_zScrapling_EventScout';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingEventScout, frmzScraplingEventScout);
  Application.Run;
end.
