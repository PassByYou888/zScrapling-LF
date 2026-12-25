program zScrapling_ThemeCards;
{ ============================================================================
  _1574_zScrapling_ThemeCards - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingThemeCards.Form.lfm and is paired with zScraplingThemeCards.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingThemeCards.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1574_zScrapling_ThemeCards';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingThemeCards, frmzScraplingThemeCards);
  Application.Run;
end.
