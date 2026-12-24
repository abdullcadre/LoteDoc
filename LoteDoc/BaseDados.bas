B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Acesso ao SQLite. Só este módulo fala com a base de dados.
Sub Process_Globals
	Private bd As SQL
	Private Aberta As Boolean
	Private Pasta As String
	Private Const NOME_BD As String = "lotedoc.db"
	Private Const VERSAO_ESQUEMA As Int = 2
End Sub

Public Sub Abrir
	If Aberta Then Return
	Pasta = EscolherPasta
	#If B4J
	bd.InitializeSQLite(Pasta, NOME_BD, True)
	#Else
	bd.Initialize(Pasta, NOME_BD, True)
	#End If
	Aberta = True
	ActualizarEsquema
End Sub

'No PC, os dados ficam ao lado do programa (versão portátil).
'Se a pasta não permitir escrita, usa a pasta de dados do utilizador.
Private Sub EscolherPasta As String
	Dim p As String
	#If B4J
	Try
		File.MakeDir(File.DirApp, "Dados")
		p = File.Combine(File.DirApp, "Dados")
		File.WriteString(p, "teste.tmp", "ok")
		File.Delete(p, "teste.tmp")
	Catch
		Log(LastException)
		p = File.DirData("LoteDoc")
	End Try
	#Else
	p = File.DirInternal
	#End If
	Return p
End Sub

'Cada versão do esquema tem o seu bloco. Nunca alterar um bloco já publicado: acrescentar outro.
Private Sub ActualizarEsquema
	Dim actual As Int = Contar("PRAGMA user_version")
	If actual >= VERSAO_ESQUEMA Then Return
	If actual < 1 Then CriarEsquema1
	If actual < 2 Then CriarEsquema2
	bd.ExecNonQuery("PRAGMA user_version = " & VERSAO_ESQUEMA)
End Sub

Private Sub CriarEsquema1
	bd.ExecNonQuery($"CREATE TABLE IF NOT EXISTS modelos (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		nome TEXT NOT NULL,
		formato TEXT NOT NULL,
		categoria TEXT NOT NULL,
		ficheiro TEXT NOT NULL,
		incluido INTEGER NOT NULL DEFAULT 0,
		favorito INTEGER NOT NULL DEFAULT 0,
		criado_em INTEGER NOT NULL,
		apagado_em INTEGER)"$)
	'estado: rascunho, gerado ou guardado
	bd.ExecNonQuery($"CREATE TABLE IF NOT EXISTS lotes (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		nome TEXT NOT NULL,
		estado TEXT NOT NULL DEFAULT 'rascunho',
		passo INTEGER NOT NULL DEFAULT 1,
		modelo_id INTEGER,
		modelo_ficheiro TEXT,
		opcoes TEXT,
		criado_em INTEGER NOT NULL,
		alterado_em INTEGER NOT NULL,
		apagado_em INTEGER)"$)
	'dados: os valores da linha do Excel, em JSON
	bd.ExecNonQuery($"CREATE TABLE IF NOT EXISTS participantes (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		lote_id INTEGER NOT NULL,
		ordem INTEGER NOT NULL,
		seleccionado INTEGER NOT NULL DEFAULT 1,
		numero TEXT,
		dados TEXT NOT NULL)"$)
	bd.ExecNonQuery("CREATE INDEX IF NOT EXISTS ix_participantes_lote ON participantes (lote_id, ordem)")
	bd.ExecNonQuery("CREATE TABLE IF NOT EXISTS definicoes (chave TEXT PRIMARY KEY, valor TEXT)")
End Sub

Private Sub CriarEsquema2
	'Pasta onde ficaram os documentos e quantos foram criados
	bd.ExecNonQuery("ALTER TABLE lotes ADD COLUMN pasta TEXT")
	bd.ExecNonQuery("ALTER TABLE lotes ADD COLUMN total INTEGER NOT NULL DEFAULT 0")
End Sub

Private Sub Contar (Consulta As String) As Int
	Dim r As String = bd.ExecQuerySingleResult(Consulta)
	Return r
End Sub

Public Sub TotalModelos As Int
	Return Contar("SELECT COUNT(*) FROM modelos WHERE apagado_em IS NULL")
End Sub

Public Sub TotalRascunhos As Int
	Return Contar("SELECT COUNT(*) FROM lotes WHERE apagado_em IS NULL AND estado = 'rascunho'")
End Sub

Public Sub TotalHistorico As Int
	Return Contar("SELECT COUNT(*) FROM lotes WHERE apagado_em IS NULL AND estado <> 'rascunho'")
End Sub

Public Sub TotalReciclagem As Int
	Return Contar("SELECT (SELECT COUNT(*) FROM lotes WHERE apagado_em IS NOT NULL) + (SELECT COUNT(*) FROM modelos WHERE apagado_em IS NOT NULL)")
End Sub

Public Sub CaminhoFicheiro As String
	Return File.Combine(Pasta, NOME_BD)
End Sub

Public Sub PastaDados As String
	Return Pasta
End Sub

#Region Definições
Public Sub LerDefinicao (Chave As String, Omissao As String) As String
	Dim r As String = Omissao
	Dim rs As ResultSet = bd.ExecQuery2("SELECT valor FROM definicoes WHERE chave = ?", Array As String(Chave))
	If rs.NextRow Then r = rs.GetString("valor")
	rs.Close
	Return r
