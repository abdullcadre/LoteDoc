B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'O lote em preparação: modelo, participantes, marcadores e geração dos documentos.
Sub Class_Globals
	Private mMotor As Motor
	Public Modelo As Map
	Public ExcelFicheiro As String
	Public Titulos As List
	Public Pessoas As List
	Public Marcadores As List
	Public Erro As String
	Private Fontes As Map
	Private Escolhidas As List
	Private Feitas As List
	Private NomesUsados As Map
	Private PastaActual As String
	Private NumeroActual As Int
End Sub

Public Sub Initialize
	mMotor.Initialize
	Titulos.Initialize
	Pessoas.Initialize
	Marcadores.Initialize
	Fontes.Initialize
End Sub

#Region Modelo e Excel
Public Sub TemModelo As Boolean
	Return Modelo.IsInitialized
End Sub

Public Sub DefinirModelo (Novo As Map)
	Erro = ""
	Modelo = Novo
	Marcadores.Clear
	Try
		Marcadores.AddAll(mMotor.LerMarcadores(CaminhoModelo, Modelo.Get("formato")))
	Catch
		Log(LastException)
		RetirarModelo
		Erro = "Não foi possível ler o modelo. Abra-o no programa de origem e grave-o de novo."
	End Try
	EscolherSemProblemas
End Sub

Public Sub RetirarModelo
	Dim vazio As Map
	Modelo = vazio
	Marcadores.Clear
End Sub

Private Sub CaminhoModelo As String
	Return File.Combine(Biblioteca.PastaModelos, Modelo.Get("ficheiro"))
End Sub

Public Sub DefinirExcel (Pasta As String, Ficheiro As String)
	Erro = ""
	Dim linhas As List
	linhas.Initialize
	Try
		linhas.AddAll(mMotor.LerExcel(File.Combine(Pasta, Ficheiro)))
	Catch
		Log(LastException)
		Erro = "Não foi possível ler o Excel. Feche-o no Excel e confirme que é um ficheiro .xlsx sem palavra-passe."
		Return
	End Try
	If linhas.Size < 2 Then
		Erro = "O Excel não tem participantes. A primeira linha é para os títulos e as seguintes para as pessoas."
		Return
	End If
	ExcelFicheiro = Ficheiro
	Titulos.Clear
	Pessoas.Clear
	Dim cabecalho() As String = linhas.Get(0)
	Dim nomes As List
	nomes.Initialize
	For c = 0 To cabecalho.Length - 1
		Dim titulo As String = mMotor.Normalizar(cabecalho(c))
		If titulo <> "" And Titulos.IndexOf(titulo) = -1 Then
			Titulos.Add(titulo)
			nomes.Add(titulo)
		Else
			nomes.Add("")
		End If
	Next
	For i = 1 To linhas.Size - 1
		Dim linha() As String = linhas.Get(i)
		Dim dados As Map
		dados.Initialize
		For c = 0 To linha.Length - 1
			Dim nome As String = nomes.Get(c)
			If nome <> "" Then dados.Put(nome, linha(c))
		Next
		Dim pessoa As Map
		pessoa.Initialize
		pessoa.Put("dados", dados)
		pessoa.Put("escolhida", True)
		Pessoas.Add(pessoa)
	Next
	EscolherSemProblemas
End Sub
#End Region

#Region Verificação
'De onde vem cada marcador: excel, definicoes, automatico, definir (falta nas Definições) ou falta.
Public Sub Recalcular
	Fontes.Clear
	For i = 0 To Marcadores.Size - 1
		Dim nome As String = Marcadores.Get(i)
		Dim fonte As String = "falta"
		If Titulos.IndexOf(nome) >= 0 Then
			fonte = "excel"
		Else If nome = "numero" Or nome = "data_emissao" Then
			fonte = "automatico"
		Else If Biblioteca.NomeDefinicao(nome) <> "" Then
			fonte = "definicoes"
			If BaseDados.LerDefinicao(nome, "") = "" Then fonte = "definir"
		End If
		Fontes.Put(nome, fonte)
	Next
End Sub

Public Sub FonteDe (Marcador As String) As String
	Return Fontes.GetDefault(Marcador, "falta")
End Sub

Private Sub EscolherSemProblemas
	Recalcular
	For i = 0 To Pessoas.Size - 1
		Dim p As Map = Pessoas.Get(i)
		p.Put("escolhida", ProblemaDe(i) = "")
	Next
End Sub

'Texto vazio se os dados de que o modelo precisa estão todos preenchidos.
Public Sub ProblemaDe (Indice As Int) As String
	Dim p As Map = Pessoas.Get(Indice)
	Dim dados As Map = p.Get("dados")
	Dim problema As String = ""
	For i = 0 To Marcadores.Size - 1
		Dim nome As String = Marcadores.Get(i)
		If FonteDe(nome) = "excel" And problema = "" Then
			Dim valor As String = dados.Get(nome)
			If valor = "" Then problema = "Falta " & nome
		End If
	Next
	Return problema
End Sub

Public Sub EstaEscolhida (Indice As Int) As Boolean
	Dim p As Map = Pessoas.Get(Indice)
	Return p.Get("escolhida")
End Sub

Public Sub Escolher (Indice As Int, Sim As Boolean)
	Dim p As Map = Pessoas.Get(Indice)
	p.Put("escolhida", Sim)
