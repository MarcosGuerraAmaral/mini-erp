unit uConexao;

{$mode delphi}{$H+}

interface

uses
  SysUtils, SQLDB, SQLite3Conn, SQLite3Dyn, Grids;

var
  Conexao: TSQLite3Connection;
  Transacao: TSQLTransaction;

procedure Conectar;
procedure Executar(const SQL: string);
function Consultar(const SQL: string): TSQLQuery;
function Valor(const SQL: string): string;
procedure PreencherGrade(Grade: TStringGrid; const SQL: string);
procedure AjustarColunas(Grade: TStringGrid);

implementation

uses
  uConfig, uBanco_Estrutura;

procedure Conectar;
var
  Novo: Boolean;
begin
  if Conexao <> nil then
    Exit;
  {$IFDEF WINDOWS}
  SQLiteDefaultLibrary := 'sqlite3.dll';
  {$ELSE}
  SQLiteDefaultLibrary := '/usr/lib/libsqlite3.dylib';
  {$ENDIF}
  Conexao := TSQLite3Connection.Create(nil);
  Transacao := TSQLTransaction.Create(nil);
  Conexao.DatabaseName := PastaDados + 'erp.db';
  Conexao.Transaction := Transacao;
  Novo := not FileExists(Conexao.DatabaseName);
  Conexao.Open;
  if Novo then
    CriarBanco;
end;

procedure Executar(const SQL: string);
begin
  Conexao.ExecuteDirect(SQL);
  Transacao.CommitRetaining;
end;

function Consultar(const SQL: string): TSQLQuery;
begin
  Result := TSQLQuery.Create(nil);
  Result.Database := Conexao;
  Result.Transaction := Transacao;
  Result.SQL.Text := SQL;
  Result.Open;
end;

function Valor(const SQL: string): string;
var q: TSQLQuery;
begin
  q := Consultar(SQL);
  Result := q.Fields[0].AsString;
  q.Free;
end;

procedure AjustarColunas(Grade: TStringGrid);
var
  i, Soma, Livre: Integer;

  function Peso(const Titulo: string): Integer;
  begin
    if (Titulo = 'Cliente') or (Titulo = 'Nome') or (Titulo = 'Produto') or (Titulo = 'Fornecedor') then
      Result := 3
    else if Titulo = 'Código de barras' then
      Result := 2
    else
      Result := 1;
  end;

begin
  Soma := 0;
  for i := 0 to Grade.ColCount - 1 do
    Inc(Soma, Peso(Grade.Cells[i, 0]));
  Livre := Grade.ClientWidth - 18;
  for i := 0 to Grade.ColCount - 1 do
    Grade.ColWidths[i] := Livre * Peso(Grade.Cells[i, 0]) div Soma;
end;

procedure PreencherGrade(Grade: TStringGrid; const SQL: string);
var
  q: TSQLQuery;
  i, Linha: Integer;
  Titulo: string;
begin
  q := Consultar(SQL);
  try
    Grade.RowCount := 1;
    Grade.ColCount := q.FieldCount;
    for i := 0 to q.FieldCount - 1 do
      Grade.Cells[i, 0] := q.Fields[i].FieldName;
    Linha := 1;
    while not q.EOF do
    begin
      Grade.RowCount := Linha + 1;
      for i := 0 to q.FieldCount - 1 do
      begin
        Titulo := q.Fields[i].FieldName;
        if (Titulo = 'Preco') or (Titulo = 'Valor') or (Titulo = 'Limite') or (Titulo = 'Total') or
          (Titulo = 'Custo') or (Titulo = 'Receita') or (Titulo = 'Comissao') or (Titulo = 'Salario') or (Titulo = 'Taxa paga') then
          Grade.Cells[i, Linha] := FormatFloat('0.00', q.Fields[i].AsFloat)
        else
          Grade.Cells[i, Linha] := q.Fields[i].AsString;
      end;
      Inc(Linha);
      q.Next;
    end;
    if Grade.RowCount > 1 then
      Grade.FixedRows := 1;
    AjustarColunas(Grade);
  finally
    q.Free;
  end;
end;

end.
