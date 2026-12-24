B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
#Region Shared Files
#CustomBuildAction: folders ready, %WINDIR%\System32\Robocopy.exe,"..\..\Shared Files" "..\Files"
'Ctrl + click to sync files: ide://run?file=%WINDIR%\System32\Robocopy.exe&args=..\..\Shared+Files&args=..\Files&FilesSync=True
#End Region

#Macro: Title, Export B4XPages, ide://run?File=%B4X%\Zipper.jar&Args=%PROJECT_NAME%.zip

'Moldura do programa: menu lateral à esquerda e a secção escolhida à direita.
'Em ecrãs estreitos (telemóvel), o menu fica escondido e abre com o botão do topo.
Sub Class_Globals
	Private Root As B4XView
	Private xui As XUI
	Private kit As UIKit
	Private pnlLateral As B4XView
	Private pnlConteudo As B4XView
	Private pnlTopo As B4XView
	Private pnlSombra As B4XView
	Private lblTopo As B4XView
	Private lblRodape As B4XView
	Private Seccoes As List
	Private SeccaoActual As String = "inicio"
	Private Compacto As Boolean
	Private MenuAberto As Boolean
	Private Const LARGURA_MENU As Int = 220dip
	Private Const ALTURA_TOPO As Int = 56dip
End Sub

Public Sub Initialize
'	B4XPages.GetManager.LogEvents = True
End Sub

'This event will be called once, before the page becomes visible.
Private Sub B4XPage_Created (Root1 As B4XView)
	Root = Root1
	Root.Color = Tema.COR_FUNDO
	kit.Initialize
	B4XPages.SetTitle(Me, "LoteDoc")
	BaseDados.Abrir

	Seccoes.Initialize
	JuntarSeccao("inicio", "Início")
	JuntarSeccao("lote", "Lote actual")
	JuntarSeccao("modelos", "Modelos")
	JuntarSeccao("rascunhos", "Rascunhos")
	JuntarSeccao("historico", "Histórico")
	JuntarSeccao("lixo", "Reciclagem")
	JuntarSeccao("definicoes", "Definições")

	CriarMoldura
	Ajustar(Root.Width, Root.Height)
End Sub

Private Sub B4XPage_Resize (Width As Int, Height As Int)
	If pnlLateral.IsInitialized = False Then Return
	Ajustar(Width, Height)
End Sub

Private Sub JuntarSeccao (Chave As String, Titulo As String)
	Dim m As Map
	m.Initialize
	m.Put("chave", Chave)
	m.Put("titulo", Titulo)
	Seccoes.Add(m)
End Sub

