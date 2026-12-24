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

'Moldura do programa: menu lateral, barra do topo e a secção escolhida.
'Em ecrãs estreitos (telemóvel), o menu fica escondido e abre com o botão do topo.
Sub Class_Globals
	Private Root As B4XView
	Private xui As XUI
	Private kit As UIKit
	#If B4J
	Private Janela As JanelaPC
	Private pnlBotoes As B4XView
	#End If
	Private Inicio As SecInicio
	Private Modelos As SecModelos
	Private Sobre As SecSobre
	Private SeccaoLote As SecLote
	Private Historico As SecHistorico
	Private Definicoes As SecDefinicoes
	Private dadosLote As Lote
	Private pnlFundo As B4XView
	Private pnlConteudo As B4XView
	Private pnlTopo As B4XView
	Private pnlAbrir As B4XView
	Private pnlSombra As B4XView
	Private pnlLateral As B4XView
	Private pnlAviso As B4XView
	Private pnlLargar As B4XView
	Private lblTitulo As B4XView
	Private lblAviso As B4XView
	Private Seccoes As List
	Private SeccaoActual As String = "inicio"
	Private Compacto As Boolean
	Private MenuAberto As Boolean
	Private NumeroAviso As Int
	Private Const LARGURA_MENU As Int = 212dip
	Private Const ALTURA_TOPO As Int = 76dip
End Sub

Public Sub Initialize
'	B4XPages.GetManager.LogEvents = True
End Sub

'This event will be called once, before the page becomes visible.
Private Sub B4XPage_Created (Root1 As B4XView)
	Root = Root1
	Root.Color = Tema.COR_PRIMARIA
	B4XPages.SetTitle(Me, "LoteDoc")
	BaseDados.Abrir
	Biblioteca.InstalarIncluidos
	kit.Initialize
	Inicio.Initialize(kit, Me)
	Modelos.Initialize(kit, Me)
	Sobre.Initialize(kit, Me)
	dadosLote.Initialize
	SeccaoLote.Initialize(kit, Me, dadosLote)
	Historico.Initialize(kit, Me)
	Definicoes.Initialize(kit, Me)
	DateTime.DateFormat = "dd/MM/yyyy"
	DateTime.TimeFormat = "HH:mm"

	Seccoes.Initialize
	JuntarSeccao("inicio", "Início", Tema.IC_INICIO)
	JuntarSeccao("lote", "Lote actual", Tema.IC_LOTE)
	JuntarSeccao("modelos", "Modelos", Tema.IC_MODELOS)
	JuntarSeccao("rascunhos", "Rascunhos", Tema.IC_RASCUNHOS)
	JuntarSeccao("historico", "Histórico", Tema.IC_HISTORICO)
	JuntarSeccao("lixo", "Reciclagem", Tema.IC_LIXO)
	JuntarSeccao("definicoes", "Definições", Tema.IC_DEFINICOES)
	JuntarSeccao("sobre", "Sobre", Tema.IC_AUTOR)

	CriarMoldura
	#If B4J
	Janela.Initialize(B4XPages.GetNativeParent(Me), Me)
	Janela.TornarArrastavel(pnlTopo)
	Janela.TornarArrastavel(pnlLateral)
	#End If
	Ajustar(Root.Width, Root.Height)
End Sub

Private Sub B4XPage_Resize (Width As Int, Height As Int)
	If pnlLateral.IsInitialized = False Then Return
	Ajustar(Width, Height)
End Sub

Private Sub JuntarSeccao (Chave As String, Titulo As String, Icone As Int)
	Dim m As Map
	m.Initialize
	m.Put("chave", Chave)
	m.Put("titulo", Titulo)
	m.Put("icone", Icone)
	Seccoes.Add(m)
End Sub

