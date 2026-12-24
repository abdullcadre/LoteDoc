B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Visual parts of LoteDoc: texts, icons, buttons, cards and fields, always with the same look.
'When a part is clicked, the sub "Action" of the object "Target" is called with "Value".
Sub Class_Globals
	Private xui As XUI
	#If B4J
	Private fx As JFX
	#End If
	Private Sheet As B4XBitmap
	Private Cache As Map
	Private LastField As B4XView
End Sub

Public Sub Initialize
	Sheet = xui.LoadBitmap(File.DirAssets, "icons.png")
	Cache.Initialize
End Sub

#Region Text and images
'AlignV: TOP, CENTER or BOTTOM. AlignH: LEFT, CENTER or RIGHT.
Public Sub CreateLabel (Text As String, Size As Float, Color As Int, Bold As Boolean, AlignV As String, AlignH As String) As B4XView
	Dim l As Label
	l.Initialize("")
	#If B4J
	l.WrapText = True
	#End If
	Dim x As B4XView = l
	x.Text = Text
	x.TextColor = Color
	If Bold Then
		x.Font = xui.CreateDefaultBoldFont(Size)
	Else
		x.Font = xui.CreateDefaultFont(Size)
	End If
	x.SetTextAlignment(AlignV, AlignH)
	Return x
End Sub

Public Sub CreateIcon (Column As Int, Row As Int, Side As Int) As B4XView
	Dim key As String = Column & "_" & Row & "_" & Side
	If Cache.ContainsKey(key) = False Then
		'Twice the size, to stay sharp on high-density screens
		Dim cell As B4XBitmap = Sheet.Crop(Column * 96, Row * 96, 96, 96)
		Cache.Put(key, cell.Resize(Min(96, Side * 2), Min(96, Side * 2), True))
	End If
	Dim icon As B4XBitmap = Cache.Get(key)
	Return ShowBitmap(icon)
End Sub

Private Sub ShowBitmap (Bitmap As B4XBitmap) As B4XView
	Dim iv As ImageView
	iv.Initialize("")
	Dim x As B4XView = iv
	x.SetBitmap(Bitmap)
	Return x
End Sub

'Coloured icon of the format: PPTX, DOCX, HTML, XLSX, PDF or ZIP.
Public Sub CreateFormatIcon (Format As String, Side As Int) As B4XView
	Dim column As Int = 3
	Select Format
		Case "PPTX"
			column = 0
		Case "DOCX"
			column = 1
		Case "HTML"
			column = 2
		Case "PDF"
			column = 6
		Case "ZIP"
			column = 7
	End Select
	Return CreateIcon(column, Theme.ROW_COLOR, Side)
End Sub

Public Sub CreateImage (FileName As String, Side As Int) As B4XView
	Return ShowBitmap(xui.LoadBitmapResize(File.DirAssets, FileName, Side * 2, Side * 2, True))
End Sub

'Adds the picture to Parent, centred in the given area and with its proportions kept.
Public Sub AddPicture (Parent As B4XView, FileName As String, Left As Int, Top As Int, Width As Int, Height As Int)
	If Cache.ContainsKey(FileName) = False Then Cache.Put(FileName, xui.LoadBitmap(File.DirAssets, FileName))
	Dim bmp As B4XBitmap = Cache.Get(FileName)
	Dim scale As Double = Min(Width / bmp.Width, Height / bmp.Height)
	Dim w As Int = bmp.Width * scale
	Dim h As Int = bmp.Height * scale
	Parent.AddView(ShowBitmap(bmp), Left + (Width - w) / 2, Top + (Height - h) / 2, w, h)
End Sub
#End Region

#Region Cards and buttons
Public Sub CreatePanel (Color As Int) As B4XView
	Dim p As B4XView = xui.CreatePanel("")
	p.Color = Color
	Return p
End Sub

Public Sub CreateCard (Color As Int, BorderColor As Int, Radius As Int) As B4XView
	Dim p As B4XView = xui.CreatePanel("")
	p.SetColorAndBorder(Color, 1dip, BorderColor, Radius)
	Return p
End Sub

Public Sub CreateClickable (Target As Object, Action As String, Value As Object, Color As Int, HoverColor As Int, BorderColor As Int, Radius As Int) As B4XView
	Dim p As B4XView = xui.CreatePanel("Touch")
	Dim m As Map
	m.Initialize
	m.Put("target", Target)
	m.Put("action", Action)
	m.Put("value", Value)
	m.Put("radius", Radius)
	p.Tag = m
	SetColors(p, Color, HoverColor, BorderColor)
	#If B4J
	Dim n As Node = p
	n.MouseCursor = fx.Cursors.HAND
	#End If
	Return p
