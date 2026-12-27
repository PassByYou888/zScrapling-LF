program zScrapling_JobsDigest;
{ ============================================================================
  _1577_zScrapling_JobsDigest - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingJobsDigest.Form.lfm and is paired with zScraplingJobsDigest.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingJobsDigest.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1577_zScrapling_JobsDigest';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingJobsDigest, frmzScraplingJobsDigest);
  Application.Run;
end.