#Region Moldura
Private Sub CriarMoldura
	'O fundo passa para lá da margem direita, para só se verem os cantos redondos da esquerda
	pnlFundo = kit.CriarCartao(Tema.COR_FUNDO, Tema.COR_FUNDO, 28dip)
	Root.AddView(pnlFundo, 0, 0, 100dip, 100dip)
	pnlConteudo = xui.CreatePanel("")
	pnlConteudo.Color = Tema.TRANSPARENTE
	Root.AddView(pnlConteudo, 0, 0, 100dip, 100dip)

	pnlTopo = xui.CreatePanel("")
	pnlTopo.Color = Tema.TRANSPARENTE
	Root.AddView(pnlTopo, 0, 0, 100dip, ALTURA_TOPO)
	pnlAbrir = kit.CriarBotaoIcone(Me, "Abrir_Menu", "", Tema.IC_MENU, Tema.LINHA_ESCURA, Tema.COR_AGUA, 44dip, 44dip)
	pnlTopo.AddView(pnlAbrir, 12dip, 16dip, 44dip, 44dip)
	lblTitulo = kit.CriarLabel("", 24, Tema.COR_TEXTO, True, "CENTER", "LEFT")
	pnlTopo.AddView(lblTitulo, 32dip, 16dip, 200dip, 44dip)

	#If B4J
	pnlBotoes = xui.CreatePanel("")
	pnlBotoes.Color = Tema.TRANSPARENTE
	Root.AddView(pnlBotoes, 0, 12dip, 132dip, 36dip)
	pnlBotoes.AddView(kit.CriarBotaoIcone(Me, "Botao_Janela", "minimizar", Tema.IC_MINIMIZAR, Tema.LINHA_ESCURA, Tema.COR_AGUA_REALCE, 40dip, 36dip), 0, 0, 40dip, 36dip)
	pnlBotoes.AddView(kit.CriarBotaoIcone(Me, "Botao_Janela", "maximizar", Tema.IC_MAXIMIZAR, Tema.LINHA_ESCURA, Tema.COR_AGUA_REALCE, 40dip, 36dip), 44dip, 0, 40dip, 36dip)
	pnlBotoes.AddView(kit.CriarBotaoIcone(Me, "Botao_Janela", "fechar", Tema.IC_FECHAR, Tema.LINHA_ESCURA, 0xFFF3B4AA, 40dip, 36dip), 88dip, 0, 40dip, 36dip)
	#End If

	pnlAviso = kit.CriarCartao(Tema.COR_ESCURA, Tema.COR_ESCURA, 14dip)
	lblAviso = kit.CriarLabel("", 14, Tema.COR_BRANCO, False, "CENTER", "LEFT")
	pnlAviso.AddView(lblAviso, 18dip, 0, 200dip, 48dip)
	Root.AddView(pnlAviso, 0, 0, 100dip, 48dip)
	pnlAviso.Visible = False

	pnlSombra = kit.CriarClicavel(Me, "Fechar_Menu", "", Tema.COR_SOMBRA, Tema.COR_SOMBRA, 0)
	Root.AddView(pnlSombra, 0, 0, 100dip, 100dip)

	CriarLateral

	pnlLargar = kit.CriarCartao(0xF70E6B62, Tema.COR_DESTAQUE, 0)
	Root.AddView(pnlLargar, 0, 0, 100dip, 100dip)
	pnlLargar.Visible = False
End Sub

Private Sub CriarLateral
	pnlLateral = xui.CreatePanel("Lateral")
	pnlLateral.Color = Tema.COR_PRIMARIA
	Root.AddView(pnlLateral, 0, 0, LARGURA_MENU, 100dip)
	pnlLateral.AddView(kit.CriarImagem("lotedoc.png", 40dip), 20dip, 20dip, 40dip, 40dip)
	pnlLateral.AddView(kit.CriarLabel("LoteDoc", 20, Tema.COR_BRANCO, True, "CENTER", "LEFT"), 70dip, 20dip, LARGURA_MENU - 80dip, 40dip)
	pnlLateral.AddView(kit.CriarBotao(Me, "Ir_Seccao", "lote", "Novo lote", Tema.IC_MAIS, "destaque", LARGURA_MENU - 36dip, 46dip), 18dip, 82dip, LARGURA_MENU - 36dip, 46dip)

	Dim topo As Int = 148dip
	For i = 0 To Seccoes.Size - 1
		Dim m As Map = Seccoes.Get(i)
		'O separador passa para lá do menu, para se unir ao fundo do conteúdo
		Dim p As B4XView = kit.CriarClicavel(Me, "Ir_Seccao", m.Get("chave"), Tema.TRANSPARENTE, Tema.COR_PRIMARIA_REALCE, 23dip)
		pnlLateral.AddView(p, 14dip, topo, LARGURA_MENU - 28dip, 46dip)
		Dim branco As B4XView = kit.CriarIcone(m.Get("icone"), Tema.LINHA_BRANCA, 20dip)
		Dim escuro As B4XView = kit.CriarIcone(m.Get("icone"), Tema.LINHA_PRIMARIA, 20dip)
		Dim texto As B4XView = kit.CriarLabel(m.Get("titulo"), 14, Tema.COR_BRANCO, False, "CENTER", "LEFT")
		Dim total As B4XView = kit.CriarLabel("", 12, Tema.COR_TEXTO_CLARO, True, "CENTER", "RIGHT")
		p.AddView(branco, 16dip, 13dip, 20dip, 20dip)
		p.AddView(escuro, 16dip, 13dip, 20dip, 20dip)
		p.AddView(texto, 48dip, 0, LARGURA_MENU - 120dip, 46dip)
		p.AddView(total, LARGURA_MENU - 78dip, 0, 34dip, 46dip)
		m.Put("painel", p)
		m.Put("branco", branco)
		m.Put("escuro", escuro)
		m.Put("texto", texto)
		m.Put("total", total)
		topo = topo + 50dip
	Next
