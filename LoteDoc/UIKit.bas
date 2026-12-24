B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Cria os elementos visuais simples, sempre com o mesmo aspecto.
'Os painéis clicáveis são criados na própria página, porque os eventos chegam a quem os cria.
Sub Class_Globals
	Private xui As XUI
End Sub

Public Sub Initialize
End Sub

'AlinhamentoH: LEFT, CENTER ou RIGHT. AlinhamentoV: TOP, CENTER ou BOTTOM.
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

Public Sub CriarImagem (Ficheiro As String, Lado As Int) As B4XView
	Dim iv As ImageView
	iv.Initialize("")
	Dim x As B4XView = iv
	x.SetBitmap(xui.LoadBitmapResize(File.DirAssets, Ficheiro, Lado, Lado, True))
	Return x
End Sub