End Sub

Public Sub GuardarDefinicao (Chave As String, Valor As String)
	bd.ExecNonQuery2("INSERT OR REPLACE INTO definicoes (chave, valor) VALUES (?, ?)", Array(Chave, Valor))
End Sub
#End Region

#Region Modelos
Public Sub InserirModelo (Nome As String, Formato As String, Categoria As String, Ficheiro As String, Incluido As Boolean) As Int
	Dim valorIncluido As Int = 0
	If Incluido Then valorIncluido = 1
	bd.ExecNonQuery2("INSERT INTO modelos (nome, formato, categoria, ficheiro, incluido, criado_em) VALUES (?, ?, ?, ?, ?, ?)", _
		Array(Nome, Formato, Categoria, Ficheiro, valorIncluido, DateTime.Now))
	Return Contar("SELECT MAX(id) FROM modelos")
End Sub

'Lista de Map: id, nome, formato, categoria, ficheiro, incluido e favorito.
Public Sub ListarModelos (Limite As Int) As List
	Dim lista As List
	lista.Initialize
	Dim rs As ResultSet = bd.ExecQuery("SELECT * FROM modelos WHERE apagado_em IS NULL ORDER BY favorito DESC, incluido, id DESC LIMIT " & Limite)
	Do While rs.NextRow
		lista.Add(LerModelo(rs))
	Loop
	rs.Close
	Return lista
End Sub

'Devolve um Map não inicializado se o modelo não existir.
Public Sub ObterModelo (Id As Int) As Map
	Dim m As Map
	Dim rs As ResultSet = bd.ExecQuery("SELECT * FROM modelos WHERE apagado_em IS NULL AND id = " & Id)
	If rs.NextRow Then m = LerModelo(rs)
	rs.Close
	Return m
End Sub

Private Sub LerModelo (rs As ResultSet) As Map
	Dim m As Map
	m.Initialize
	m.Put("id", rs.GetInt("id"))
	m.Put("nome", rs.GetString("nome"))
	m.Put("formato", rs.GetString("formato"))
	m.Put("categoria", rs.GetString("categoria"))
	m.Put("ficheiro", rs.GetString("ficheiro"))
	m.Put("incluido", rs.GetInt("incluido"))
	m.Put("favorito", rs.GetInt("favorito"))
	Return m
End Sub

Public Sub AlternarFavorito (Id As Int)
	bd.ExecNonQuery("UPDATE modelos SET favorito = 1 - favorito WHERE id = " & Id)
End Sub

'Vai para a Reciclagem; o ficheiro só é apagado quando se esvaziar.
Public Sub ApagarModelo (Id As Int)
	bd.ExecNonQuery2("UPDATE modelos SET apagado_em = ? WHERE id = ?", Array(DateTime.Now, Id))
End Sub
#End Region

#Region Lotes
'Pessoas: lista de Map com numero (String) e dados (JSON).
Public Sub InserirLote (Nome As String, ModeloId As Int, ModeloFicheiro As String, PastaDocumentos As String, Pessoas As List)
	bd.BeginTransaction
	Try
		bd.ExecNonQuery2("INSERT INTO lotes (nome, estado, passo, modelo_id, modelo_ficheiro, pasta, total, criado_em, alterado_em) VALUES (?, 'gerado', 3, ?, ?, ?, ?, ?, ?)", _
			Array(Nome, ModeloId, ModeloFicheiro, PastaDocumentos, Pessoas.Size, DateTime.Now, DateTime.Now))
		Dim id As Int = Contar("SELECT MAX(id) FROM lotes")
		For i = 0 To Pessoas.Size - 1
			Dim p As Map = Pessoas.Get(i)
			bd.ExecNonQuery2("INSERT INTO participantes (lote_id, ordem, numero, dados) VALUES (?, ?, ?, ?)", Array(id, i, p.Get("numero"), p.Get("dados")))
		Next
		bd.TransactionSuccessful
	Catch
		Log(LastException)
		#If B4J
		bd.Rollback
		#End If
	End Try
	#If B4A
	bd.EndTransaction
	#End If
End Sub

'Lista de Map: id, nome, ficheiro, pasta, total e criado_em.
Public Sub ListarLotes As List
	Dim lista As List
	lista.Initialize
	Dim rs As ResultSet = bd.ExecQuery("SELECT * FROM lotes WHERE apagado_em IS NULL AND estado <> 'rascunho' ORDER BY id DESC LIMIT 200")
	Do While rs.NextRow
		Dim m As Map
		m.Initialize
		m.Put("id", rs.GetInt("id"))
		m.Put("nome", rs.GetString("nome"))
		m.Put("ficheiro", rs.GetString("modelo_ficheiro"))
		m.Put("pasta", rs.GetString("pasta"))
		m.Put("total", rs.GetInt("total"))
		m.Put("criado_em", rs.GetLong("criado_em"))
		lista.Add(m)
	Loop
	rs.Close
	Return lista
End Sub

'Vai para a Reciclagem; os documentos criados não são apagados.
Public Sub ApagarLote (Id As Int)
	bd.ExecNonQuery2("UPDATE lotes SET apagado_em = ? WHERE id = ?", Array(DateTime.Now, Id))
End Sub
#End Region
