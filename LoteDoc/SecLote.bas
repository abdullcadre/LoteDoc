B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Secção Lote actual: ficheiros, marcadores, participantes e o botão de gerar.
Sub Class_Globals
	Private xui As XUI
	Private kit As UIKit
	Private pagina As B4XMainPage
	Private dadosLote As Lote
	Private pnlAccao As B4XView
	Private lblParticipantes As B4XView
	Private Linhas As List
	Private AGerar As Boolean
	Private Actual As Int
	Private UltimaPasta As String
	Private UltimoTotal As Int
	Private Const MAX_LINHAS As Int = 300
End Sub

Public Sub Initialize (mKit As UIKit, mPagina As B4XMainPage, mLote As Lote)
	kit = mKit
	pagina = mPagina
	dadosLote = mLote
End Sub

'Esquece o resultado anterior quando se troca de modelo ou de Excel.
Public Sub Limpar
	UltimaPasta = ""
End Sub

Public Sub EstaAGerar As Boolean
	Return AGerar
End Sub

Public Sub Mostrar (Painel As B4XView, Largura As Int, Altura As Int)
	dadosLote.Recalcular
	Dim margem As Int = pagina.MargemConteudo
	Dim util As Int = Min(1100dip, Largura - 2 * margem)
	Dim interior As B4XView = xui.CreatePanel("")
	interior.Color = Tema.TRANSPARENTE

	Dim topo As Int = 4dip
	If util >= 700dip Then
		Dim metade As Int = (util - 16dip) / 2
		DesenharEscolha(interior, "modelo", margem, topo, metade)
		DesenharEscolha(interior, "excel", margem + metade + 16dip, topo, metade)
		topo = topo + 98dip
	Else
		DesenharEscolha(interior, "modelo", margem, topo, util)
		DesenharEscolha(interior, "excel", margem, topo + 94dip, util)
		topo = topo + 192dip
	End If
	If dadosLote.Marcadores.Size > 0 Then topo = DesenharMarcadores(interior, margem, topo, util)
	If dadosLote.Pessoas.Size > 0 Then topo = DesenharPessoas(interior, margem, topo, util)
	Painel.AddView(kit.CriarDeslizante(interior, Largura, topo + 8dip), 0, 0, Largura, Altura - 84dip)

	pnlAccao = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 20dip)
	Painel.AddView(pnlAccao, margem, Altura - 80dip, util, 66dip)
	ActualizarAccao
End Sub

Private Sub DesenharEscolha (Interior As B4XView, Tipo As String, Esquerda As Int, Topo As Int, Largura As Int)
	Dim titulo As String = "Modelo"
	Dim nome As String = pagina.NomeModeloEscolhido
	Dim formato As String = pagina.FormatoModeloEscolhido
	If Tipo = "excel" Then
		titulo = "Participantes"
		nome = dadosLote.ExcelFicheiro
		formato = "XLSX"
	End If
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 20dip)
	Interior.AddView(c, Esquerda, Topo, Largura, 82dip)
	Dim accao As String = "Trocar"
	If nome = "" Then
		nome = "Nenhum ficheiro escolhido"
		accao = "Escolher"
		c.AddView(kit.CriarIcone(Tema.IC_CARREGAR, Tema.LINHA_PRIMARIA, 28dip), 22dip, 27dip, 28dip, 28dip)
	Else
		c.AddView(kit.CriarIconeFormato(formato, 46dip), 14dip, 18dip, 46dip, 46dip)
	End If
	c.AddView(kit.CriarLabel(titulo, 12, Tema.COR_TEXTO_SUAVE, False, "BOTTOM", "LEFT"), 74dip, 12dip, Largura - 200dip, 22dip)
	c.AddView(kit.CriarLabel(nome, 15, Tema.COR_TEXTO, True, "TOP", "LEFT"), 74dip, 36dip, Largura - 200dip, 40dip)
	c.AddView(kit.CriarBotao(pagina, "Escolher_Ficheiro", Tipo, accao, -1, "suave", 100dip, 40dip), Largura - 116dip, 21dip, 100dip, 40dip)
End Sub

