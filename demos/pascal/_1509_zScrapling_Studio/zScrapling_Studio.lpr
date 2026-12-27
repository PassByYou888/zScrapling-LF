program zScrapling_Studio;
{ ============================================================================
  _1509_zScrapling_Studio - LCL GUI demo for the zScrapling-LF service (App "Scrapling").

  The window layout is designed in zScraplingStudio.Form.lfm (Lazarus form
  designer) and paired with zScraplingStudio.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingStudio.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := 'zScrapling-LF Studio';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmScraplingStudio, frmScraplingStudio);
  Application.Run;
end.