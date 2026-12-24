B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Secção Definições: dados da instituição, numeração e pasta dos documentos.
'Cada campo guarda-se à medida que se escreve.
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
	Dim util As Int = Min(820dip, Largura - 2 * margem)
	Dim interior As B4XView = xui.CreatePanel("")
	interior.Color = Tema.TRANSPARENTE

	Dim c As B4XView = CriarGrupo(interior, "Instituição", "Usados nos modelos com os marcadores indicados.", margem, 4dip, util, 376dip)
	Dim chaves() As String = Array As String("instituicao", "departamento", "endereco", "local_emissao", "responsavel", "cargo")
	For i = 0 To chaves.Length - 1
		JuntarCampo(c, chaves(i), Biblioteca.NomeDefinicao(chaves(i)), chaves(i), "", 76dip + i * 48dip, util)
	Next

	Dim n As B4XView = CriarGrupo(interior, "Número de registo", "O próximo será " & Biblioteca.FormatarNumero(Biblioteca.ProximoNumero) & ".", margem, 396dip, util, 184dip)
	JuntarCampo(n, "numero_prefixo", "Prefixo", "", Biblioteca.PrefixoNumero, 76dip, util)
	JuntarCampo(n, "numero_proximo", "Próximo número", "", Biblioteca.ProximoNumero, 124dip, util)

	Dim p As B4XView = CriarGrupo(interior, "Pasta dos documentos", Biblioteca.PastaDocumentos, margem, 596dip, util, 136dip)
	#If B4J
	p.AddView(kit.CriarBotao(pagina, "Escolher_Pasta", "", "Mudar pasta", Tema.IC_PASTA, "suave", 156dip, 42dip), 20dip, 78dip, 156dip, 42dip)
	#End If
	Dim b As B4XView = CriarGrupo(interior, "Base de dados", BaseDados.CaminhoFicheiro, margem, 748dip, util, 84dip)
	b.Tag = ""
	Painel.AddView(kit.CriarDeslizante(interior, Largura, 848dip), 0, 0, Largura, Altura)
End Sub

Private Sub CriarGrupo (Interior As B4XView, Titulo As String, Texto As String, Esquerda As Int, Topo As Int, Largura As Int, Altura As Int) As B4XView
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 20dip)
	Interior.AddView(c, Esquerda, Topo, Largura, Altura)
	c.AddView(kit.CriarLabel(Titulo, 16, Tema.COR_TEXTO, True, "CENTER", "LEFT"), 20dip, 14dip, Largura - 40dip, 26dip)
	c.AddView(kit.CriarLabel(Texto, 13, Tema.COR_TEXTO_SUAVE, False, "CENTER", "LEFT"), 20dip, 42dip, Largura - 40dip, 24dip)
	Return c
End Sub

Private Sub JuntarCampo (Pai As B4XView, Chave As String, Titulo As String, Marcador As String, Omissao As String, Topo As Int, Largura As Int)
	Dim l As Int = Min(190dip, Largura * 0.36)
	Pai.AddView(kit.CriarLabel(Titulo, 14, Tema.COR_TEXTO, False, "CENTER", "LEFT"), 20dip, Topo, l, 40dip)
	#If B4J
	Dim t As TextField
	#Else
	Dim t As EditText
	#End If
	t.Initialize("Campo")
	#If B4A
	t.SingleLine = True
	#End If
	Dim x As B4XView = t
	x.Tag = Chave
	x.Font = xui.CreateDefaultFont(14)
	x.TextColor = Tema.COR_TEXTO
	x.SetColorAndBorder(Tema.COR_FUNDO, 1dip, Tema.COR_LINHA, 10dip)
	x.Text = BaseDados.LerDefinicao(Chave, Omissao)
	If Marcador <> "" Then x.EditTextHint = "{{" & Marcador & "}}"
	Pai.AddView(x, 24dip + l, Topo, Largura - l - 44dip, 40dip)
End Sub

Private Sub Campo_TextChanged (Old As String, New As String)
	Dim x As B4XView = Sender
	Dim chave As String = x.Tag
	'Mostrar o prefixo por omissão não o deve guardar: ele muda sozinho em cada ano
	If chave = "numero_prefixo" And New.Trim = Biblioteca.PrefixoNumero Then Return
	BaseDados.GuardarDefinicao(chave, New.Trim)
End Sub
