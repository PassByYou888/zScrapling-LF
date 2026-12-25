program zScrapling_LinkAtlas;
{ ============================================================================
  _1575_zScrapling_LinkAtlas - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingLinkAtlas.Form.lfm and is paired with zScraplingLinkAtlas.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingLinkAtlas.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1575_zScrapling_LinkAtlas';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingLinkAtlas, frmzScraplingLinkAtlas);
  Application.Run;
end.
