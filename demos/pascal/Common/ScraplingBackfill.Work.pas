unit ScraplingBackfill.Work;
{ ============================================================================
  ScraplingBackfill.Work - shared business logic for the second-wave zScrapling-LF
  Lazarus/FPC demos (1559-1568).  Each scenario calls the real App "Crawl"
  service through TScraplingFacade and writes a real CSV/TXT/HTML artifact next
  to the executable.  The UI forms only collect inputs and display the log.
  ============================================================================ }
{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Math, Dialogs, Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Json,
  Scrapling.Types, Scrapling.Json, Scrapling.Facade, Scrapling.Blob;

function RunScraplingScenario(const ScenarioId, Input1, Input2, OutDir: string;
  Facade: TScraplingFacade; Log: TStrings; out Summary: string): Boolean;

implementation

const
  RULES_JOBS =
    '[{"name":"title","selector":"h2.listing-company span.listing-company-name a::text","all":true},' +
    '{"name":"href","selector":"h2.listing-company span.listing-company-name a::attr(href)","attr":"href","all":true},' +
    '{"name":"location","selector":"h2.listing-company span.listing-location a::text","all":true},' +
    '{"name":"posted","selector":"span.listing-posted time::text","all":true}]';
  RULES_EVENTS =
    '[{"name":"title","selector":"ul.list-recent-events h3.event-title a::text","all":true},' +
    '{"name":"href","selector":"ul.list-recent-events h3.event-title a::attr(href)","attr":"href","all":true},' +
    '{"name":"date","selector":"ul.list-recent-events time::attr(datetime)","attr":"datetime","all":true},' +
    '{"name":"location","selector":"ul.list-recent-events span.event-location::text","all":true}]';
  RULES_DOCS =
    '[{"name":"title","selector":"title::text"},' +
    '{"name":"h1","selector":"h1::text","all":true},' +
    '{"name":"toc_href","selector":"div.toctree-wrapper a::attr(href)","attr":"href","all":true}]';
  RULES_QUOTES =
    '[{"name":"quote","selector":"div.quote span.text::text","all":true},' +
    '{"name":"author","selector":"div.quote small.author::text","all":true}]';
  RULES_TAGS =
    '[{"name":"tags","selector":"div.quote a.tag::text","all":true}]';
  RULES_BOOKS =
    '[{"name":"title","selector":"article.product_pod h3 a::attr(title)","attr":"title","all":true},' +
    '{"name":"price","selector":"article.product_pod p.price_color::text","all":true}]';

function Jq(const S: string): string;
begin
  Result := StringReplace(StringReplace(StringReplace(S, '\', '\\', [rfReplaceAll]),
    '"', '\"', [rfReplaceAll]), #13#10, '\n', [rfReplaceAll]);
end;

function Csvq(const S: string): string;
begin
  Result := '"' + StringReplace(StringReplace(S, '"', '""', [rfReplaceAll]), #13#10, ' ', [rfReplaceAll]) + '"';
end;

procedure WriteUtf8Text(const Path, Content: string);
var
  fs: TFileStream;
  b: TBytes;
begin
  fs := TFileStream.Create(Path, fmCreate);
  try
    b := TEncoding.UTF8.GetBytes(Content);
    if Length(b) > 0 then
      fs.WriteBuffer(b[0], Length(b));
  finally
    fs.Free;
  end;
end;

function OutFile(const OutDir, Name: string): string;
begin
  Result := IncludeTrailingPathDelimiter(OutDir) + Name;
end;

function CleanOneLine(const S: string): string;
begin
  Result := Trim(StringReplace(StringReplace(S, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]));
  while Pos('  ', Result) > 0 do
    Result := StringReplace(Result, '  ', ' ', [rfReplaceAll]);
end;

function ArrOf(const Obj: TZ_JsonObject; const Name: string): TZ_JsonArray;
begin
  if Obj = nil then Exit(nil);
  Result := Obj.A[Name];
end;

function ArrCount(const Obj: TZ_JsonObject; const Name: string): Integer;
var a: TZ_JsonArray;
begin
  a := ArrOf(Obj, Name);
  if a = nil then Result := 0 else Result := a.Count;
end;

function ArrStr(const Obj: TZ_JsonObject; const Name: string; Index: Integer): string;
var a: TZ_JsonArray;
begin
  Result := '';
  a := ArrOf(Obj, Name);
  if (a <> nil) and (Index >= 0) and (Index < a.Count) then
    Result := CleanOneLine(a.S[Index]);
end;

function ArrInt(const Obj: TZ_JsonObject; const Name: string; Index: Integer): Integer;
var a: TZ_JsonArray;
begin
  Result := 0;
  a := ArrOf(Obj, Name);
  if (a <> nil) and (Index >= 0) and (Index < a.Count) then
    Result := a.I[Index];
end;

function ParseItems(const ItemsJson: string): TZ_JsonObject;
begin
  Result := SCRAPLINGParseText(TPascalString('{"a":' + ItemsJson + '}'));
end;

function FirstItem(root: TZ_JsonObject): TZ_JsonObject;
var a: TZ_JsonArray;
begin
  Result := nil;
  if root = nil then Exit;
  a := root.A['a'];
  if (a <> nil) and (a.Count > 0) then Result := a.O[0];
end;

function MakeFollow(Pages: Integer): string;
begin
  if Pages < 1 then Pages := 1;
  Result := ',"follow":{"enabled":' + BoolToStr(Pages > 1, True) +
    ',"selector":"li.next a::attr(href)","max_pages":' + IntToStr(Pages) + ',"same_domain":true}';
end;

function RunJobs(const Url: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; it: TZ_JsonObject;
  n, i, lim: Integer; csv: string; title, loc, posted, href: string;
begin
  Log.Add('--- Python 招聘雷达：' + Url);
  er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_JOBS + ',"max_items":100}'));
  Log.Add('extract：' + er.Summary);
  Result := er.Ok and (er.ItemsCount > 0);
  if not Result then begin Summary := er.Summary; Exit; end;
  root := ParseItems(er.ItemsJson.Text);
  try
    it := FirstItem(root);
    n := ArrCount(it, 'title');
    csv := 'seq,title,location,posted,url'#13#10;
    lim := n; if lim > 20 then lim := 20;
    for i := 0 to lim - 1 do
      begin
        title := ArrStr(it, 'title', i);
        loc := ArrStr(it, 'location', i);
        posted := ArrStr(it, 'posted', i);
        href := ArrStr(it, 'href', i);
        Log.Add(Format('%02d. %s | %s | %s', [i + 1, Copy(title, 1, 46), loc, posted]));
        if href <> '' then Log.Add('    https://www.python.org' + href);
      end;
    for i := 0 to n - 1 do
      csv := csv + IntToStr(i + 1) + ',' + Csvq(ArrStr(it, 'title', i)) + ',' +
        Csvq(ArrStr(it, 'location', i)) + ',' + Csvq(ArrStr(it, 'posted', i)) + ',' +
        Csvq('https://www.python.org' + ArrStr(it, 'href', i)) + #13#10;
    WriteUtf8Text(OutFile(OutDir, 'jobs_radar.csv'), csv);
    Log.Add('已导出 jobs_radar.csv');
    Summary := Format('采集 %d 个职位，页面 %d', [n, er.PagesCrawled]);
  finally
    if root <> nil then DisposeObject(root);
  end;
end;

function RunEvents(const Url: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; it: TZ_JsonObject;
  n, i, lim: Integer; csv, title, dt, loc, href: string;
begin
  Log.Add('--- Python 活动日历：' + Url);
  er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_EVENTS + ',"max_items":100}'));
  Log.Add('extract：' + er.Summary);
  Result := er.Ok and (er.ItemsCount > 0);
  if not Result then begin Summary := er.Summary; Exit; end;
  root := ParseItems(er.ItemsJson.Text);
  try
    it := FirstItem(root);
    n := ArrCount(it, 'title');
    csv := 'seq,date,title,location,url'#13#10;
    lim := n; if lim > 20 then lim := 20;
    for i := 0 to lim - 1 do
      begin
        title := ArrStr(it, 'title', i);
        dt := Copy(ArrStr(it, 'date', i), 1, 10);
        loc := ArrStr(it, 'location', i);
        href := ArrStr(it, 'href', i);
        Log.Add(Format('%02d. [%s] %s', [i + 1, dt, Copy(title, 1, 42)]));
        if loc <> '' then Log.Add('    地点：' + loc);
        if href <> '' then Log.Add('    链接：https://www.python.org' + href);
      end;
    for i := 0 to n - 1 do
      csv := csv + IntToStr(i + 1) + ',' + Csvq(Copy(ArrStr(it, 'date', i), 1, 10)) + ',' +
        Csvq(ArrStr(it, 'title', i)) + ',' + Csvq(ArrStr(it, 'location', i)) + ',' +
        Csvq('https://www.python.org' + ArrStr(it, 'href', i)) + #13#10;
    WriteUtf8Text(OutFile(OutDir, 'events_calendar.csv'), csv);
    Log.Add('已导出 events_calendar.csv');
    Summary := Format('收录 %d 场活动，页面 %d', [n, er.PagesCrawled]);
  finally
    if root <> nil then DisposeObject(root);
  end;
end;

function RunDocsOutline(const Url: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; it: TZ_JsonObject;
  n, i, lim: Integer; csv, href: string;
begin
  Log.Add('--- 文档目录大纲：' + Url);
  er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_DOCS + ',"max_items":10}'));
  Log.Add('extract：' + er.Summary);
  Result := er.Ok and (er.ItemsCount > 0);
  if not Result then begin Summary := er.Summary; Exit; end;
  root := ParseItems(er.ItemsJson.Text);
  try
    it := FirstItem(root);
    n := ArrCount(it, 'toc_href');
    csv := 'seq,href'#13#10;
    Log.Add('页面：' + it.S['title']);
    lim := n; if lim > 24 then lim := 24;
    for i := 0 to lim - 1 do
      begin
        href := ArrStr(it, 'toc_href', i);
        Log.Add(Format('%02d. %s', [i + 1, Copy(href, 1, 72)]));
      end;
    for i := 0 to n - 1 do
      csv := csv + IntToStr(i + 1) + ',' + Csvq(ArrStr(it, 'toc_href', i)) + #13#10;
    WriteUtf8Text(OutFile(OutDir, 'docs_outline.csv'), csv);
    Log.Add('已导出 docs_outline.csv');
    Result := n > 0;
    Summary := Format('目录条目 %d 条，页面 %d', [n, er.PagesCrawled]);
  finally
    if root <> nil then DisposeObject(root);
  end;
end;

function RunQuoteCards(const Url, Extra: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; arr: TZ_JsonArray; it: TZ_JsonObject;
  p, pages, n, i, total, lim: Integer; csv, q, a: string;
begin
  pages := StrToIntDef(Trim(Extra), 2);
  if pages < 1 then pages := 1;
  if pages > 5 then pages := 5;
  Log.Add(Format('--- 名言卡片流：%s（%d 页）', [Url, pages]));
  er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_QUOTES + MakeFollow(pages) + ',"max_items":50}'));
  Log.Add('extract：' + er.Summary);
  Result := er.Ok and (er.ItemsCount > 0);
  if not Result then begin Summary := er.Summary; Exit; end;
  root := ParseItems(er.ItemsJson.Text);
  try
    arr := root.A['a'];
    csv := 'seq,page,quote,author'#13#10;
    total := 0;
    if arr <> nil then
      for p := 0 to arr.Count - 1 do
        begin
          it := arr.O[p];
          n := ArrCount(it, 'quote');
          for i := 0 to n - 1 do
            begin
              q := ArrStr(it, 'quote', i);
              a := ArrStr(it, 'author', i);
              Inc(total);
              lim := total;
              if lim <= 18 then
                Log.Add(Format('%02d. “%s” — %s', [lim, Copy(q, 1, 62), a]));
              csv := csv + IntToStr(total) + ',' + IntToStr(p + 1) + ',' + Csvq(q) + ',' + Csvq(a) + #13#10;
            end;
        end;
    WriteUtf8Text(OutFile(OutDir, 'quote_cards.csv'), csv);
    Log.Add('已导出 quote_cards.csv');
    Result := total > 0;
    Summary := Format('整理 %d 张名言卡片，页面 %d', [total, er.PagesCrawled]);
  finally
    if root <> nil then DisposeObject(root);
  end;
