program zScrapling_BookPriceCompare;
{ ============================================================================
  _1571_zScrapling_BookPriceCompare - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingBookPriceCompare.Form.lfm and is paired with zScraplingBookPriceCompare.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingBookPriceCompare.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1571_zScrapling_BookPriceCompare';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingBookPriceCompare, frmzScraplingBookPriceCompare);
  Application.Run;
end.
