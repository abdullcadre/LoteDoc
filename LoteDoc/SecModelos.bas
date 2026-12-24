B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Secção Modelos: a biblioteca, com favoritos, importar e apagar.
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
	Painel.AddView(kit.CriarBotao(pagina, "Escolher_Ficheiro", "modelo", "Importar modelo", Tema.IC_CARREGAR, "principal", 184dip, 44dip), margem, 0, 184dip, 44dip)

	Dim lista As List = BaseDados.ListarModelos(500)
	Dim colunas As Int = Max(1, Floor((util + 18dip) / 268dip))
	Dim larguraCartao As Int = (util - (colunas - 1) * 18dip) / colunas
	Dim interior As B4XView = xui.CreatePanel("")
	interior.Color = Tema.TRANSPARENTE
	For i = 0 To lista.Size - 1
		Dim coluna As Int = i Mod colunas
		Dim linha As Int = Floor(i / colunas)
		DesenharCartao(interior, lista.Get(i), margem + coluna * (larguraCartao + 18dip), 4dip + linha * 186dip, larguraCartao)
	Next
	Dim linhas As Int = Ceil(lista.Size / colunas)
	Painel.AddView(kit.CriarDeslizante(interior, Largura, linhas * 186dip + 12dip), 0, 62dip, Largura, Altura - 62dip)
End Sub

Private Sub DesenharCartao (Interior As B4XView, m As Map, Esquerda As Int, Topo As Int, Largura As Int)
	Dim id As Int = m.Get("id")
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 20dip)
	Interior.AddView(c, Esquerda, Topo, Largura, 168dip)
	c.AddView(kit.CriarIconeFormato(m.Get("formato"), 48dip), 16dip, 16dip, 48dip, 48dip)

	Dim favorito As Int = m.Get("favorito")
	Dim estrela As B4XView
	If favorito = 1 Then
		estrela = kit.CriarBotaoIcone(Me, "Alternar_Favorito", id, Tema.CORES_ESTRELA, Tema.LINHA_CORES, Tema.COR_AGUA, 40dip, 40dip)
	Else
		estrela = kit.CriarBotaoIcone(Me, "Alternar_Favorito", id, Tema.IC_ESTRELA, Tema.LINHA_ESCURA, Tema.COR_AGUA, 40dip, 40dip)
	End If
	c.AddView(estrela, Largura - 50dip, 12dip, 40dip, 40dip)

	c.AddView(kit.CriarLabel(m.Get("nome"), 15, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 16dip, 68dip, Largura - 32dip, 24dip)
	c.AddView(kit.CriarLabel(m.Get("categoria") & ", " & m.Get("formato"), 12, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT"), 16dip, 92dip, Largura - 32dip, 20dip)
	c.AddView(kit.CriarBotao(pagina, "Usar_Modelo", id, "Usar", -1, "suave", 92dip, 36dip), 16dip, 120dip, 92dip, 36dip)
	Dim incluido As Int = m.Get("incluido")
	If incluido = 0 Then
		c.AddView(kit.CriarBotaoIcone(Me, "Apagar_Modelo", id, Tema.CORES_LIXO, Tema.LINHA_CORES, Tema.COR_PERIGO_FUNDO, 40dip, 36dip), Largura - 50dip, 120dip, 40dip, 36dip)
	End If
End Sub

Private Sub Alternar_Favorito (Id As Object)
	BaseDados.AlternarFavorito(Id)
	pagina.Redesenhar
End Sub

Private Sub Apagar_Modelo (Id As Object)
	BaseDados.ApagarModelo(Id)
	pagina.ModeloApagado(Id)
	pagina.Avisar("Modelo enviado para a Reciclagem.")
End Sub
