program zScrapling_CrawlBench;
{ ============================================================================
  _1579_zScrapling_CrawlBench - LCL GUI demo for the zScrapling-LF service (ipc:scrapling).

  Layout lives in zScraplingCrawlBench.Form.lfm and is paired with zScraplingCrawlBench.Form.pas.
  ============================================================================ }
{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  Interfaces, Forms, zScraplingCrawlBench.Form;
{$R *.res}

begin
  Application.Scaled := True;
  Application.Title := '_1579_zScrapling_CrawlBench';
  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TfrmzScraplingCrawlBench, frmzScraplingCrawlBench);
  Application.Run;
end.
