B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Secção Início: escolher ou largar o modelo e o Excel, e atalhos para os modelos.
Sub Class_Globals
	Private xui As XUI
	Private kit As UIKit
	Private pagina As B4XMainPage
End Sub

Public Sub Initialize (mKit As UIKit, mPagina As B4XMainPage)
	kit = mKit
	pagina = mPagina
End Sub

Public Sub Mostrar (Painel As B4XView, Largura As Int, Altura As Int)
	Dim margem As Int = pagina.MargemConteudo
	Dim util As Int = Largura - 2 * margem
	Dim duas As Boolean = (util >= 760dip)
	Dim larguraHeroi As Int = util
	If duas Then larguraHeroi = util * 0.64
	Dim estreito As Boolean = (larguraHeroi < 460dip)
	Dim alturaHeroi As Int = 330dip
	If estreito Then alturaHeroi = 474dip

	Dim interior As B4XView = xui.CreatePanel("")
	interior.Color = Tema.TRANSPARENTE
	DesenharHeroi(interior, margem, 4dip, larguraHeroi, alturaHeroi, estreito)

	Dim total As Int
	If duas Then
		DesenharRecentes(interior, margem + larguraHeroi + 24dip, 4dip, util - larguraHeroi - 24dip)
		DesenharResumo(interior, margem, alturaHeroi + 28dip, larguraHeroi)
		total = alturaHeroi + 28dip + 128dip
	Else
		DesenharResumo(interior, margem, alturaHeroi + 28dip, util)
		DesenharRecentes(interior, margem, alturaHeroi + 164dip, util)
		total = alturaHeroi + 164dip + 420dip
	End If
	Painel.AddView(kit.CriarDeslizante(interior, Largura, total), 0, 0, Largura, Altura)
End Sub

Private Sub DesenharHeroi (Interior As B4XView, Esquerda As Int, Topo As Int, Largura As Int, Altura As Int, Estreito As Boolean)
	Dim h As B4XView = kit.CriarCartao(Tema.COR_ESCURA, Tema.COR_ESCURA, 24dip)
	Interior.AddView(h, Esquerda, Topo, Largura, Altura)
	Dim util As Int = Largura - 56dip
	h.AddView(kit.CriarLabel("Criar um lote de documentos", 22, Tema.COR_BRANCO, True, "CENTER", "LEFT"), 28dip, 22dip, util, 36dip)
	Dim ajuda As String = "Escolha um modelo e a lista de participantes."
	#If B4J
	ajuda = "Arraste os ficheiros para a janela, ou clique para escolher."
	#End If
	h.AddView(kit.CriarLabel(ajuda, 14, Tema.COR_TEXTO_CLARO, False, "CENTER", "LEFT"), 28dip, 58dip, util, 26dip)

	Dim alturaZona As Int = 136dip
	Dim larguraZona As Int = (util - 16dip) / 2
	If Estreito Then larguraZona = util
	DesenharZona(h, "modelo", 28dip, 100dip, larguraZona, alturaZona)
	If Estreito Then
		DesenharZona(h, "excel", 28dip, 100dip + alturaZona + 12dip, larguraZona, alturaZona)
	Else
		DesenharZona(h, "excel", 28dip + larguraZona + 16dip, 100dip, larguraZona, alturaZona)
	End If
	h.AddView(kit.CriarBotao(pagina, "Ir_Seccao", "lote", "Continuar", Tema.IC_SETA, "destaque", 150dip, 44dip), 28dip, Altura - 68dip, 150dip, 44dip)
End Sub