End Sub

Private Sub Ajustar (Largura As Int, Altura As Int)
	Compacto = (Largura < 720dip)
	If Compacto = False Then MenuAberto = False
	MostrarMenu(MenuAberto)
	Dim esquerda As Int = LARGURA_MENU
	If Compacto Then esquerda = 0
	Dim larguraConteudo As Int = Largura - esquerda
	If Compacto Then
		pnlFundo.SetLayoutAnimated(0, -30dip, -30dip, Largura + 60dip, Altura + 60dip)
	Else
		pnlFundo.SetLayoutAnimated(0, esquerda, 0, larguraConteudo + 40dip, Altura)
	End If
	pnlSombra.SetLayoutAnimated(0, 0, 0, Largura, Altura)
	pnlLateral.SetLayoutAnimated(0, 0, 0, LARGURA_MENU, Altura)
	pnlLargar.SetLayoutAnimated(0, 0, 0, Largura, Altura)
	pnlTopo.SetLayoutAnimated(0, esquerda, 0, larguraConteudo, ALTURA_TOPO)
	pnlConteudo.SetLayoutAnimated(0, esquerda, ALTURA_TOPO, larguraConteudo, Altura - ALTURA_TOPO)
	pnlAbrir.Visible = Compacto
	Dim inicioTitulo As Int = MargemConteudo
	If Compacto Then inicioTitulo = 64dip
	lblTitulo.SetLayoutAnimated(0, inicioTitulo, 16dip, larguraConteudo - inicioTitulo - 12dip, 44dip)
	Dim larguraAviso As Int = Min(520dip, larguraConteudo - 40dip)
	pnlAviso.SetLayoutAnimated(0, esquerda + (larguraConteudo - larguraAviso) / 2, Altura - 146dip, larguraAviso, 48dip)
	lblAviso.SetLayoutAnimated(0, 18dip, 0, larguraAviso - 36dip, 48dip)
	#If B4J
	pnlBotoes.SetLayoutAnimated(0, Largura - 144dip, 14dip, 132dip, 36dip)
	#End If
	Redesenhar
End Sub

Private Sub MostrarMenu (Aberto As Boolean)
	MenuAberto = Aberto
	pnlSombra.Visible = (Compacto And Aberto)
	pnlLateral.Visible = (Not(Compacto) Or Aberto)
End Sub

Private Sub ActualizarMenu
	For i = 0 To Seccoes.Size - 1
		Dim m As Map = Seccoes.Get(i)
		Dim chave As String = m.Get("chave")
		Dim activa As Boolean = (chave = SeccaoActual)
		Dim fundo As Int = Tema.TRANSPARENTE
		Dim realce As Int = Tema.COR_PRIMARIA_REALCE
		Dim cor As Int = Tema.COR_BRANCO
		If activa Then
			fundo = Tema.COR_FUNDO
			realce = Tema.COR_FUNDO
			cor = Tema.COR_PRIMARIA
			lblTitulo.Text = m.Get("titulo")
		End If
		Dim p As B4XView = m.Get("painel")
		p.SetColorAndBorder(fundo, 0, fundo, 23dip)
		Dim dados As Map = p.Tag
		dados.Put("fundo", fundo)
		dados.Put("realce", realce)
		Dim branco As B4XView = m.Get("branco")
		Dim escuro As B4XView = m.Get("escuro")
		branco.Visible = Not(activa)
		escuro.Visible = activa
		Dim texto As B4XView = m.Get("texto")
		texto.TextColor = cor
		Dim total As B4XView = m.Get("total")
		total.TextColor = cor
		total.Text = TotalDe(chave)
	Next