#Region Moldura
Private Sub CriarMoldura
	pnlConteudo = xui.CreatePanel("")
	pnlConteudo.Color = Tema.COR_FUNDO
	Root.AddView(pnlConteudo, 0, 0, 100dip, 100dip)

	pnlTopo = xui.CreatePanel("")
	pnlTopo.Color = Tema.COR_LATERAL
	Root.AddView(pnlTopo, 0, 0, 100dip, ALTURA_TOPO)
	Dim abrir As B4XView = xui.CreatePanel("AbrirMenu")
	abrir.Color = Tema.TRANSPARENTE
	abrir.AddView(kit.CriarImagem("ic_menu.png", 24dip), 16dip, 16dip, 24dip, 24dip)
	pnlTopo.AddView(abrir, 0, 0, ALTURA_TOPO, ALTURA_TOPO)
	lblTopo = kit.CriarLabel("", 18, Tema.COR_TEXTO, True, "CENTER", "LEFT")
	pnlTopo.AddView(lblTopo, ALTURA_TOPO + 4dip, 0, 200dip, ALTURA_TOPO)

	pnlSombra = xui.CreatePanel("FecharMenu")
	pnlSombra.Color = Tema.COR_SOMBRA
	Root.AddView(pnlSombra, 0, 0, 100dip, 100dip)

	pnlLateral = xui.CreatePanel("Lateral")
	pnlLateral.Color = Tema.COR_LATERAL
	Root.AddView(pnlLateral, 0, 0, LARGURA_MENU, 100dip)

	pnlLateral.AddView(kit.CriarImagem("lotedoc.png", 32dip), 16dip, 16dip, 32dip, 32dip)
	pnlLateral.AddView(kit.CriarLabel("LoteDoc", 18, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 58dip, 16dip, LARGURA_MENU - 70dip, 32dip)

	Dim novo As B4XView = CriarBotao("NovoLote", "Novo lote", Tema.COR_PRIMARIA, xui.Color_White, LARGURA_MENU - 24dip)
	pnlLateral.AddView(novo, 12dip, 64dip, LARGURA_MENU - 24dip, 44dip)

	Dim topo As Int = 122dip
	Dim largura As Int = LARGURA_MENU - 24dip
	For i = 0 To Seccoes.Size - 1
		Dim m As Map = Seccoes.Get(i)
		Dim chave As String = m.Get("chave")
		Dim titulo As String = m.Get("titulo")
		Dim p As B4XView = xui.CreatePanel("Seccao")
		p.Tag = chave
		pnlLateral.AddView(p, 12dip, topo, largura, 44dip)
		p.AddView(kit.CriarImagem("ic_" & chave & ".png", 20dip), 12dip, 12dip, 20dip, 20dip)
		p.AddView(kit.CriarLabel(titulo, 14, Tema.COR_TEXTO, False, "CENTER", "LEFT"), 42dip, 0, largura - 86dip, 44dip)
		Dim total As B4XView = kit.CriarLabel("", 12, Tema.COR_TEXTO_SUAVE, False, "CENTER", "RIGHT")
		p.AddView(total, largura - 44dip, 0, 32dip, 44dip)
		m.Put("painel", p)
		m.Put("total", total)
		topo = topo + 48dip
	Next

	lblRodape = kit.CriarLabel("Funciona sem internet" & CRLF & "Versão " & Tema.VERSAO, 12, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT")
	pnlLateral.AddView(lblRodape, 24dip, 100dip, LARGURA_MENU - 36dip, 40dip)
End Sub

Private Sub CriarBotao (Evento As String, Texto As String, Fundo As Int, Cor As Int, Largura As Int) As B4XView
	Dim p As B4XView = xui.CreatePanel(Evento)
	p.SetColorAndBorder(Fundo, 0, Fundo, 8dip)
	p.AddView(kit.CriarLabel(Texto, 14, Cor, True, "CENTER", "CENTER"), 0, 0, Largura, 44dip)
	Return p
End Sub

Private Sub Ajustar (Largura As Int, Altura As Int)
	Compacto = (Largura < 720dip)
	If Compacto = False Then MenuAberto = False
	pnlTopo.Visible = Compacto
	pnlSombra.Visible = (Compacto And MenuAberto)
	pnlLateral.Visible = (Not(Compacto) Or MenuAberto)
	pnlSombra.SetLayoutAnimated(0, 0, 0, Largura, Altura)
	pnlLateral.SetLayoutAnimated(0, 0, 0, LARGURA_MENU, Altura)
	lblRodape.Visible = Altura > 540dip
	lblRodape.SetLayoutAnimated(0, 24dip, Altura - 56dip, LARGURA_MENU - 36dip, 40dip)
	If Compacto Then
		pnlTopo.SetLayoutAnimated(0, 0, 0, Largura, ALTURA_TOPO)
		pnlConteudo.SetLayoutAnimated(0, 0, ALTURA_TOPO, Largura, Altura - ALTURA_TOPO)
	Else
		pnlConteudo.SetLayoutAnimated(0, LARGURA_MENU, 0, Largura - LARGURA_MENU, Altura)
	End If
	MostrarSeccao(SeccaoActual)
End Sub

Private Sub MostrarMenu (Aberto As Boolean)
	MenuAberto = Aberto
	pnlSombra.Visible = (Compacto And Aberto)
	pnlLateral.Visible = (Not(Compacto) Or Aberto)
End Sub

Private Sub ActualizarTotais
	For i = 0 To Seccoes.Size - 1
		Dim m As Map = Seccoes.Get(i)
		Dim n As Int = 0
		Select m.Get("chave")
			Case "modelos"
				n = BaseDados.TotalModelos
			Case "rascunhos"
				n = BaseDados.TotalRascunhos
			Case "historico"
				n = BaseDados.TotalHistorico
			Case "lixo"
				n = BaseDados.TotalReciclagem
		End Select
		Dim total As B4XView = m.Get("total")
		If n > 0 Then
			total.Text = n
		Else
			total.Text = ""
		End If
	Next
End Sub
#End Region

#Region Secções
Private Sub MostrarSeccao (Chave As String)
	SeccaoActual = Chave
	Dim titulo As String
	For i = 0 To Seccoes.Size - 1
		Dim m As Map = Seccoes.Get(i)
		Dim p As B4XView = m.Get("painel")
		Dim fundo As Int = Tema.TRANSPARENTE
		If m.Get("chave") = Chave Then
			titulo = m.Get("titulo")
			fundo = Tema.COR_ACTIVA
		End If
		p.SetColorAndBorder(fundo, 0, fundo, 8dip)
	Next
	lblTopo.Text = titulo
	ActualizarTotais
	pnlConteudo.RemoveAllViews
	Select Chave
		Case "inicio"
			DesenharInicio
		Case "definicoes"
			DesenharTexto(titulo, "Base de dados: " & BaseDados.CaminhoFicheiro)
		Case Else
			DesenharTexto(titulo, "Este módulo ainda está em construção.")
	End Select
End Sub

'Devolve a posição vertical logo abaixo do cabeçalho.
Private Sub DesenharCabecalho (Titulo As String, Subtitulo As String) As Int
	Dim margem As Int = MargemConteudo
	Dim largura As Int = pnlConteudo.Width - 2 * margem
	pnlConteudo.AddView(kit.CriarLabel(Titulo, 24, Tema.COR_TEXTO, True, "CENTER", "LEFT"), margem, 24dip, largura, 36dip)
	pnlConteudo.AddView(kit.CriarLabel(Subtitulo, 14, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), margem, 62dip, largura, 44dip)
	Return 116dip
End Sub

Private Sub DesenharTexto (Titulo As String, Texto As String)
	DesenharCabecalho(Titulo, Texto)
End Sub

Private Sub DesenharInicio
	Dim topo As Int = DesenharCabecalho("Início", BaseDados.TotalHistorico & " lotes no histórico, " & BaseDados.TotalRascunhos & " rascunhos por terminar")
	Dim margem As Int = MargemConteudo
	Dim largura As Int = Min(620dip, pnlConteudo.Width - 2 * margem)
	Dim cartao As B4XView = xui.CreatePanel("")
	cartao.SetColorAndBorder(Tema.COR_ESCURA, 0, Tema.COR_ESCURA, 14dip)
	pnlConteudo.AddView(cartao, margem, topo, largura, 190dip)
	cartao.AddView(kit.CriarLabel("Criar um lote de documentos", 19, xui.Color_White, True, "CENTER", "LEFT"), 24dip, 20dip, largura - 48dip, 32dip)
	cartao.AddView(kit.CriarLabel("Certificados, cartas, convites ou declarações, a partir de um modelo e de uma lista.", 14, Tema.COR_TEXTO_CLARO, False, "TOP", "LEFT"), 24dip, 58dip, largura - 48dip, 48dip)
	cartao.AddView(CriarBotao("NovoLote", "Começar", Tema.COR_DESTAQUE, Tema.COR_TEXTO, 130dip), 24dip, 122dip, 130dip, 44dip)
End Sub

Private Sub MargemConteudo As Int
	If Compacto Then Return 20dip
	Return 32dip
End Sub
#End Region

#Region Cliques
Private Sub AoEscolherSeccao (Chave As String)
	MostrarMenu(False)
	MostrarSeccao(Chave)
End Sub

#If B4J
Private Sub Seccao_MouseClicked (EventData As MouseEvent)
#Else
Private Sub Seccao_Click
#End If
	Dim p As B4XView = Sender
	AoEscolherSeccao(p.Tag)
End Sub

#If B4J
Private Sub NovoLote_MouseClicked (EventData As MouseEvent)
#Else
Private Sub NovoLote_Click
#End If
	AoEscolherSeccao("lote")
End Sub

#If B4J
Private Sub AbrirMenu_MouseClicked (EventData As MouseEvent)
#Else
Private Sub AbrirMenu_Click
#End If
	MostrarMenu(True)
End Sub

#If B4J
Private Sub FecharMenu_MouseClicked (EventData As MouseEvent)
#Else
Private Sub FecharMenu_Click
#End If
	MostrarMenu(False)
End Sub

'Impede que um toque no menu passe para o que está por trás.
#If B4A
Private Sub Lateral_Click
End Sub
#End If
#End Region