End Sub

'Changes the colours of a part made with CreateClickable.
Public Sub SetColors (Part As B4XView, Color As Int, HoverColor As Int, BorderColor As Int)
	Dim m As Map = Part.Tag
	m.Put("color", Color)
	m.Put("hover", HoverColor)
	m.Put("border", BorderColor)
	Paint(Part, "color")
End Sub

Private Sub Paint (Part As B4XView, Key As String)
	Dim m As Map = Part.Tag
	Dim c As Int = m.Get(Key)
	Dim border As Int = m.Get("border")
	Dim radius As Int = m.Get("radius")
	Dim size As Int = 1dip
	If border = Theme.CLEAR Then
		size = 0
		border = c
	End If
	Part.SetColorAndBorder(c, size, border, radius)
End Sub

'Style: primary, soft or outline. Icon -1 means no icon.
Public Sub CreateButton (Target As Object, Action As String, Value As Object, Text As String, Icon As Int, Style As String, Width As Int, Height As Int) As B4XView
	Dim back As Int = Theme.AccentSoft
	Dim hover As Int = Theme.AccentSoftHover
	Dim border As Int = Theme.CLEAR
	Dim color As Int = Theme.Accent
	Dim row As Int = Theme.RowAccent
	Select Style
		Case "primary"
			back = Theme.PRIMARY
			hover = Theme.PRIMARY_HOVER
			color = Theme.WHITE
			row = Theme.ROW_WHITE
		Case "outline"
			back = Theme.Surface
			hover = Theme.SurfaceHover
			border = Theme.Line
			color = Theme.TextMain
			row = Theme.RowText
	End Select
	Dim p As B4XView = CreateClickable(Target, Action, Value, back, hover, border, 8dip)
	If Icon >= 0 Then
		p.AddView(CreateIcon(Icon, row, 18dip), 14dip, (Height - 18dip) / 2, 18dip, 18dip)
		p.AddView(CreateLabel(Text, 14, color, True, "CENTER", "LEFT"), 40dip, 0, Width - 46dip, Height)
	Else
		p.AddView(CreateLabel(Text, 14, color, True, "CENTER", "CENTER"), 6dip, 0, Width - 12dip, Height)
	End If
	Return p
End Sub

Public Sub CreateIconButton (Target As Object, Action As String, Value As Object, Column As Int, Row As Int, HoverColor As Int, Width As Int, Height As Int) As B4XView
	Dim p As B4XView = CreateClickable(Target, Action, Value, Theme.CLEAR, HoverColor, Theme.CLEAR, 8dip)
	p.AddView(CreateIcon(Column, Row, 18dip), (Width - 18dip) / 2, (Height - 18dip) / 2, 18dip, 18dip)
	Return p
End Sub

'Rounded choice buttons in a row. Items is a list of Array As String(value, text).
Public Sub AddPills (Parent As B4XView, Target As Object, Action As String, Items As List, Selected As String, Left As Int, Top As Int, ItemWidth As Int)
	For i = 0 To Items.Size - 1
		Dim item() As String = Items.Get(i)
		Dim active As Boolean = (item(0) = Selected)
		Dim back As Int = Theme.Surface
		Dim hover As Int = Theme.SurfaceHover
		Dim border As Int = Theme.Line
		Dim color As Int = Theme.TextMuted
		If active Then
			back = Theme.AccentSoft
			hover = Theme.AccentSoft
			border = Theme.AccentSoft
			color = Theme.Accent
		End If
		Dim p As B4XView = CreateClickable(Target, Action, item(0), back, hover, border, 18dip)
		p.AddView(CreateLabel(item(1), 13, color, True, "CENTER", "CENTER"), 4dip, 0, ItemWidth - 8dip, 36dip)
		Parent.AddView(p, Left + i * (ItemWidth + 8dip), Top, ItemWidth, 36dip)
	Next
End Sub

