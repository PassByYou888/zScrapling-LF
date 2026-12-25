program zScrapling_BookPriceCompare;
{ ============================================================================
  _1571_zScrapling_BookPriceCompare - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingBookPriceCompare.Form.lfm and is paired with zScraplingBookPriceCompare.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingBookPriceCompare.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1571_zScrapling_BookPriceCompare';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingBookPriceCompare, frmzScraplingBookPriceCompare);
  Application.Run;
end.
