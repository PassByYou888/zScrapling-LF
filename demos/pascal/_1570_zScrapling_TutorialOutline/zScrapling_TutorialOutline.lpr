program zScrapling_TutorialOutline;
{ ============================================================================
  _1570_zScrapling_TutorialOutline - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingTutorialOutline.Form.lfm and is paired with zScraplingTutorialOutline.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingTutorialOutline.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1570_zScrapling_TutorialOutline';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingTutorialOutline, frmzScraplingTutorialOutline);
  Application.Run;
end.