end;

function RunTagCloud(const Url, Extra: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; arr: TZ_JsonArray; it: TZ_JsonObject;
  tags, counts: TStringList;
  p, i, j, n, idx, total, k: Integer;
  t, csv, bars: string;
begin
  n := StrToIntDef(Trim(Extra), 2);
  if n < 1 then n := 1;
  if n > 5 then n := 5;
  Log.Add(Format('--- 标签热度统计：%s（%d 页）', [Url, n]));
  er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_TAGS + MakeFollow(n) + ',"max_items":50}'));
  Log.Add('extract：' + er.Summary);
  Result := er.Ok and (er.ItemsCount > 0);
  if not Result then begin Summary := er.Summary; Exit; end;
  root := ParseItems(er.ItemsJson.Text);
  tags := TStringList.Create; counts := TStringList.Create;
  try
    arr := root.A['a'];
    total := 0;
    if arr <> nil then
      for p := 0 to arr.Count - 1 do
        begin
          it := arr.O[p];
          k := ArrCount(it, 'tags');
          for i := 0 to k - 1 do
            begin
              t := LowerCase(ArrStr(it, 'tags', i));
              Inc(total);
              if t = '' then Continue;
              idx := tags.IndexOf(t);
              if idx < 0 then begin tags.Add(t); counts.Add('1'); end
              else counts[idx] := IntToStr(StrToInt(counts[idx]) + 1);
            end;
        end;
    k := tags.Count;
    j := 0;
    for i := 1 to k - 1 do
      if StrToInt(counts[i]) > StrToInt(counts[0]) then begin t := tags[0]; tags[0] := tags[i]; tags[i] := t; t := counts[0]; counts[0] := counts[i]; counts[i] := t; end;
    // simple full selection sort (small n)
    for i := 0 to k - 2 do
      for j := i + 1 to k - 1 do
        if StrToInt(counts[j]) > StrToInt(counts[i]) then
          begin
            t := tags[i]; tags[i] := tags[j]; tags[j] := t;
            t := counts[i]; counts[i] := counts[j]; counts[j] := t;
          end;
    csv := 'rank,tag,count'#13#10;
    for i := 0 to k - 1 do
      begin
        csv := csv + IntToStr(i + 1) + ',' + Csvq(tags[i]) + ',' + counts[i] + #13#10;
        if i < 12 then
          begin
            bars := StringOfChar('#', Min(20, StrToIntDef(counts[i], 0)));
            Log.Add(Format('%02d. %-24s %3s  %s', [i + 1, Copy(tags[i], 1, 24), counts[i], bars]));
          end;
      end;
    WriteUtf8Text(OutFile(OutDir, 'tag_cloud.csv'), csv);
    Log.Add('已导出 tag_cloud.csv');
    Result := total > 0;
    Summary := Format('标签出现 %d 次，独立标签 %d 个，页面 %d', [total, k, er.PagesCrawled]);
  finally
    tags.Free; counts.Free;
    if root <> nil then DisposeObject(root);
  end;
