B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Peças visuais do LoteDoc: textos, ícones, botões e cartões, sempre com o mesmo aspecto.
'Ao clicar numa peça, a sub "Acao" do objecto "Alvo" é chamada com o "Valor".
Sub Class_Globals
	Private xui As XUI
	#If B4J
	Private fx As JFX
	#End If
	Private Folha As B4XBitmap
	Private Guardados As Map
End Sub

Public Sub Initialize
	Folha = xui.LoadBitmap(File.DirAssets, "icones.png")
	Guardados.Initialize
End Sub

#Region Texto e ícones
'AlinhamentoV: TOP, CENTER ou BOTTOM. AlinhamentoH: LEFT, CENTER ou RIGHT.
Public Sub CriarLabel (Texto As String, Tamanho As Float, Cor As Int, Negrito As Boolean, AlinhamentoV As String, AlinhamentoH As String) As B4XView
	Dim l As Label
	l.Initialize("")
	#If B4J
	l.WrapText = True
	#End If
	Dim x As B4XView = l
	x.Text = Texto
	x.TextColor = Cor
	If Negrito Then
		x.Font = xui.CreateDefaultBoldFont(Tamanho)
	Else
		x.Font = xui.CreateDefaultFont(Tamanho)
	End If
	x.SetTextAlignment(AlinhamentoV, AlinhamentoH)
	Return x
End Sub

Public Sub CriarIcone (Coluna As Int, Linha As Int, Lado As Int) As B4XView
	Dim iv As ImageView
	iv.Initialize("")
	Dim x As B4XView = iv
	x.SetBitmap(ObterIcone(Coluna, Linha, Lado))
	Return x
End Sub

Private Sub ObterIcone (Coluna As Int, Linha As Int, Lado As Int) As B4XBitmap
	Dim chave As String = Coluna & "_" & Linha & "_" & Lado
	If Guardados.ContainsKey(chave) = False Then
		Dim recorte As B4XBitmap = Folha.Crop(Coluna * 96, Linha * 96, 96, 96)
		Guardados.Put(chave, recorte.Resize(Lado, Lado, True))
	End If
	Dim icone As B4XBitmap = Guardados.Get(chave)
	Return icone
End Sub

'Ícone a cores do formato: PPTX, DOCX, HTML ou XLSX.
Public Sub CriarIconeFormato (Formato As String, Lado As Int) As B4XView
	Dim coluna As Int = Tema.CORES_XLSX
	Select Formato
		Case "PPTX"
			coluna = 0
		Case "DOCX"
			coluna = 1
		Case "HTML"
			coluna = 2
	End Select
	Return CriarIcone(coluna, Tema.LINHA_CORES, Lado)
End Sub

Public Sub CriarImagem (Ficheiro As String, Lado As Int) As B4XView
	Dim iv As ImageView
	iv.Initialize("")
	Dim x As B4XView = iv
	x.SetBitmap(xui.LoadBitmapResize(File.DirAssets, Ficheiro, Lado, Lado, True))
	Return x
End Sub
#End Region

#Region Cartões e botões
Public Sub CriarCartao (Cor As Int, CorBorda As Int, Raio As Int) As B4XView
	Dim p As B4XView = xui.CreatePanel("")
	p.SetColorAndBorder(Cor, 1dip, CorBorda, Raio)
	Return p
End Sub

Public Sub CriarClicavel (Alvo As Object, Acao As String, Valor As Object, Fundo As Int, Realce As Int, Raio As Int) As B4XView
	Dim p As B4XView = xui.CreatePanel("Toque")
	Dim m As Map
	m.Initialize
	m.Put("alvo", Alvo)
	m.Put("acao", Acao)
	m.Put("valor", Valor)
	m.Put("fundo", Fundo)
	m.Put("realce", Realce)
	m.Put("raio", Raio)
	p.Tag = m
	p.SetColorAndBorder(Fundo, 0, Fundo, Raio)
	#If B4J
	Dim n As Node = p
	n.MouseCursor = fx.Cursors.HAND
	#End If
	Return p
End Sub

