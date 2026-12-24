B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Ficheiros de modelo: os nove incluídos e os que o utilizador importa.
Sub Process_Globals
	Private Const VERSAO_INCLUIDOS As String = "1"
End Sub

'Na primeira vez, copia os modelos incluídos para a pasta de dados.
Public Sub InstalarIncluidos
	If BaseDados.LerDefinicao("modelos_incluidos", "0") = VERSAO_INCLUIDOS Then Return
	Dim lista As List
	lista.Initialize
	lista.Add(Array As String("cracha_participante.html", "Crachá de participante", "Crachá"))
	lista.Add(Array As String("certificado_formacao.html", "Certificado de formação", "Certificado"))
	lista.Add(Array As String("convite_cerimonia.html", "Convite de cerimónia", "Convite"))
	lista.Add(Array As String("comunicado.docx", "Comunicado", "Carta"))
	lista.Add(Array As String("declaracao_presenca.docx", "Declaração de presença", "Declaração"))
	lista.Add(Array As String("carta_convite.docx", "Carta-convite", "Carta"))
	lista.Add(Array As String("mencao_honrosa.pptx", "Menção honrosa", "Certificado"))
	lista.Add(Array As String("certificado_orador.pptx", "Certificado de orador", "Certificado"))
	lista.Add(Array As String("certificado_participacao.pptx", "Certificado de participação", "Certificado"))
	For i = 0 To lista.Size - 1
		Dim linha() As String = lista.Get(i)
		File.Copy(File.DirAssets, linha(0), PastaModelos, linha(0))
		BaseDados.InserirModelo(linha(1), FormatoDe(linha(0)), linha(2), linha(0), True)
	Next
	BaseDados.GuardarDefinicao("modelos_incluidos", VERSAO_INCLUIDOS)
End Sub

Public Sub PastaModelos As String
	File.MakeDir(BaseDados.PastaDados, "Modelos")
	Return File.Combine(BaseDados.PastaDados, "Modelos")
End Sub

'PPTX, DOCX, HTML, XLSX, ou texto vazio se o tipo não for aceite.
Public Sub FormatoDe (Ficheiro As String) As String
	Dim formato As String = ""
	Dim nome As String = Ficheiro.ToLowerCase
	If nome.EndsWith(".pptx") Then
		formato = "PPTX"
	Else If nome.EndsWith(".docx") Then
		formato = "DOCX"
	Else If nome.EndsWith(".html") Or nome.EndsWith(".htm") Then
		formato = "HTML"
	Else If nome.EndsWith(".xlsx") Then
		formato = "XLSX"
	End If
	Return formato
End Sub

'Copia o ficheiro para a biblioteca e devolve o id do novo modelo.
Public Sub ImportarModelo (Pasta As String, Ficheiro As String) As Int
	Dim ponto As Int = Ficheiro.LastIndexOf(".")
	Dim base As String = Ficheiro.SubString2(0, ponto)
	Dim extensao As String = Ficheiro.SubString(ponto)
	Dim destino As String = Ficheiro
	Dim n As Int = 2
	Do While File.Exists(PastaModelos, destino)
		destino = base & " (" & n & ")" & extensao
		n = n + 1
	Loop
	File.Copy(Pasta, Ficheiro, PastaModelos, destino)
	Dim nome As String = destino.SubString2(0, destino.LastIndexOf(".")).Replace("_", " ")
	Return BaseDados.InserirModelo(nome, FormatoDe(destino), "Meu modelo", destino, False)
End Sub

'Nome por extenso de um marcador que vem das Definições; vazio se não for um deles.
Public Sub NomeDefinicao (Marcador As String) As String
	Dim nome As String = ""
	Select Marcador
		Case "instituicao"
			nome = "Instituição"
		Case "departamento"
			nome = "Departamento"
		Case "endereco"
			nome = "Endereço e contactos"
		Case "local_emissao"
			nome = "Cidade"
		Case "responsavel"
			nome = "Responsável"
		Case "cargo"
			nome = "Cargo do responsável"
	End Select
	Return nome
End Sub

Public Sub PrefixoNumero As String
	Return BaseDados.LerDefinicao("numero_prefixo", DateTime.GetYear(DateTime.Now) & "-")
End Sub

Public Sub ProximoNumero As Int
	Dim n As Int = 1
	Dim texto As String = BaseDados.LerDefinicao("numero_proximo", "1")
	If IsNumber(texto) Then n = Max(1, texto)
	Return n
End Sub

'Por exemplo: 2026-012
Public Sub FormatarNumero (Numero As Int) As String
	Dim texto As String = Numero
	Do While texto.Length < 3
		texto = "0" & texto
	Loop
	Return PrefixoNumero & texto
End Sub

Public Sub PastaDocumentos As String
	Dim pasta As String = BaseDados.LerDefinicao("pasta_documentos", "")
	If pasta = "" Then
		File.MakeDir(BaseDados.PastaDados, "Documentos")
		pasta = File.Combine(BaseDados.PastaDados, "Documentos")
	End If
	Return pasta
End Sub

Public Sub Plural (Numero As Int, Um As String, Varios As String) As String
	If Numero = 1 Then Return "1 " & Um
	Return Numero & " " & Varios
End Sub