'Two or more options side by side in the same box. Items is a list of Array As String(value, text, icon).
Public Sub AddSegments (Parent As B4XView, Target As Object, Action As String, Items As List, Selected As String, Left As Int, Top As Int, ItemWidth As Int, Height As Int)
	Dim box As B4XView = CreateCard(Theme.SurfaceSoft, Theme.Line, 10dip)
	Parent.AddView(box, Left, Top, Items.Size * ItemWidth + 8dip, Height)
	For i = 0 To Items.Size - 1
		Dim item() As String = Items.Get(i)
		Dim active As Boolean = (item(0) = Selected)
		Dim back As Int = Theme.SurfaceSoft
		Dim hover As Int = Theme.SurfaceHover
		Dim color As Int = Theme.TextMuted
		Dim row As Int = Theme.ROW_GREY
		If active Then
			back = Theme.AccentSoft
			hover = Theme.AccentSoft
			color = Theme.Accent
			row = Theme.RowAccent
		End If
		Dim p As B4XView = CreateClickable(Target, Action, item(0), back, hover, Theme.CLEAR, 7dip)
		Dim icon As Int = item(2)
		If item(1) = "" Then
			p.AddView(CreateIcon(icon, row, 18dip), (ItemWidth - 18dip) / 2, (Height - 26dip) / 2, 18dip, 18dip)
		Else
			p.AddView(CreateIcon(icon, row, 18dip), 16dip, (Height - 26dip) / 2, 18dip, 18dip)
			p.AddView(CreateLabel(item(1), 14, color, True, "CENTER", "LEFT"), 44dip, 0, ItemWidth - 50dip, Height - 8dip)
		End If
		box.AddView(p, 4dip + i * ItemWidth, 4dip, ItemWidth, Height - 8dip)
	Next
End Sub

'Dashed area that receives files.
Public Sub CreateDropZone (Target As Object, Action As String, Value As Object) As B4XView
	#If B4J
	Dim p As B4XView = CreateClickable(Target, Action, Value, Theme.CLEAR, Theme.CLEAR, Theme.CLEAR, 14dip)
	Dim m As Map = p.Tag
	m.Put("fixed", True)
	Dim jo As JavaObject = p
	jo.RunMethod("setStyle", Array(""))
	Dim n As Node = p
	If Theme.Dark Then
		n.StyleClasses.Add("drop-zone-dark")
	Else
		n.StyleClasses.Add("drop-zone")
	End If
	Return p
	#Else
	Return CreateClickable(Target, Action, Value, Theme.SurfaceSoft, Theme.SurfaceHover, Theme.Line, 14dip)
	#End If
End Sub

'Puts Content in an area with vertical scrolling.
Public Sub CreateScroll (Content As B4XView, Width As Int, ContentHeight As Int) As B4XView
	#If B4J
	Dim sp As ScrollPane
	sp.Initialize("")
	sp.SetHScrollVisibility("NEVER")
	Content.SetLayoutAnimated(0, 0, 0, Width, ContentHeight)
	sp.InnerNode = Content
	Dim result As B4XView = sp
	Return result
	#Else
	Dim sv As ScrollView
	sv.Initialize(ContentHeight)
	Dim x As B4XView = sv.Panel
	x.Color = Theme.CLEAR
	x.AddView(Content, 0, 0, Width, ContentHeight)
	Dim result As B4XView = sv
	Return result
	#End If
End Sub

'Floating menu. Items is a list of Map: action, value, text, icon, row and color.
Public Sub ShowMenu (Parent As B4XView, Target As Object, Items As List, Right As Int, Top As Int)
	Dim shade As B4XView = CreateClickable(Me, "Close_Menu", "", Theme.CLEAR, Theme.CLEAR, Theme.CLEAR, 0)
	Dim width As Int = 236dip
	Dim height As Int = Items.Size * 42dip + 12dip
	Dim box As B4XView = CreateCard(Theme.Surface, Theme.Line, 12dip)
	Parent.AddView(shade, 0, 0, Parent.Width, Parent.Height)
	Parent.AddView(box, Max(8dip, Right - width), Max(4dip, Min(Top, Parent.Height - height - 14dip)), width, height)
	Dim closer As Map
	closer.Initialize
	closer.Put("shade", shade)
	closer.Put("box", box)
	Dim shadeTag As Map = shade.Tag
	shadeTag.Put("value", closer)
	For i = 0 To Items.Size - 1
		Dim m As Map = Items.Get(i)
		Dim choice As Map
		choice.Initialize
		choice.Put("target", Target)
		choice.Put("action", m.Get("action"))
		choice.Put("value", m.Get("value"))
		choice.Put("closer", closer)
		Dim p As B4XView = CreateClickable(Me, "Choose_Menu", choice, Theme.Surface, Theme.SurfaceHover, Theme.CLEAR, 8dip)
		box.AddView(p, 6dip, 6dip + i * 42dip, width - 12dip, 42dip)
		p.AddView(CreateIcon(m.Get("icon"), m.Get("row"), 18dip), 12dip, 12dip, 18dip, 18dip)
		p.AddView(CreateLabel(m.Get("text"), 14, m.Get("color"), False, "CENTER", "LEFT"), 42dip, 0, width - 60dip, 42dip)
	Next
