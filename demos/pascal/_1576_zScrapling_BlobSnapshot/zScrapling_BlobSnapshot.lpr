program zScrapling_BlobSnapshot;
{ ============================================================================
  _1576_zScrapling_BlobSnapshot - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingBlobSnapshot.Form.lfm and is paired with zScraplingBlobSnapshot.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingBlobSnapshot.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1576_zScrapling_BlobSnapshot';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingBlobSnapshot, frmzScraplingBlobSnapshot);
  Application.Run;
end.
