program zScrapling_Compat;
{ ============================================================================
  zScrapling_Compat - lightweight Delphi compatibility demo for zScrapling-LF.
  One representative flow: ensure service -> Info -> Fetch(save_blob) ->
  zero-copy TScraplingBlobView.  Lazarus/FPC demos 1508-1509 + 1570-1579 are the main set.
  ============================================================================ }
{$APPTYPE CONSOLE}

uses
  SysUtils, Scrapling.Types, Scrapling.Facade, Scrapling.Blob;

var
  F: TScraplingFacade;
  Info: TSCRAPLINGServiceInfo;
  R: TSCRAPLINGFetchResult;
  V: TScraplingBlobView;
  Base, OkText: string;
begin
  ExitCode := 1;
  Base := '';
  if ParamCount >= 1 then Base := ParamStr(1);
  F := TScraplingFacade.Create(Base, SCRAPLING_DEFAULT_ENDPOINT, True);
  try
    if not F.EnsureService then
      begin
        WriteLn('SERVICE_NOT_READY: ', F.LastMessage.Text);
        Exit;
      end;
    Info := F.Info;
    WriteLn('INFO ok=', Info.Ok, ' ', Info.Summary.Text);
    R := F.Fetch('https://quotes.toscrape.com/', True);
    WriteLn('FETCH ok=', R.Ok, ' ', R.Summary.Text);
    OkText := '';
    if R.Ok and R.Blob.Present then
      begin
        V := TScraplingBlobView.Create;
        try
          if V.OpenRef(R.Blob) and (V.Size > 0) then
            begin
              OkText := V.AsString;
              WriteLn(Format('BLOB mapped=%s size=%d ptr=0x%p chars=%d',
                [BoolToStr(V.IsMapped, True), V.Size, Pointer(V.Data), Length(OkText)]));
            end;
        finally
          V.Free;
        end;
      end;
    if Info.Ok and R.Ok and (Length(OkText) > 0) then
      begin
        WriteLn('DELPHI_COMPAT_OK');
        ExitCode := 0;
      end
    else
      WriteLn('DELPHI_COMPAT_FAILED');
  finally
    F.Free;
  end;
end.