End Sub

Private Sub Close_Menu (Closer As Object)
	Dim m As Map = Closer
	Dim shade As B4XView = m.Get("shade")
	Dim box As B4XView = m.Get("box")
	shade.RemoveViewFromParent
	box.RemoveViewFromParent
End Sub

Private Sub Choose_Menu (Choice As Object)
	Dim m As Map = Choice
	Close_Menu(m.Get("closer"))
	CallSub2(m.Get("target"), m.Get("action"), m.Get("value"))
End Sub
#End Region

#Region Fields
'Text field. While typing, the sub "Action" of "Target" is called with (Value, text).
Public Sub CreateField (Target As Object, Action As String, Value As Object, Text As String, MultiLine As Boolean) As B4XView
	Dim x As B4XView
	#If B4J
	If MultiLine Then
		Dim area As TextArea
		area.Initialize("Field")
		area.WrapText = True
		x = area
	Else
		Dim field As TextField
		field.Initialize("Field")
		x = field
	End If
	#Else
	Dim field As EditText
	field.Initialize("Field")
	field.SingleLine = Not(MultiLine)
	x = field
	#End If
	Dim m As Map
	m.Initialize
	m.Put("target", Target)
	m.Put("action", Action)
	m.Put("value", Value)
	x.Font = xui.CreateDefaultFont(14)
	x.TextColor = Theme.TextMain
	x.SetColorAndBorder(Theme.SurfaceSoft, 1dip, Theme.Line, 8dip)
	x.Text = Text
	x.Tag = m
	Return x
End Sub

Private Sub Field_TextChanged (Old As String, New As String)
	Dim x As B4XView = Sender
	If x.Tag Is Map Then
		Dim m As Map = x.Tag
		CallSub3(m.Get("target"), m.Get("action"), m.Get("value"), New)
	End If
End Sub

Private Sub Field_FocusChanged (HasFocus As Boolean)
	Dim x As B4XView = Sender
	If HasFocus Then LastField = x
	If HasFocus Then
		x.SetColorAndBorder(Theme.SurfaceSoft, 1dip, Theme.Accent, 8dip)
	Else
		x.SetColorAndBorder(Theme.SurfaceSoft, 1dip, Theme.Line, 8dip)
	End If
End Sub

Public Sub ForgetField
	Dim none As B4XView
	LastField = none
End Sub

'Inserts Text at the cursor of the last field used. Returns False if there is none.
Public Sub InsertInField (Text As String) As Boolean
	If LastField.IsInitialized = False Then Return False
	Dim before As String = LastField.Text
	Dim p As Int = Max(0, Min(before.Length, LastField.SelectionStart))
	LastField.Text = before.SubString2(0, p) & Text & before.SubString(p)
	LastField.RequestFocus
	LastField.SetSelection(p + Text.Length, 0)
	Return True
End Sub
#End Region

#Region Events
#If B4J
Private Sub Touch_MouseClicked (EventData As MouseEvent)
#Else
Private Sub Touch_Click
#End If
	Dim p As B4XView = Sender
	Dim m As Map = p.Tag
	CallSub2(m.Get("target"), m.Get("action"), m.Get("value"))
End Sub

#If B4J
Private Sub Touch_MouseEntered (EventData As MouseEvent)
	Dim p As B4XView = Sender
	Dim m As Map = p.Tag
	If m.ContainsKey("fixed") = False Then Paint(p, "hover")
End Sub

Private Sub Touch_MouseExited (EventData As MouseEvent)
	Dim p As B4XView = Sender
	Dim m As Map = p.Tag
	If m.ContainsKey("fixed") = False Then Paint(p, "color")
End Sub
#End If
#End Region

#Region Other programs
'PC only: opens a file or folder in the program Windows uses for it.
Public Sub OpenExternal (Folder As String, FileName As String)
	#If B4J
	fx.ShowExternalDocument(File.GetUri(Folder, FileName))
	#End If
End Sub

Public Sub OpenLink (Url As String)
	#If B4J
	fx.ShowExternalDocument(Url)
	#Else
	Dim i As Intent
	i.Initialize(i.ACTION_VIEW, Url)
	StartActivity(i)
	#End If
End Sub
#End Region