End Sub

Private Sub TotalDe (Chave As String) As String
	Dim n As Int = 0
	Select Chave
		Case "modelos"
			n = BaseDados.TotalModelos
		Case "rascunhos"
			n = BaseDados.TotalRascunhos
		Case "historico"
			n = BaseDados.TotalHistorico
		Case "lixo"
			n = BaseDados.TotalReciclagem
	End Select
	If n = 0 Then Return ""
	Return n
End Sub

Public Sub MargemConteudo As Int
	If Compacto Then Return 20dip
	Return 32dip
End Sub

'Mensagem curta no fundo da janela, que desaparece sozinha.
Public Sub Avisar (Texto As String)
	lblAviso.Text = Texto
	pnlAviso.Visible = True
	NumeroAviso = NumeroAviso + 1
	Dim meu As Int = NumeroAviso
	Dim duracao As Int = 3500
	If Texto.Length > 60 Then duracao = 7000
	Sleep(duracao)
	If meu = NumeroAviso Then pnlAviso.Visible = False
End Sub
#End Region

#Region Secções
Public Sub Redesenhar
	ActualizarMenu
	pnlConteudo.RemoveAllViews
	Select SeccaoActual
		Case "inicio"
			Inicio.Mostrar(pnlConteudo, pnlConteudo.Width, pnlConteudo.Height)
		Case "modelos"
			Modelos.Mostrar(pnlConteudo, pnlConteudo.Width, pnlConteudo.Height)
		Case "sobre"
			Sobre.Mostrar(pnlConteudo, pnlConteudo.Width, pnlConteudo.Height)
		Case "lote"
			SeccaoLote.Mostrar(pnlConteudo, pnlConteudo.Width, pnlConteudo.Height)
		Case "historico"
			Historico.Mostrar(pnlConteudo, pnlConteudo.Width, pnlConteudo.Height)
		Case "definicoes"
			Definicoes.Mostrar(pnlConteudo, pnlConteudo.Width, pnlConteudo.Height)
		Case Else
			DesenharTexto("Este módulo ainda está em construção.")
	End Select
End Sub

Private Sub DesenharTexto (Texto As String)
	pnlConteudo.AddView(kit.CriarLabel(Texto, 14, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), MargemConteudo, 4dip, pnlConteudo.Width - 2 * MargemConteudo, 60dip)
End Sub
#End Region

#Region Ficheiros
Public Sub NomeModeloEscolhido As String
	If dadosLote.TemModelo = False Then Return ""
	Return dadosLote.Modelo.Get("nome")
End Sub

Public Sub FormatoModeloEscolhido As String
	If dadosLote.TemModelo = False Then Return ""
	Return dadosLote.Modelo.Get("formato")
End Sub

Public Sub NomeExcelEscolhido As String
	Return dadosLote.ExcelFicheiro
End Sub

Public Sub ModeloApagado (Id As Int)
	If dadosLote.TemModelo Then
		Dim idEscolhido As Int = dadosLote.Modelo.Get("id")
		If idEscolhido = Id Then dadosLote.RetirarModelo
	End If
	Redesenhar
End Sub

'Recebe qualquer ficheiro escolhido ou largado e decide o que fazer com ele.
Private Sub ReceberFicheiro (Pasta As String, Ficheiro As String) As Boolean
	Dim formato As String = Biblioteca.FormatoDe(Ficheiro)
	If formato = "" Then Return False
	SeccaoLote.Limpar
	If formato = "XLSX" Then
		dadosLote.DefinirExcel(Pasta, Ficheiro)
	Else
		dadosLote.DefinirModelo(BaseDados.ObterModelo(Biblioteca.ImportarModelo(Pasta, Ficheiro)))
	End If
	Return True
End Sub