end;

function RunBookshelf(const Url, Extra: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; arr: TZ_JsonArray; it: TZ_JsonObject;
  p, pages, n, i, total: Integer; csv, title, price: string;
begin
  pages := StrToIntDef(Trim(Extra), 2);
  if pages < 1 then pages := 1;
  if pages > 5 then pages := 5;
  Log.Add(Format('--- 图书目录采集：%s（%d 页）', [Url, pages]));
  er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_BOOKS + MakeFollow(pages) + ',"max_items":200}'));
  Log.Add('extract：' + er.Summary);
  Result := er.Ok and (er.ItemsCount > 0);
  if not Result then begin Summary := er.Summary; Exit; end;
  root := ParseItems(er.ItemsJson.Text);
  try
    arr := root.A['a'];
    csv := 'seq,page,title,price'#13#10;
    total := 0;
    if arr <> nil then
      for p := 0 to arr.Count - 1 do
        begin
          it := arr.O[p];
          n := ArrCount(it, 'title');
          for i := 0 to n - 1 do
            begin
              title := ArrStr(it, 'title', i);
              price := ArrStr(it, 'price', i);
              Inc(total);
              if total <= 20 then
                Log.Add(Format('%02d. %-48s %s', [total, Copy(title, 1, 48), price]));
              csv := csv + IntToStr(total) + ',' + IntToStr(p + 1) + ',' + Csvq(title) + ',' + Csvq(price) + #13#10;
            end;
        end;
    WriteUtf8Text(OutFile(OutDir, 'bookshelf.csv'), csv);
    Log.Add('已导出 bookshelf.csv');
    Result := total > 0;
    Summary := Format('采集 %d 本图书，页面 %d', [total, er.PagesCrawled]);
  finally
    if root <> nil then DisposeObject(root);
  end;