Private Sub DesenharMarcadores (Interior As B4XView, Esquerda As Int, Topo As Int, Largura As Int) As Int
	Dim total As Int = dadosLote.Marcadores.Size
	Dim colunas As Int = Max(1, Floor(Largura / 300dip))
	Dim linhasGrelha As Int = Ceil(total / colunas)
	Dim altura As Int = 64dip + linhasGrelha * 32dip
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 20dip)
	Interior.AddView(c, Esquerda, Topo, Largura, altura)
	c.AddView(kit.CriarLabel("Dados que o modelo pede", 16, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 20dip, 12dip, Largura - 40dip, 30dip)
	Dim l As Int = (Largura - 40dip) / colunas
	For i = 0 To total - 1
		Dim nome As String = dadosLote.Marcadores.Get(i)
		Dim origem As String = ""
		Dim cor As Int = Tema.COR_TEXTO_SUAVE
		Dim icone As Int = Tema.IC_CERTO
		Dim linhaIcone As Int = Tema.LINHA_PRIMARIA
		Select dadosLote.FonteDe(nome)
			Case "excel"
				origem = "Excel"
			Case "definicoes"
				origem = "Definições"
			Case "automatico"
				origem = "Automático"
			Case "definir"
				origem = "Preencher nas Definições"
				cor = Tema.COR_ALERTA
				icone = Tema.IC_ALERTA
				linhaIcone = Tema.LINHA_ESCURA
			Case Else
				origem = "Falta no Excel"
				cor = Tema.COR_PERIGO
				icone = Tema.IC_ALERTA
				linhaIcone = Tema.LINHA_ESCURA
		End Select
		If dadosLote.Pessoas.Size = 0 And origem = "Falta no Excel" Then
			origem = "À espera do Excel"
			cor = Tema.COR_TEXTO_SUAVE
			icone = Tema.IC_MAXIMIZAR
		End If
		Dim x As Int = 20dip + (i Mod colunas) * l
		Dim y As Int = 48dip + Floor(i / colunas) * 32dip
		c.AddView(kit.CriarIcone(icone, linhaIcone, 16dip), x, y + 6dip, 16dip, 16dip)
		c.AddView(kit.CriarLabel(nome, 13, Tema.COR_TEXTO, True, "CENTER", "LEFT"), x + 24dip, y, 112dip, 28dip)
		c.AddView(kit.CriarLabel(origem, 13, cor, False, "CENTER", "LEFT"), x + 136dip, y, l - 142dip, 28dip)
	Next
	Return Topo + altura + 16dip
End Sub

Private Sub DesenharPessoas (Interior As B4XView, Esquerda As Int, Topo As Int, Largura As Int) As Int
	Dim total As Int = dadosLote.Pessoas.Size
	Dim visiveis As Int = Min(MAX_LINHAS, total)
	Dim altura As Int = 72dip + visiveis * 44dip
	If total > visiveis Then altura = altura + 36dip
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 20dip)
	Interior.AddView(c, Esquerda, Topo, Largura, altura)
	lblParticipantes = kit.CriarLabel("", 16, Tema.COR_TEXTO, True, "CENTER", "LEFT")
	c.AddView(lblParticipantes, 20dip, 14dip, Largura - 240dip, 36dip)
	c.AddView(kit.CriarBotao(Me, "Marcar_Todos", True, "Todos", -1, "suave", 88dip, 36dip), Largura - 208dip, 14dip, 88dip, 36dip)
	c.AddView(kit.CriarBotao(Me, "Marcar_Todos", False, "Nenhum", -1, "suave", 96dip, 36dip), Largura - 112dip, 14dip, 96dip, 36dip)

	'Mostra o nome e mais uma coluna: o curso, se houver, ou a segunda do Excel
	Dim primeira As String = dadosLote.Titulos.Get(0)
	If dadosLote.Titulos.IndexOf("nome") >= 0 Then primeira = "nome"
	Dim segunda As String = ""
	If dadosLote.Titulos.IndexOf("curso") >= 0 Then
		segunda = "curso"
	Else If dadosLote.Titulos.Size > 1 Then
		segunda = dadosLote.Titulos.Get(1)
	End If

	Linhas.Initialize
	For i = 0 To visiveis - 1
		Dim p As Map = dadosLote.Pessoas.Get(i)
		Dim dados As Map = p.Get("dados")
		Dim linha As B4XView = kit.CriarClicavel(Me, "Alternar_Pessoa", i, Tema.COR_CARTAO, Tema.COR_AGUA, 10dip)
		c.AddView(linha, 10dip, 60dip + i * 44dip, Largura - 20dip, 42dip)
		Dim marcado As B4XView = kit.CriarIcone(Tema.IC_MARCADO, Tema.LINHA_PRIMARIA, 20dip)
		Dim vazio As B4XView = kit.CriarIcone(Tema.IC_MAXIMIZAR, Tema.LINHA_ESCURA, 20dip)
		linha.AddView(marcado, 12dip, 11dip, 20dip, 20dip)
		linha.AddView(vazio, 12dip, 11dip, 20dip, 20dip)
		Dim meio As Int = (Largura - 220dip) * 0.55
		Dim resto As Int = Largura - 220dip - meio
		linha.AddView(kit.CriarLabel(dados.GetDefault(primeira, ""), 14, Tema.COR_TEXTO, False, "CENTER", "LEFT"), 46dip, 0, meio - 8dip, 42dip)
		If segunda <> "" Then linha.AddView(kit.CriarLabel(dados.GetDefault(segunda, ""), 14, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT"), 46dip + meio, 0, resto - 8dip, 42dip)
		Dim problema As String = dadosLote.ProblemaDe(i)
		If problema = "" Then
			linha.AddView(kit.CriarLabel("Pronto", 13, Tema.COR_PRIMARIA, True, "CENTER", "LEFT"), Largura - 170dip, 0, 146dip, 42dip)
		Else
			linha.AddView(kit.CriarLabel(problema, 13, Tema.COR_ALERTA, True, "CENTER", "LEFT"), Largura - 170dip, 0, 146dip, 42dip)
		End If
		Dim m As Map
		m.Initialize
		m.Put("marcado", marcado)
		m.Put("vazio", vazio)
		Linhas.Add(m)
	Next
	If total > visiveis Then
		c.AddView(kit.CriarLabel("e mais " & (total - visiveis) & " participantes, que também serão gerados se estiverem marcados.", 13, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT"), 24dip, altura - 42dip, Largura - 48dip, 28dip)
	End If
	ActualizarMarcas
	Return Topo + altura + 16dip
End Sub

Private Sub ActualizarMarcas
	For i = 0 To Linhas.Size - 1
		Dim m As Map = Linhas.Get(i)
		Dim marcado As B4XView = m.Get("marcado")
		Dim vazio As B4XView = m.Get("vazio")
		marcado.Visible = dadosLote.EstaEscolhida(i)
		vazio.Visible = Not(dadosLote.EstaEscolhida(i))
	Next
	lblParticipantes.Text = "Participantes: " & dadosLote.TotalEscolhidas & " de " & dadosLote.Pessoas.Size
End Sub

'A barra do fundo: o que falta, o progresso, ou o resultado.
Private Sub ActualizarAccao
	pnlAccao.RemoveAllViews
	Dim largura As Int = pnlAccao.Width
	If AGerar Then
		Dim total As Int = dadosLote.TotalAGerar
		pnlAccao.AddView(kit.CriarLabel("A gerar " & Actual & " de " & total, 14, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 20dip, 8dip, largura - 40dip, 28dip)
		Dim fundo As B4XView = kit.CriarCartao(Tema.COR_AGUA, Tema.COR_AGUA, 4dip)
		pnlAccao.AddView(fundo, 20dip, 42dip, largura - 40dip, 8dip)
		If Actual > 0 Then
			Dim barra As B4XView = kit.CriarCartao(Tema.COR_PRIMARIA, Tema.COR_PRIMARIA, 4dip)
			pnlAccao.AddView(barra, 20dip, 42dip, Max(8dip, (largura - 40dip) * Actual / total), 8dip)
		End If
		Return
	End If
	If UltimaPasta <> "" Then
		pnlAccao.AddView(kit.CriarIcone(Tema.IC_CERTO, Tema.LINHA_PRIMARIA, 24dip), 20dip, 21dip, 24dip, 24dip)
		pnlAccao.AddView(kit.CriarLabel(Biblioteca.Plural(UltimoTotal, "documento criado", "documentos criados"), 15, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 56dip, 0, largura - 400dip, 66dip)
		pnlAccao.AddView(kit.CriarBotao(Me, "Gerar_Outra", "", "Gerar de novo", -1, "suave", 140dip, 42dip), largura - 320dip, 12dip, 140dip, 42dip)
		pnlAccao.AddView(kit.CriarBotao(Me, "Abrir_Pasta", UltimaPasta, "Abrir pasta", Tema.IC_PASTA, "principal", 152dip, 42dip), largura - 168dip, 12dip, 152dip, 42dip)
		Return
	End If
	Dim falta As String = dadosLote.Impedimento
	If falta <> "" Then
		pnlAccao.AddView(kit.CriarIcone(Tema.IC_ALERTA, Tema.LINHA_ESCURA, 22dip), 20dip, 22dip, 22dip, 22dip)
		pnlAccao.AddView(kit.CriarLabel(falta, 14, Tema.COR_TEXTO, False, "CENTER", "LEFT"), 54dip, 0, largura - 230dip, 66dip)
		If falta.Contains("Definições") Then
			pnlAccao.AddView(kit.CriarBotao(pagina, "Ir_Seccao", "definicoes", "Definições", Tema.IC_DEFINICOES, "principal", 146dip, 42dip), largura - 162dip, 12dip, 146dip, 42dip)
		End If
		Return
	End If
	pnlAccao.AddView(kit.CriarLabel("Vão para " & Biblioteca.PastaDocumentos, 13, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT"), 20dip, 0, largura - 260dip, 66dip)
	pnlAccao.AddView(kit.CriarBotao(Me, "Gerar_Tudo", "", "Gerar " & Biblioteca.Plural(dadosLote.TotalEscolhidas, "documento", "documentos"), Tema.IC_GERAR, "destaque", 212dip, 42dip), largura - 228dip, 12dip, 212dip, 42dip)
End Sub

#Region Cliques
Private Sub Alternar_Pessoa (Indice As Object)
	If AGerar Then Return
	Dim i As Int = Indice
	dadosLote.Escolher(i, Not(dadosLote.EstaEscolhida(i)))
	DepoisDeMarcar
End Sub

Private Sub Marcar_Todos (Sim As Object)
	If AGerar Then Return
	Dim quer As Boolean = Sim
	For i = 0 To dadosLote.Pessoas.Size - 1
		dadosLote.Escolher(i, quer And dadosLote.ProblemaDe(i) = "")
	Next
	DepoisDeMarcar
End Sub

Private Sub DepoisDeMarcar
	UltimaPasta = ""
	ActualizarMarcas
	ActualizarAccao
End Sub

Private Sub Abrir_Pasta (Pasta As Object)
	kit.AbrirPasta(Pasta)
End Sub

Private Sub Gerar_Outra (Valor As Object)
	UltimaPasta = ""
	ActualizarAccao
End Sub

Private Sub Gerar_Tudo (Valor As Object)
	If AGerar Then Return
	Try
		dadosLote.ComecarGeracao
		AGerar = True
		Actual = 0
	Catch
		Log(LastException)
		pagina.Avisar("Não foi possível criar a pasta dos documentos. Escolha outra nas Definições.")
	End Try
	ActualizarAccao
	If AGerar Then CallSubDelayed(Me, "Gerar_Seguinte")
End Sub

'Gera um documento de cada vez, para a janela nunca ficar parada.
Private Sub Gerar_Seguinte
	Dim falhou As Boolean = False
	Try
		dadosLote.GerarUm(Actual)
	Catch
		Log(LastException)
		falhou = True
	End Try
	If falhou Then
		AGerar = False
		pagina.Avisar("Parou no documento " & (Actual + 1) & ". Confirme se há espaço e permissão na pasta.")
		pagina.Redesenhar
		Return
	End If
	Actual = Actual + 1
	If Actual < dadosLote.TotalAGerar Then
		ActualizarAccao
		CallSubDelayed(Me, "Gerar_Seguinte")
		Return
	End If
	AGerar = False
	dadosLote.TerminarGeracao
	UltimaPasta = dadosLote.PastaGerada
	UltimoTotal = Actual
	pagina.Redesenhar
End Sub
#End Region
