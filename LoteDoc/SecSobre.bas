B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Secção Sobre: o programa e o autor.
Sub Class_Globals
	Private kit As UIKit
	Private pagina As B4XMainPage
End Sub

Public Sub Initialize (mKit As UIKit, mPagina As B4XMainPage)
	kit = mKit
	pagina = mPagina
End Sub

Public Sub Mostrar (Painel As B4XView, Largura As Int, Altura As Int)
	Dim margem As Int = pagina.MargemConteudo
	Dim util As Int = Min(720dip, Largura - 2 * margem)

	Dim c As B4XView = kit.CriarCartao(Tema.COR_ESCURA, Tema.COR_ESCURA, 24dip)
	Painel.AddView(c, margem, 4dip, util, 132dip)
	c.AddView(kit.CriarImagem("lotedoc.png", 84dip), 24dip, 24dip, 84dip, 84dip)
	c.AddView(kit.CriarLabel("LoteDoc", 26, Tema.COR_BRANCO, True, "BOTTOM", "LEFT"), 128dip, 20dip, util - 150dip, 40dip)
	c.AddView(kit.CriarLabel("Versão " & Tema.VERSAO & ". Certificados, cartas e convites em lote, sem internet.", 14, Tema.COR_TEXTO_CLARO, False, "TOP", "LEFT"), 128dip, 66dip, util - 150dip, 48dip)

	Dim a As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 24dip)
	Painel.AddView(a, margem, 156dip, util, 236dip)
	Dim retrato As B4XView = kit.CriarCartao(Tema.COR_DESTAQUE, Tema.COR_DESTAQUE, 34dip)
	a.AddView(retrato, 24dip, 24dip, 68dip, 68dip)
	retrato.AddView(kit.CriarLabel("AC", 22, Tema.COR_TEXTO, True, "CENTER", "CENTER"), 0, 0, 68dip, 68dip)
	a.AddView(kit.CriarLabel(Tema.AUTOR_NOME, 20, Tema.COR_TEXTO, True, "BOTTOM", "LEFT"), 112dip, 22dip, util - 136dip, 34dip)
	a.AddView(kit.CriarLabel("Programador front-end e back-end, docente e formador em TIC. Moçambique.", 14, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), 112dip, 60dip, util - 136dip, 44dip)
	a.AddView(kit.CriarLabel("Trabalha com B4X, Android, PHP, Python, JavaScript, MySQL e SQLite.", 14, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), 24dip, 116dip, util - 48dip, 40dip)

	Dim l As Int = Min(150dip, (util - 72dip) / 3)
	a.AddView(kit.CriarBotao(Me, "Abrir_Endereco", Tema.AUTOR_SITE, "Portfólio", Tema.IC_ABRIR_FORA, "principal", l, 44dip), 24dip, 168dip, l, 44dip)
	a.AddView(kit.CriarBotao(Me, "Abrir_Endereco", Tema.AUTOR_LINKEDIN, "LinkedIn", Tema.IC_ABRIR_FORA, "suave", l, 44dip), 36dip + l, 168dip, l, 44dip)
	a.AddView(kit.CriarBotao(Me, "Abrir_Endereco", "mailto:" & Tema.AUTOR_EMAIL, "Email", Tema.IC_CORREIO, "suave", l, 44dip), 48dip + 2 * l, 168dip, l, 44dip)
End Sub

Private Sub Abrir_Endereco (Endereco As Object)
	kit.AbrirEndereco(Endereco)
End Sub
