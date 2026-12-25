program zScrapling_BlobSnapshot;
{ ============================================================================
  _1576_zScrapling_BlobSnapshot - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingBlobSnapshot.Form.lfm and is paired with zScraplingBlobSnapshot.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingBlobSnapshot.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1576_zScrapling_BlobSnapshot';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingBlobSnapshot, frmzScraplingBlobSnapshot);
  Application.Run;
end.
