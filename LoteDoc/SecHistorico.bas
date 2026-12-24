B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Secção Histórico: os lotes já gerados.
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
	Dim util As Int = Min(1100dip, Largura - 2 * margem)
	Dim lista As List = BaseDados.ListarLotes
	If lista.Size = 0 Then
		Painel.AddView(kit.CriarLabel("Ainda não gerou documentos. Comece em Novo lote.", 14, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), margem, 4dip, util, 40dip)
		Return
	End If
	Dim interior As B4XView = xui.CreatePanel("")
	interior.Color = Tema.TRANSPARENTE
	For i = 0 To lista.Size - 1
		DesenharLote(interior, lista.Get(i), margem, 4dip + i * 88dip, util)
	Next
	Painel.AddView(kit.CriarDeslizante(interior, Largura, lista.Size * 88dip + 12dip), 0, 0, Largura, Altura)
End Sub

Private Sub DesenharLote (Interior As B4XView, m As Map, Esquerda As Int, Topo As Int, Largura As Int)
	Dim c As B4XView = kit.CriarCartao(Tema.COR_CARTAO, Tema.COR_LINHA, 18dip)
	Interior.AddView(c, Esquerda, Topo, Largura, 76dip)
	Dim ficheiro As String = m.Get("ficheiro")
	Dim quando As Long = m.Get("criado_em")
	Dim total As Int = m.Get("total")
	Dim pasta As String = m.Get("pasta")
	c.AddView(kit.CriarIconeFormato(Biblioteca.FormatoDe(ficheiro), 42dip), 16dip, 17dip, 42dip, 42dip)
	c.AddView(kit.CriarLabel(m.Get("nome"), 15, Tema.COR_TEXTO, True, "BOTTOM", "LEFT"), 74dip, 10dip, Largura - 310dip, 28dip)
	c.AddView(kit.CriarLabel(Biblioteca.Plural(total, "documento", "documentos") & ", " & DateTime.Date(quando) & " às " & DateTime.Time(quando), 13, Tema.COR_TEXTO_SUAVE, False, "TOP", "LEFT"), 74dip, 40dip, Largura - 310dip, 26dip)
	If File.Exists(pasta, "") Then
		c.AddView(kit.CriarBotao(Me, "Abrir_Pasta", pasta, "Abrir pasta", Tema.IC_PASTA, "suave", 148dip, 40dip), Largura - 214dip, 18dip, 148dip, 40dip)
	Else
		c.AddView(kit.CriarLabel("Pasta não encontrada", 13, Tema.COR_ALERTA, False, "CENTER", "RIGHT"), Largura - 230dip, 18dip, 160dip, 40dip)
	End If
	c.AddView(kit.CriarBotaoIcone(Me, "Apagar_Lote", m.Get("id"), Tema.CORES_LIXO, Tema.LINHA_CORES, Tema.COR_PERIGO_FUNDO, 40dip, 40dip), Largura - 54dip, 18dip, 40dip, 40dip)
End Sub

Private Sub Abrir_Pasta (Pasta As Object)
	kit.AbrirPasta(Pasta)
End Sub

Private Sub Apagar_Lote (Id As Object)
	BaseDados.ApagarLote(Id)
	pagina.Redesenhar
	pagina.Avisar("Lote enviado para a Reciclagem. Os documentos continuam na pasta.")
End Sub