'Botão com texto e, se Icone for 0 ou mais, um ícone à esquerda.
Public Sub CriarBotao (Alvo As Object, Acao As String, Valor As Object, Texto As String, Icone As Int, Estilo As String, Largura As Int, Altura As Int) As B4XView
	Dim fundo As Int = Tema.COR_AGUA
	Dim realce As Int = Tema.COR_AGUA_REALCE
	Dim cor As Int = Tema.COR_PRIMARIA
	Dim linha As Int = Tema.LINHA_PRIMARIA
	Select Estilo
		Case "principal"
			fundo = Tema.COR_PRIMARIA
			realce = Tema.COR_PRIMARIA_REALCE
			cor = Tema.COR_BRANCO
			linha = Tema.LINHA_BRANCA
		Case "destaque"
			fundo = Tema.COR_DESTAQUE
			realce = Tema.COR_DESTAQUE_REALCE
			cor = Tema.COR_TEXTO
			linha = Tema.LINHA_ESCURA
	End Select
	Dim p As B4XView = CriarClicavel(Alvo, Acao, Valor, fundo, realce, Altura / 2)
	If Icone >= 0 Then
		p.AddView(CriarIcone(Icone, linha, 18dip), 16dip, (Altura - 18dip) / 2, 18dip, 18dip)
		p.AddView(CriarLabel(Texto, 14, cor, True, "CENTER", "LEFT"), 42dip, 0, Largura - 50dip, Altura)
	Else
		p.AddView(CriarLabel(Texto, 14, cor, True, "CENTER", "CENTER"), 8dip, 0, Largura - 16dip, Altura)
	End If
	Return p
End Sub

Public Sub CriarBotaoIcone (Alvo As Object, Acao As String, Valor As Object, Coluna As Int, Linha As Int, Realce As Int, Largura As Int, Altura As Int) As B4XView
	Dim p As B4XView = CriarClicavel(Alvo, Acao, Valor, Tema.TRANSPARENTE, Realce, 10dip)
	p.AddView(CriarIcone(Coluna, Linha, 18dip), (Largura - 18dip) / 2, (Altura - 18dip) / 2, 18dip, 18dip)
	Return p
End Sub

'Coloca Interior numa área com deslocamento vertical.
Public Sub CriarDeslizante (Interior As B4XView, Largura As Int, AlturaInterior As Int) As B4XView
	#If B4J
	Dim sp As ScrollPane
	sp.Initialize("")
	sp.SetHScrollVisibility("NEVER")
	Interior.SetLayoutAnimated(0, 0, 0, Largura, AlturaInterior)
	sp.InnerNode = Interior
	Dim resultado As B4XView = sp
	Return resultado
	#Else
	Dim sv As ScrollView
	sv.Initialize(AlturaInterior)
	Dim x As B4XView = sv.Panel
	x.Color = Tema.TRANSPARENTE
	x.AddView(Interior, 0, 0, Largura, AlturaInterior)
	Dim resultado As B4XView = sv
	Return resultado
	#End If
End Sub
#End Region

#Region Eventos
#If B4J
Private Sub Toque_MouseClicked (EventData As MouseEvent)
#Else
Private Sub Toque_Click
#End If
	Dim p As B4XView = Sender
	Dim m As Map = p.Tag
	CallSub2(m.Get("alvo"), m.Get("acao"), m.Get("valor"))
End Sub

#If B4J
Private Sub Toque_MouseEntered (EventData As MouseEvent)
	Dim p As B4XView = Sender
	Pintar(p, "realce")
End Sub

Private Sub Toque_MouseExited (EventData As MouseEvent)
	Dim p As B4XView = Sender
	Pintar(p, "fundo")
End Sub

Private Sub Pintar (p As B4XView, Chave As String)
	Dim m As Map = p.Tag
	Dim cor As Int = m.Get(Chave)
	Dim raio As Int = m.Get("raio")
	p.SetColorAndBorder(cor, 0, cor, raio)
End Sub
#End If
#End Region

'Troca as cores de uma peça criada com CriarClicavel.
Public Sub MudarCores (Peca As B4XView, Fundo As Int, Realce As Int)
	Dim m As Map = Peca.Tag
	m.Put("fundo", Fundo)
	m.Put("realce", Realce)
	Dim raio As Int = m.Get("raio")
	Peca.SetColorAndBorder(Fundo, 0, Fundo, raio)
End Sub

'Só no PC: abre a pasta no Explorador do Windows.
Public Sub AbrirPasta (Pasta As String)
	#If B4J
	fx.ShowExternalDocument(File.GetUri(Pasta, ""))
	#End If
End Sub

Public Sub AbrirEndereco (Endereco As String)
	#If B4J
	fx.ShowExternalDocument(Endereco)
	#Else
	Dim i As Intent
	i.Initialize(i.ACTION_VIEW, Endereco)
	StartActivity(i)
	#End If
End Sub