End Sub

Public Sub TotalEscolhidas As Int
	Dim n As Int = 0
	For i = 0 To Pessoas.Size - 1
		If EstaEscolhida(i) Then n = n + 1
	Next
	Return n
End Sub

'Explica porque ainda não se pode gerar. Texto vazio quando está tudo pronto.
Public Sub Impedimento As String
	If TemModelo = False Then Return "Escolha um modelo."
	If Pessoas.Size = 0 Then Return "Escolha o Excel com os participantes."
	For i = 0 To Marcadores.Size - 1
		Dim nome As String = Marcadores.Get(i)
		If FonteDe(nome) = "falta" Then Return "O Excel não tem a coluna " & nome & "."
		If FonteDe(nome) = "definir" Then Return "Preencha o campo " & Biblioteca.NomeDefinicao(nome) & " nas Definições."
	Next
	If TotalEscolhidas = 0 Then Return "Marque pelo menos um participante."
	For i = 0 To Pessoas.Size - 1
		If EstaEscolhida(i) And ProblemaDe(i) <> "" Then Return "Há participantes marcados com dados em falta. Corrija no Excel ou desmarque."
	Next
	Return ""
End Sub
#End Region

#Region Geração
Public Sub NomeDoLote As String
	Dim nome As String = ""
	If Pessoas.Size > 0 Then
		Dim p As Map = Pessoas.Get(0)
		Dim dados As Map = p.Get("dados")
		nome = dados.GetDefault("evento", "")
	End If
	If nome = "" Then nome = Modelo.Get("nome")
	Return nome
End Sub

'Prepara a pasta e o modelo. Depois, chamar GerarUm para cada posição de 0 a TotalAGerar - 1.
Public Sub ComecarGeracao
	Erro = ""
	Escolhidas.Initialize
	Feitas.Initialize
	NomesUsados.Initialize
	For i = 0 To Pessoas.Size - 1
		If EstaEscolhida(i) Then Escolhidas.Add(Pessoas.Get(i))
	Next
	Dim base As String = Biblioteca.PastaDocumentos
	DateTime.DateFormat = "yyyy-MM-dd HH.mm.ss"
	Dim nome As String = mMotor.NomeSeguro(NomeDoLote).Replace("_", " ") & " " & DateTime.Date(DateTime.Now)
	DateTime.DateFormat = "dd/MM/yyyy"
	File.MakeDir(base, nome)
	PastaActual = File.Combine(base, nome)
	NumeroActual = Biblioteca.ProximoNumero
	mMotor.CarregarModelo(CaminhoModelo, Modelo.Get("formato"))
End Sub

Public Sub TotalAGerar As Int
	Return Escolhidas.Size
End Sub

Public Sub PastaGerada As String
	Return PastaActual
End Sub

Public Sub GerarUm (Indice As Int)
	Dim p As Map = Escolhidas.Get(Indice)
	Dim dados As Map = p.Get("dados")
	Dim valores As Map
	valores.Initialize
	Dim numero As String = ""
	For i = 0 To Marcadores.Size - 1
		Dim nome As String = Marcadores.Get(i)
		Select FonteDe(nome)
			Case "excel"
				valores.Put(nome, dados.Get(nome))
			Case "definicoes"
				valores.Put(nome, BaseDados.LerDefinicao(nome, ""))
			Case "automatico"
				If nome = "numero" Then
					numero = Biblioteca.FormatarNumero(NumeroActual)
					NumeroActual = NumeroActual + 1
					valores.Put(nome, numero)
				Else
					valores.Put(nome, mMotor.DataPorExtenso(DateTime.Now))
				End If
		End Select
	Next
	Dim ficheiroModelo As String = Modelo.Get("ficheiro")
	Dim extensao As String = ficheiroModelo.SubString(ficheiroModelo.LastIndexOf("."))
	mMotor.Preencher(valores, File.Combine(PastaActual, NomeFicheiro(dados, Indice) & extensao))
	Dim feita As Map
	feita.Initialize
	feita.Put("numero", numero)
	feita.Put("dados", mMotor.ParaJson(valores))
	Feitas.Add(feita)
End Sub

'Nome_Curso; se já existir um igual no lote, acrescenta _2, _3...
Private Sub NomeFicheiro (Dados As Map, Indice As Int) As String
	Dim texto As String = Dados.GetDefault("nome", "")
	If texto = "" Then texto = Dados.GetDefault(Titulos.Get(0), "")
	Dim curso As String = Dados.GetDefault("curso", "")
	If curso <> "" Then texto = texto & " " & curso
	Dim base As String = mMotor.NomeSeguro(texto)
	If base = "" Then base = "documento_" & (Indice + 1)
	Dim nome As String = base
	Dim n As Int = 2
	Do While NomesUsados.ContainsKey(nome.ToLowerCase)
		nome = base & "_" & n
		n = n + 1
	Loop
	NomesUsados.Put(nome.ToLowerCase, True)
	Return nome
End Sub

Public Sub TerminarGeracao
	If FonteDe("numero") = "automatico" Then BaseDados.GuardarDefinicao("numero_proximo", NumeroActual)
	BaseDados.InserirLote(NomeDoLote, Modelo.Get("id"), Modelo.Get("ficheiro"), PastaActual, Feitas)
End Sub
#End Region