Private Sub DesenharZona (Pai As B4XView, Tipo As String, Esquerda As Int, Topo As Int, Largura As Int, Altura As Int)
	Dim z As B4XView = kit.CriarClicavel(pagina, "Escolher_Ficheiro", Tipo, 0xFF17403D, 0xFF1F524E, 18dip)
	Pai.AddView(z, Esquerda, Topo, Largura, Altura)
	Dim titulo As String = "1. Modelo"
	Dim aceites As String = "PowerPoint, Word ou HTML"
	Dim nome As String = pagina.NomeModeloEscolhido
	Dim formato As String = pagina.FormatoModeloEscolhido
	If Tipo = "excel" Then
		titulo = "2. Participantes"
		aceites = "Excel (.xlsx)"
		nome = pagina.NomeExcelEscolhido
		formato = "XLSX"
	End If
	If nome = "" Then
		z.AddView(kit.CriarIcone(Tema.CORES_CARREGAR, Tema.LINHA_CORES, 30dip), 18dip, 18dip, 30dip, 30dip)
		nome = aceites
	Else
		z.AddView(kit.CriarIconeFormato(formato, 38dip), 16dip, 14dip, 38dip, 38dip)
	End If
	z.AddView(kit.CriarLabel(titulo, 16, Tema.COR_BRANCO, True, "CENTER", "LEFT"), 18dip, 60dip, Largura - 36dip, 26dip)
	z.AddView(kit.CriarLabel(nome, 13, Tema.COR_TEXTO_CLARO, False, "TOP", "LEFT"), 18dip, 86dip, Largura - 36dip, 40dip)
End Sub

Private Sub DesenharResumo (Interior As B4XView, Esquerda As Int, Topo As Int, Largura As Int)
	Dim l As Int = (Largura - 32dip) / 3
	DesenharContador(Interior, "modelos", "Modelos", BaseDados.TotalModelos, Tema.IC_MODELOS, Esquerda, Topo, l)
	DesenharContador(Interior, "rascunhos", "Rascunhos", BaseDados.TotalRascunhos, Tema.IC_RASCUNHOS, Esquerda + l + 16dip, Topo, l)
	DesenharContador(Interior, "historico", "Lotes", BaseDados.TotalHistorico, Tema.IC_HISTORICO, Esquerda + 2 * (l + 16dip), Topo, l)
End Sub

Private Sub DesenharContador (Interior As B4XView, Seccao As String, Titulo As String, Total As Int, Icone As Int, Esquerda As Int, Topo As Int, Largura As Int)
	Dim c As B4XView = kit.CriarClicavel(pagina, "Ir_Seccao", Seccao, Tema.COR_CARTAO, Tema.COR_AGUA, 18dip)
	Interior.AddView(c, Esquerda, Topo, Largura, 108dip)
	c.AddView(kit.CriarIcone(Icone, Tema.LINHA_PRIMARIA, 22dip), Largura - 40dip, 18dip, 22dip, 22dip)
	c.AddView(kit.CriarLabel(Total, 28, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 18dip, 14dip, Largura - 64dip, 40dip)
	c.AddView(kit.CriarLabel(Titulo, 14, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT"), 18dip, 62dip, Largura - 28dip, 26dip)
End Sub

Private Sub DesenharRecentes (Interior As B4XView, Esquerda As Int, Topo As Int, Largura As Int)
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 24dip)
	Interior.AddView(c, Esquerda, Topo, Largura, 456dip)
	c.AddView(kit.CriarLabel("Modelos", 18, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 20dip, 16dip, Largura - 40dip, 32dip)
	Dim lista As List = BaseDados.ListarModelos(6)
	For i = 0 To lista.Size - 1
		Dim m As Map = lista.Get(i)
		Dim linha As B4XView = kit.CriarClicavel(pagina, "Usar_Modelo", m.Get("id"), Tema.COR_CARTAO, Tema.COR_AGUA, 14dip)
		c.AddView(linha, 10dip, 56dip + i * 64dip, Largura - 20dip, 60dip)
		linha.AddView(kit.CriarIconeFormato(m.Get("formato"), 38dip), 10dip, 11dip, 38dip, 38dip)
		linha.AddView(kit.CriarLabel(m.Get("nome"), 14, Tema.COR_TEXTO, True, "BOTTOM", "LEFT"), 60dip, 6dip, Largura - 90dip, 24dip)
		linha.AddView(kit.CriarLabel(m.Get("categoria"), 12, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), 60dip, 32dip, Largura - 90dip, 22dip)
	Next
End Sub
