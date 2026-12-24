unit Scrapling.Json;
{ ============================================================================
  Scrapling.Json - the only place in the zScrapling-LF Pascal bridge that touches JSON
  internals (non-mutating lookups, fresh-root parsing, UTF-8 bytes on wire).
  ============================================================================ }
{$IFDEF FPC}
  {$MODE DELPHI}
{$ENDIF FPC}

interface

uses
  SysUtils, Classes,
  Z.Core, Z.PascalStrings, Z.UPascalStrings, Z.Json, Z.UnicodeMixedLib, Z.ListEngine,
  Scrapling.Types;

function SCRAPLINGParseBytes(const buff: TBytes): TZ_JsonObject;
function SCRAPLINGParseText(const s: TPascalString): TZ_JsonObject;
function SCRAPLINGJsonBytes(root: TZ_JsonObject): TBytes;

function SCRAPLINGGetS(root: TZ_JsonObject; const Name: string): TPascalString; overload;
function SCRAPLINGGetS(root: TZ_JsonObject; const Name: string; const Def: TPascalString): TPascalString; overload;
function SCRAPLINGGetF(root: TZ_JsonObject; const Name: string; Def: Double = 0): Double;
function SCRAPLINGGetI(root: TZ_JsonObject; const Name: string; Def: Integer = 0): Integer;
function SCRAPLINGGetI64(root: TZ_JsonObject; const Name: string; Def: Int64 = 0): Int64;
function SCRAPLINGGetB(root: TZ_JsonObject; const Name: string; Def: Boolean = False): Boolean;

function SCRAPLINGObj(root: TZ_JsonObject; const Name: string): TZ_JsonObject;
function SCRAPLINGArr(root: TZ_JsonObject; const Name: string): TZ_JsonArray;
function SCRAPLINGJsonArrayText(arr: TZ_JsonArray): TPascalString;

function SCRAPLINGNewObject: TZ_JsonObject;
procedure SCRAPLINGSetS(root: TZ_JsonObject; const Name: string; const Value: TPascalString); overload;
procedure SCRAPLINGSetS(root: TZ_JsonObject; const Name: string; const Value: string); overload;
procedure SCRAPLINGSetI(root: TZ_JsonObject; const Name: string; Value: Integer);
procedure SCRAPLINGSetB(root: TZ_JsonObject; const Name: string; Value: Boolean);

implementation

function SCRAPLINGParseBytes(const buff: TBytes): TZ_JsonObject;
begin
  Result := nil;
  if Length(buff) = 0 then
    Exit;
  Result := TZ_JsonObject.Create;
  try
    Result.Parae(buff);
    if Result.Count < 0 then
      FreeAndNil(Result);
  except
    FreeAndNil(Result);
  end;
end;

function SCRAPLINGParseText(const s: TPascalString): TZ_JsonObject;
begin
  Result := SCRAPLINGParseBytes(s.Bytes);
end;

function SCRAPLINGJsonBytes(root: TZ_JsonObject): TBytes;
var
  js: TZ_JsonString;
begin
  Result := nil;
  if root = nil then
    Exit;
  js := root.ToJSONString(False);
  Result := js.Bytes;
end;

function SCRAPLINGGetS(root: TZ_JsonObject; const Name: string): TPascalString;
begin
  Result := SCRAPLINGGetS(root, Name, '');
end;

function SCRAPLINGGetS(root: TZ_JsonObject; const Name: string; const Def: TPascalString): TPascalString;
begin
  if (root <> nil) and root.Exists(Name) then
    Result := root.S[Name]
  else
    Result := Def;
end;

function SCRAPLINGGetF(root: TZ_JsonObject; const Name: string; Def: Double): Double;
begin
  if (root <> nil) and root.Exists(Name) then
    Result := root.F[Name]
  else
    Result := Def;
end;

function SCRAPLINGGetI(root: TZ_JsonObject; const Name: string; Def: Integer): Integer;
begin
  if (root <> nil) and root.Exists(Name) then
    Result := root.I[Name]
  else
    Result := Def;
end;

function SCRAPLINGGetI64(root: TZ_JsonObject; const Name: string; Def: Int64): Int64;
begin
  if (root <> nil) and root.Exists(Name) then
    Result := root.L[Name]
  else
    Result := Def;
end;

function SCRAPLINGGetB(root: TZ_JsonObject; const Name: string; Def: Boolean): Boolean;
begin
  if (root <> nil) and root.Exists(Name) then
    Result := root.B[Name]
  else
    Result := Def;
end;

function SCRAPLINGObj(root: TZ_JsonObject; const Name: string): TZ_JsonObject;
begin
  Result := nil;
  if (root = nil) or (not root.Exists(Name)) then
    Exit;
  try
    Result := root.O[Name];
  except
    Result := nil;
  end;
end;

function SCRAPLINGArr(root: TZ_JsonObject; const Name: string): TZ_JsonArray;
begin
  Result := nil;
  if (root = nil) or (not root.Exists(Name)) then
    Exit;
  try
    Result := root.A[Name];
  except
    Result := nil;
  end;
end;

function SCRAPLINGJsonArrayText(arr: TZ_JsonArray): TPascalString;
var
  i: Integer;
  item: TZ_JsonObject;
  s: string;
begin
  Result := '';
  if arr = nil then
    Exit;
  s := '[';
  for i := 0 to arr.Count - 1 do
    begin
      item := arr.O[i];
      if i > 0 then
        s := s + ',';
      if item <> nil then
        s := s + item.ToJSONString(False).Text
      else
        s := s + 'null';
    end;
  s := s + ']';
  Result := TPascalString(s);
end;

function SCRAPLINGNewObject: TZ_JsonObject;
begin
  Result := TZ_JsonObject.Create;
end;

procedure SCRAPLINGSetS(root: TZ_JsonObject; const Name: string; const Value: TPascalString);
begin
  if root <> nil then
    root.S[Name] := Value.Text;
end;

procedure SCRAPLINGSetS(root: TZ_JsonObject; const Name: string; const Value: string);
begin
  if root <> nil then
    root.S[Name] := Value;
end;

procedure SCRAPLINGSetI(root: TZ_JsonObject; const Name: string; Value: Integer);
begin
  if root <> nil then
    root.I[Name] := Value;
end;

procedure SCRAPLINGSetB(root: TZ_JsonObject; const Name: string; Value: Boolean);
begin
  if root <> nil then
    root.B[Name] := Value;
end;

end.