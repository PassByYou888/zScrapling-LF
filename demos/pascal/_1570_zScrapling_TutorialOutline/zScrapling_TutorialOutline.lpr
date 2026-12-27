program zScrapling_TutorialOutline;
{ ============================================================================
  _1570_zScrapling_TutorialOutline - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingTutorialOutline.Form.lfm and is paired with zScraplingTutorialOutline.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingTutorialOutline.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1570_zScrapling_TutorialOutline';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingTutorialOutline, frmzScraplingTutorialOutline);
  Application.Run;
end.
