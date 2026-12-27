program zScrapling_LinkAtlas;
{ ============================================================================
  _1575_zScrapling_LinkAtlas - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingLinkAtlas.Form.lfm and is paired with zScraplingLinkAtlas.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingLinkAtlas.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1575_zScrapling_LinkAtlas';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingLinkAtlas, frmzScraplingLinkAtlas);
  Application.Run;
end.
