program zScrapling_JobsDigest;
{ ============================================================================
  _1577_zScrapling_JobsDigest - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingJobsDigest.Form.lfm and is paired with zScraplingJobsDigest.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingJobsDigest.Form;

begin
  Application.Scaled := False;
  Application.Title := '_1577_zScrapling_JobsDigest';
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingJobsDigest, frmzScraplingJobsDigest);
  Application.Run;
end.