#If B4J
Private Sub Arrasto_Estado (Dentro As Boolean)
	pnlLargar.Visible = Dentro
	If Dentro = False Then Return
	pnlLargar.RemoveAllViews
	Dim topo As Int = pnlLargar.Height / 2 - 70dip
	pnlLargar.AddView(kit.CriarIcone(Tema.CORES_CARREGAR, Tema.LINHA_CORES, 56dip), pnlLargar.Width / 2 - 28dip, topo, 56dip, 56dip)
	pnlLargar.AddView(kit.CriarLabel("Largue aqui os ficheiros", 24, Tema.COR_BRANCO, True, "CENTER", "CENTER"), 0, topo + 68dip, pnlLargar.Width, 40dip)
	pnlLargar.AddView(kit.CriarLabel("Modelos: PowerPoint, Word ou HTML. Participantes: Excel.", 15, Tema.COR_TEXTO_CLARO, False, "CENTER", "CENTER"), 0, topo + 110dip, pnlLargar.Width, 30dip)
End Sub

Private Sub Arrasto_Ficheiros (Caminhos As String)
	pnlLargar.Visible = False
	If SeccaoLote.EstaAGerar Then Return
	Dim aceites As Int = 0
	Dim recusados As Int = 0
	Dim lista() As String = Regex.Split(CRLF, Caminhos)
	For i = 0 To lista.Length - 1
		If ReceberFicheiro(File.GetFileParent(lista(i)), File.GetName(lista(i))) Then
			aceites = aceites + 1
		Else
			recusados = recusados + 1
		End If
	Next
	If aceites > 0 And SeccaoActual <> "inicio" Then SeccaoActual = "lote"
	Redesenhar
	If dadosLote.Erro <> "" Then
		Avisar(dadosLote.Erro)
		Return
	End If
	If recusados > 0 Then
		Avisar("Só são aceites ficheiros PPTX, DOCX, HTML e XLSX.")
	Else If aceites = 1 Then
		Avisar("Ficheiro recebido.")
	Else
		Avisar(aceites & " ficheiros recebidos.")
	End If
End Sub

Private Sub Botao_Janela (Valor As Object)
	Select Valor
		Case "minimizar"
			Janela.Minimizar
		Case "maximizar"
			Janela.AlternarMaximizar
		Case "fechar"
			Janela.Fechar
	End Select
End Sub
#End If

Private Sub Escolher_Ficheiro (Tipo As Object)
	#If B4J
	If SeccaoLote.EstaAGerar Then Return
	Dim querExcel As Boolean = ("excel" = Tipo)
	Dim escolha As FileChooser
	escolha.Initialize
	Dim tipos As List
	tipos.Initialize
	Dim descricao As String
	If querExcel Then
		descricao = "Lista de participantes (Excel)"
		tipos.Add("*.xlsx")
	Else
		descricao = "Modelos (PowerPoint, Word e HTML)"
		tipos.AddAll(Array As String("*.pptx", "*.docx", "*.html", "*.htm"))
	End If
	escolha.Title = descricao
	escolha.SetExtensionFilter(descricao, tipos)
	Dim caminho As String = escolha.ShowOpen(B4XPages.GetNativeParent(Me))
	If caminho = "" Then Return
	ReceberFicheiro(File.GetFileParent(caminho), File.GetName(caminho))
	Redesenhar
	If dadosLote.Erro <> "" Then
		Avisar(dadosLote.Erro)
	Else If querExcel = False Then
		Avisar("Modelo adicionado à biblioteca.")
	End If
	#Else
	Avisar("Escolher ficheiros no telemóvel chega numa próxima versão.")
	#End If
End Sub
#If B4J
Private Sub Escolher_Pasta (Valor As Object)
	Dim escolha As DirectoryChooser
	escolha.Initialize
	escolha.Title = "Pasta dos documentos"
	Dim pasta As String = escolha.Show(B4XPages.GetNativeParent(Me))
	If pasta = "" Then Return
	BaseDados.GuardarDefinicao("pasta_documentos", pasta)
	Redesenhar
End Sub
#End If
#End Region

#Region Cliques
Private Sub Ir_Seccao (Chave As Object)
	SeccaoActual = Chave
	MostrarMenu(False)
	Redesenhar
End Sub

Private Sub Usar_Modelo (Id As Object)
	If SeccaoLote.EstaAGerar Then Return
	SeccaoLote.Limpar
	dadosLote.DefinirModelo(BaseDados.ObterModelo(Id))
	Ir_Seccao("lote")
End Sub

Private Sub Abrir_Menu (Valor As Object)
	MostrarMenu(True)
End Sub

Private Sub Fechar_Menu (Valor As Object)
	MostrarMenu(False)
End Sub

'Impede que um toque no menu passe para o que está por trás.
#If B4A
Private Sub Lateral_Click
End Sub
#End If
#End Region