end;

function RunLinkAtlas(const Url, Extra: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  lr: TSCRAPLINGLinksResult;
  root: TZ_JsonObject; arr: TZ_JsonArray; obj: TZ_JsonObject;
  parts: TStringList;
  pages, i, nTag, nAuthor, nPage, nOther: Integer;
  pattern, csv, link, bucket: string;
begin
  parts := TStringList.Create;
  try
    parts.Delimiter := '|'; parts.StrictDelimiter := True;
    parts.DelimitedText := Trim(Extra);
    pages := StrToIntDef(parts[0], 2);
    if pages < 1 then pages := 1; if pages > 5 then pages := 5;
    if parts.Count > 1 then pattern := parts[1] else pattern := 'tag/';
    Log.Add(Format('--- 链接路径图谱：%s（pattern=%s, %d 页）', [Url, pattern, pages]));
    lr := Facade.LinksUrl(Url, pattern, pages);
    Log.Add('links：' + lr.Summary);
    Result := lr.Ok and (lr.LinksCount > 0);
    if not Result then begin Summary := lr.Summary; Exit; end;
    root := SCRAPLINGParseText(TPascalString('{"a":' + lr.LinksJson.Text + '}'));
    try
      arr := root.A['a'];
      nTag := 0; nAuthor := 0; nPage := 0; nOther := 0;
      csv := 'seq,bucket,url'#13#10;
      if arr <> nil then
        for i := 0 to arr.Count - 1 do
          begin
            obj := arr.O[i];
            if obj <> nil then link := CleanOneLine(obj.S['url']) else link := CleanOneLine(arr.S[i]);
            if Pos('/tag/', link) > 0 then begin bucket := 'tag'; Inc(nTag); end
            else if Pos('/author/', link) > 0 then begin bucket := 'author'; Inc(nAuthor); end
            else if Pos('/page/', link) > 0 then begin bucket := 'page'; Inc(nPage); end
            else begin bucket := 'other'; Inc(nOther); end;
            if i < 24 then Log.Add(Format('%02d. [%-6s] %s', [i + 1, bucket, Copy(link, 1, 70)]));
            csv := csv + IntToStr(i + 1) + ',' + bucket + ',' + Csvq(link) + #13#10;
          end;
      WriteUtf8Text(OutFile(OutDir, 'link_atlas.csv'), csv);
      Log.Add('已导出 link_atlas.csv');
      Summary := Format('链接 %d 条（tag=%d author=%d page=%d other=%d）', [lr.LinksCount, nTag, nAuthor, nPage, nOther]);
    finally
      if root <> nil then DisposeObject(root);
    end;
  finally
    parts.Free;
  end;
end;

function SplitPipes(const S: string): TStringList;
begin
  Result := TStringList.Create;
  Result.Delimiter := '|'; Result.StrictDelimiter := True;
  Result.DelimitedText := StringReplace(StringReplace(S, #13#10, '|', [rfReplaceAll]), #10, '|', [rfReplaceAll]);
end;

function RunBatchPulse(const Input: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  parts: TStringList;
  i, okCount: Integer;
  params, csv, title, h1, url: string;
  er: TSCRAPLINGExtractResult;
  root: TZ_JsonObject; arr: TZ_JsonArray; it: TZ_JsonObject; hArr: TZ_JsonArray;
begin
  parts := SplitPipes(Input);
  try
    params := '{"urls":[';
    for i := 0 to parts.Count - 1 do
      begin
        if Trim(parts[i]) = '' then Continue;
        if params[Length(params)] <> '[' then params := params + ',';
        params := params + '"' + Jq(Trim(parts[i])) + '"';
      end;
    params := params + '],"rules":[{"name":"title","selector":"title::text"},' +
      '{"name":"h1","selector":"h1::text","all":true}],"max_items":20,"timeout_s":20,"follow":{"enabled":true,"selector":"a.__lf_never_match__","max_pages":' + IntToStr(parts.Count) + '}}';
    Log.Add('--- 批量站点巡检：' + IntToStr(parts.Count) + ' 个入口');
    er := Facade.Extract(TPascalString(params));
    Log.Add('extract：' + er.Summary);
    Result := er.Ok and (er.ItemsCount > 0);
    if not Result then begin Summary := er.Summary; Exit; end;
    root := ParseItems(er.ItemsJson.Text);
    try
      arr := root.A['a'];
      csv := 'seq,status,title,h1,url'#13#10;
      okCount := 0;
      if arr <> nil then
        for i := 0 to arr.Count - 1 do
          begin
            it := arr.O[i];
            url := it.S['_url'];
            title := CleanOneLine(it.S['title']);
            hArr := it.A['h1'];
            if (hArr <> nil) and (hArr.Count > 0) then h1 := CleanOneLine(hArr.S[0]) else h1 := '';
            if it.I['_status'] > 0 then Inc(okCount);
            Log.Add(Format('%02d. HTTP %d | %s', [i + 1, it.I['_status'], Copy(title, 1, 48)]));
            Log.Add('    URL：' + url);
            if h1 <> '' then Log.Add('    H1 ：' + Copy(h1, 1, 56));
            csv := csv + IntToStr(i + 1) + ',' + IntToStr(it.I['_status']) + ',' + Csvq(title) + ',' + Csvq(h1) + ',' + Csvq(url) + #13#10;
          end;
      WriteUtf8Text(OutFile(OutDir, 'batch_pulse.csv'), csv);
      Log.Add('已导出 batch_pulse.csv');
      Result := okCount = arr.Count;
      Summary := Format('巡检 %d 站，HTTP 有响应 %d 站', [arr.Count, okCount]);
    finally
      if root <> nil then DisposeObject(root);
    end;
  finally
    parts.Free;
  end;
end;

function RunBlobVault(const Url: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  fr: TSCRAPLINGFetchResult;
  v: TScraplingBlobView;
  html, head, filePath, csv: string;
begin
  Log.Add('--- 零拷贝网页归档：' + Url);
  fr := Facade.Fetch(Url, True);
  Log.Add('fetch：' + fr.Summary);
  Result := fr.Ok and fr.Blob.Present;
  if not Result then begin Summary := fr.Summary; Exit; end;
  v := TScraplingBlobView.Create;
  try
    Result := v.OpenRef(fr.Blob) and (v.Size > 0);
    if not Result then begin Summary := 'Blob 映射失败'; Log.Add('Blob 映射失败：' + fr.Blob.Path.Text); Exit; end;
    html := v.AsString;
    filePath := OutFile(OutDir, 'blob_vault.html');
    WriteUtf8Text(filePath, html);
    head := CleanOneLine(Copy(html, 1, 140));
    Log.Add(Format('零拷贝映射：mapped=%s size=%d ptr=0x%p', [BoolToStr(v.IsMapped, True), v.Size, Pointer(v.Data)]));
    Log.Add('SHA-256：' + fr.Blob.Sha256.Text);
    Log.Add('头部文本：' + head);
    Log.Add('已归档：blob_vault.html');
    csv := 'url,size,sha256,file'#13#10 + Csvq(Url) + ',' + IntToStr(fr.Blob.Size) + ',' + Csvq(fr.Blob.Sha256.Text) + ',' + Csvq('blob_vault.html') + #13#10;
    WriteUtf8Text(OutFile(OutDir, 'blob_vault_manifest.csv'), csv);
    Summary := Format('归档 %d 字节，mmap=%s，已写 blob_vault.html', [fr.Blob.Size, BoolToStr(v.IsMapped, True)]);
  finally
    v.Free;
  end;
end;

function RunSpeedLadder(const Url, Extra: string; Facade: TScraplingFacade; Log: TStrings; const OutDir: string; out Summary: string): Boolean;
var
  maxP, p: Integer;
  t0, t1: QWord;
  fr: TSCRAPLINGFetchResult;
  er: TSCRAPLINGExtractResult;
  csv: string;
  fetchMs, exMs: array[1..3] of Int64;
  exItems: array[1..3] of Integer;
begin
  maxP := StrToIntDef(Trim(Extra), 3);
  if maxP < 1 then maxP := 1; if maxP > 3 then maxP := 3;
  Log.Add(Format('--- 抓取耗时阶梯：%s（1..%d 页）', [Url, maxP]));
  t0 := GetTickCount64;
  fr := Facade.Fetch(Url, False);
  t1 := GetTickCount64;
  fetchMs[1] := Int64(t1 - t0);
  Log.Add(Format('fetch 单页：%d ms, ok=%s, HTTP=%d', [fetchMs[1], BoolToStr(fr.Ok, True), fr.Status]));
  csv := 'mode,pages,elapsed_ms,items,ok'#13#10;
  csv := csv + 'fetch,1,' + IntToStr(fetchMs[1]) + ',1,' + BoolToStr(fr.Ok, True) + #13#10;
  Result := fr.Ok;
  for p := 1 to maxP do
    begin
      t0 := GetTickCount64;
      er := Facade.Extract(TPascalString('{"url":"' + Jq(Url) + '","rules":' + RULES_QUOTES + MakeFollow(p) + ',"max_items":50}'));
      t1 := GetTickCount64;
      exMs[p] := Int64(t1 - t0); exItems[p] := er.ItemsCount;
      Log.Add(Format('extract %d 页：%d ms, pages=%d, items=%d', [p, exMs[p], er.PagesCrawled, er.ItemsCount]));
      csv := csv + 'extract,' + IntToStr(p) + ',' + IntToStr(exMs[p]) + ',' + IntToStr(er.ItemsCount) + ',' + BoolToStr(er.Ok, True) + #13#10;
      if not er.Ok then Result := False;
    end;
  WriteUtf8Text(OutFile(OutDir, 'speed_ladder.csv'), csv);
  Log.Add('已导出 speed_ladder.csv');
  Summary := Format('fetch=%dms；extract 1页=%dms / %d页=%dms', [fetchMs[1], exMs[1], maxP, exMs[maxP]]);
end;

function RunScraplingScenario(const ScenarioId, Input1, Input2, OutDir: string;
  Facade: TScraplingFacade; Log: TStrings; out Summary: string): Boolean;
var
  id, u, x: string;
begin
  Result := False; Summary := '';
  id := LowerCase(Trim(ScenarioId));
  u := Trim(Input1); x := Trim(Input2);
  if id = 'jobradar' then Result := RunJobs(u, Facade, Log, OutDir, Summary)
  else if id = 'eventboard' then Result := RunEvents(u, Facade, Log, OutDir, Summary)
  else if id = 'docsoutline' then Result := RunDocsOutline(u, Facade, Log, OutDir, Summary)
  else if id = 'quotecards' then Result := RunQuoteCards(u, x, Facade, Log, OutDir, Summary)
  else if id = 'tagcloud' then Result := RunTagCloud(u, x, Facade, Log, OutDir, Summary)
  else if id = 'bookshelf' then Result := RunBookshelf(u, x, Facade, Log, OutDir, Summary)
  else if id = 'linkatlas' then Result := RunLinkAtlas(u, x, Facade, Log, OutDir, Summary)
  else if id = 'batchpulse' then Result := RunBatchPulse(u, Facade, Log, OutDir, Summary)
  else if id = 'blobvault' then Result := RunBlobVault(u, Facade, Log, OutDir, Summary)
  else if id = 'speedladder' then Result := RunSpeedLadder(u, x, Facade, Log, OutDir, Summary)
  else begin Summary := 'UNKNOWN_SCENARIO: ' + id; Log.Add(Summary); end;
end;

end.