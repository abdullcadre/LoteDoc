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
	Private LastClicked As B4XView
	Private mRoot As B4XView
	Private MenuShade As B4XView
	Private MenuBox As B4XView
	Public ShiftDown As Boolean
	#If B4A
	'The page, which opens files and copies texts
	Private mOwner As Object
	#End If
End Sub

#If B4A
Public Sub SetOwner (Owner As Object)
	mOwner = Owner
End Sub
#End If

Public Sub Initialize
	Sheet = xui.LoadBitmap(File.DirAssets, "icons.png")
	Cache.Initialize
End Sub

'Menus open over everything inside this view.
Public Sub SetRoot (RootView As B4XView)
	mRoot = RootView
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
	#If B4A
	'On narrow screens, or with the large letters of Android, the text gets smaller instead of being cut. The last number is the unit, sp
	Dim biggest As Int = Size
	Dim native As JavaObject = x
	If biggest > 9 Then native.RunMethod("setAutoSizeTextTypeUniformWithConfiguration", Array(9, biggest, 1, 2))
	#End If
	#If B4J
	'So every line is centred, not only the block of text
	If AlignH = "CENTER" Then
		Dim jo As JavaObject = x
		jo.RunMethod("setTextAlignment", Array("CENTER"))
	End If
	#End If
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
	#If B4A
	'Android would show it in its own size and cut the rest. The callers already give the view the proportions of the picture
	iv.Gravity = Gravity.FILL
	#End If
	Return x
End Sub

'Coloured icon of the format: PPTX, DOCX, HTML, XLSX, PDF, ZIP or PNG.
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
		Case "PNG"
			column = 8
	End Select
	Return CreateIcon(column, Theme.ROW_COLOR, Side)
End Sub

Public Sub CreateImage (FileName As String, Side As Int) As B4XView
	Return ShowBitmap(xui.LoadBitmapResize(File.DirAssets, FileName, Side * 2, Side * 2, True))
End Sub

'Adds the picture to Parent, centred in the given area and with its proportions kept.
Public Sub AddPicture (Parent As B4XView, FileName As String, Folder As String, Left As Int, Top As Int, Width As Int, Height As Int)
	If Cache.ContainsKey(FileName) = False Then Cache.Put(FileName, xui.LoadBitmap(Folder, FileName))
	AddBitmap(Parent, Cache.Get(FileName), Left, Top, Width, Height)
End Sub

Public Sub AddBitmap (Parent As B4XView, Picture As B4XBitmap, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim scale As Double = Min(Width / Picture.Width, Height / Picture.Height)
	Dim w As Int = Picture.Width * scale
	Dim h As Int = Picture.Height * scale
	Parent.AddView(ShowBitmap(Picture), Left + (Width - w) / 2, Top + (Height - h) / 2, w, h)
End Sub

'Without keeping it in memory, for pictures that are used only once.
Public Sub LoadPicture (Folder As String, FileName As String) As B4XBitmap
	Return xui.LoadBitmap(Folder, FileName)
End Sub
#End Region

#Region Empty states
'What to show where there is nothing: picture, title, explanation and what to do next.
'Buttons is a list of Array As Object(target, action, value, text, icon, style).
Public Sub AddEmptyState (Parent As B4XView, Width As Int, Height As Int, Icon As Int, Title As String, Text As String, Buttons As List)
	Dim small As Boolean = (Height < 330dip)
	Dim pictureHeight As Int = 186dip
	If small Then pictureHeight = 122dip
	Dim total As Int = pictureHeight + 84dip
	If Buttons.Size > 0 Then total = total + 54dip
	Dim content As B4XView = CreatePanel(Theme.CLEAR)
	Dim middle As Int = Width / 2
	Dim top As Int = Max(0, (Height - total) / 2)
	Dim centre As Int = top + pictureHeight / 2

	'Rings that fade away from the centre
	Dim rings() As Int = Array As Int(48dip, 82dip, 116dip, 152dip, 190dip)
	Dim strength() As Double = Array As Double(1, 0.85, 0.65, 0.45, 0.28)
	Dim last As Int = rings.Length - 1
	If small Then last = 1
	For i = last To 0 Step -1
		Dim r As Int = rings(i)
		content.AddView(CreateCard(Theme.CLEAR, Blend(Theme.Line, Theme.Surface, strength(i)), r), middle - r, centre - r, 2 * r, 2 * r)
	Next

	If small = False And Width >= 400dip Then
		AddFloating(content, CreateIcon(Theme.IC_FOLDER, Theme.ROW_GREY, 16dip), 16dip, middle - 148dip, centre - 46dip, 32dip)
		AddFloating(content, CreateIcon(Theme.IC_PRINT, Theme.ROW_GREY, 16dip), 16dip, middle - 142dip, centre + 54dip, 32dip)
		AddFloating(content, CreateIcon(Theme.IC_STAR, Theme.ROW_GREY, 16dip), 16dip, middle + 148dip, centre - 34dip, 32dip)
		AddFloating(content, CreateIcon(Theme.IC_MAIL, Theme.ROW_GREY, 16dip), 16dip, middle + 142dip, centre + 48dip, 32dip)
	End If
	AddFloating(content, CreateFormatIcon("DOCX", 22dip), 22dip, middle - 48dip, centre - 66dip, 40dip)
	AddFloating(content, CreateFormatIcon("XLSX", 22dip), 22dip, middle + 76dip, centre - 30dip, 40dip)
	AddFloating(content, CreateFormatIcon("PPTX", 22dip), 22dip, middle - 76dip, centre + 32dip, 40dip)

	Dim centreTile As B4XView = CreateCard(Theme.PRIMARY, Theme.PRIMARY, 16dip)
	content.AddView(centreTile, middle - 29dip, centre - 29dip, 58dip, 58dip)
	centreTile.AddView(CreateIcon(Icon, Theme.ROW_WHITE, 28dip), 15dip, 15dip, 28dip, 28dip)

	Dim textWidth As Int = Min(400dip, Width - 32dip)
	Dim y As Int = top + pictureHeight
	content.AddView(CreateLabel(Title, 17, Theme.TextMain, True, "CENTER", "CENTER"), 16dip, y, Width - 32dip, 28dip)
	content.AddView(CreateLabel(Text, 14, Theme.TextMuted, False, "TOP", "CENTER"), middle - textWidth / 2, y + 32dip, textWidth, 44dip)

	Dim rowWidth As Int = 0
	For i = 0 To Buttons.Size - 1
		Dim item() As Object = Buttons.Get(i)
		rowWidth = rowWidth + ButtonWidth(item(3), item(4))
		If i > 0 Then rowWidth = rowWidth + 10dip
	Next
	Dim x As Int = middle - rowWidth / 2
	For i = 0 To Buttons.Size - 1
		Dim item() As Object = Buttons.Get(i)
		Dim w As Int = ButtonWidth(item(3), item(4))
		content.AddView(CreateButton(item(0), item(1), item(2), item(3), item(4), item(5), w, 42dip), x, y + 90dip, w, 42dip)
		x = x + w + 10dip
	Next
	'The scroll area also cuts the rings at the edges
	Parent.AddView(CreateScroll(content, Width, Max(Height, total)), 0, 0, Width, Height)
End Sub

Private Sub AddFloating (Parent As B4XView, Icon As B4XView, IconSide As Int, CentreX As Int, CentreY As Int, Side As Int)
	Dim tile As B4XView = CreateCard(Theme.SurfaceSoft, Theme.Surface, 10dip)
	Parent.AddView(tile, CentreX - Side / 2, CentreY - Side / 2, Side, Side)
	tile.AddView(Icon, (Side - IconSide) / 2, (Side - IconSide) / 2, IconSide, IconSide)
End Sub

Private Sub ButtonWidth (Text As String, Icon As Int) As Int
	Dim w As Int = 44dip + Text.Length * 7.8dip
	If Icon >= 0 Then w = w + 26dip
	Return w
End Sub

'Part 1 gives Front, part 0 gives Back.
Private Sub Blend (Front As Int, Back As Int, Part As Double) As Int
	Dim result(3) As Int
	For i = 0 To 2
		Dim move As Int = 16 - i * 8
		Dim a As Int = Bit.And(Bit.UnsignedShiftRight(Front, move), 255)
		Dim b As Int = Bit.And(Bit.UnsignedShiftRight(Back, move), 255)
		result(i) = b + (a - b) * Part
	Next
	Return xui.Color_RGB(result(0), result(1), result(2))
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

'Action called with the right mouse button.
Public Sub SetRightClick (Part As B4XView, Action As String)
	Dim m As Map = Part.Tag
	m.Put("right_action", Action)
End Sub

'Button with a text and a down arrow, for opening a menu.
Public Sub CreateDropDown (Target As Object, Action As String, Value As Object, Text As String, Icon As Int, Width As Int, Height As Int) As B4XView
	Dim p As B4XView = CreateClickable(Target, Action, Value, Theme.Surface, Theme.SurfaceHover, Theme.Line, 8dip)
	Dim left As Int = 12dip
	If Icon >= 0 Then
		p.AddView(CreateIcon(Icon, Theme.RowText, 16dip), 12dip, (Height - 16dip) / 2, 16dip, 16dip)
		left = 36dip
	End If
	p.AddView(CreateLabel(Text, 13, Theme.TextMain, True, "CENTER", "LEFT"), left, 0, Width - left - 28dip, Height)
	p.AddView(CreateIcon(Theme.IC_DOWN, Theme.RowText, 14dip), Width - 24dip, (Height - 14dip) / 2, 14dip, 14dip)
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
'The icon is a number of Theme or the coloured icon of a format: PDF, PPTX, ZIP... or two of them: PDF+PPTX.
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
		Dim icon As Int = 0
		If IsNumber(item(2)) Then icon = item(2)
		If IsNumber(item(2)) = False Then
			Dim formats() As String = Regex.Split("\+", item(2))
			For f = 0 To formats.Length - 1
				p.AddView(CreateFormatIcon(formats(f), 24dip), 12dip + f * 26dip, (Height - 32dip) / 2, 24dip, 24dip)
			Next
			Dim textLeft As Int = 18dip + formats.Length * 26dip
			p.AddView(CreateLabel(item(1), 13, color, True, "CENTER", "LEFT"), textLeft, 0, ItemWidth - textLeft - 4dip, Height - 8dip)
		Else If icon < 0 Then
			p.AddView(CreateLabel(item(1), 13, color, True, "CENTER", "CENTER"), 4dip, 0, ItemWidth - 8dip, Height - 8dip)
		Else If item(1) = "" Then
			p.AddView(CreateIcon(icon, row, 18dip), (ItemWidth - 18dip) / 2, (Height - 26dip) / 2, 18dip, 18dip)
		Else
			p.AddView(CreateIcon(icon, row, 18dip), 14dip, (Height - 26dip) / 2, 18dip, 18dip)
			p.AddView(CreateLabel(item(1), 13, color, True, "CENTER", "LEFT"), 40dip, 0, ItemWidth - 44dip, Height - 8dip)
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

'Floating menu below the last part clicked. Items is a list made with MenuItem.
'On choosing, calls Action of Target with the value of the item.
Public Sub ShowMenu (Target As Object, Items As List)
	CloseMenu
	Dim width As Int = 260dip
	Dim full As Int = Items.Size * 40dip
	Dim height As Int = Min(full, Min(400dip, mRoot.Height - 80dip)) + 12dip
	Dim place() As Int = PlaceOf(LastClicked)
	Dim left As Int = Max(8dip, Min(mRoot.Width - width - 8dip, place(0) + place(2) - width))
	If place(2) > width Then left = place(0)
	Dim top As Int = place(1) + place(3) + 4dip
	If top + height > mRoot.Height - 8dip Then top = Max(8dip, place(1) - height - 4dip)
	MenuShade = CreateClickable(Me, "Close_Menu", "", Theme.CLEAR, Theme.CLEAR, Theme.CLEAR, 0)
	mRoot.AddView(MenuShade, 0, 0, mRoot.Width, mRoot.Height)
	MenuBox = CreateCard(Theme.Surface, Theme.Line, 12dip)
	mRoot.AddView(MenuBox, left, top, width, height)
	Dim content As B4XView = CreatePanel(Theme.CLEAR)
	For i = 0 To Items.Size - 1
		Dim m As Map = Items.Get(i)
		m.Put("target", Target)
		Dim p As B4XView = CreateClickable(Me, "Choose_Menu", m, Theme.Surface, Theme.SurfaceHover, Theme.CLEAR, 8dip)
		content.AddView(p, 6dip, i * 40dip, width - 14dip, 40dip)
		p.AddView(CreateIcon(m.Get("icon"), m.Get("row"), 18dip), 12dip, 11dip, 18dip, 18dip)
		p.AddView(CreateLabel(m.Get("text"), 14, m.Get("color"), False, "CENTER", "LEFT"), 42dip, 0, width - 64dip, 40dip)
	Next
	MenuBox.AddView(CreateScroll(content, width - 2dip, full), 1dip, 6dip, width - 2dip, height - 12dip)
End Sub

Public Sub MenuItem (Action As String, Value As Object, Text As String, Icon As Int) As Map
	Dim m As Map
	m.Initialize
	m.Put("action", Action)
	m.Put("value", Value)
	m.Put("text", Text)
	m.Put("icon", Icon)
	m.Put("row", Theme.RowText)
	m.Put("color", Theme.TextMain)
	Return m
End Sub

'Menu item in red, for deleting.
Public Sub DangerItem (Action As String, Value As Object, Text As String) As Map
	Dim m As Map = MenuItem(Action, Value, Text, Theme.COLOR_TRASH)
	m.Put("row", Theme.ROW_COLOR)
	m.Put("color", Theme.Accent)
	Return m
End Sub

'Left, top, width and height of a part, inside mRoot.
Private Sub PlaceOf (Part As B4XView) As Int()
	Dim place() As Int = Array As Int(mRoot.Width / 2, 120dip, 0, 0)
	If Part.IsInitialized Then
		Dim jo As JavaObject = Part
		#If B4J
		Dim point As JavaObject = jo.RunMethodJO("localToScene", Array(0.0, 0.0))
		place(0) = point.RunMethod("getX", Null)
		place(1) = point.RunMethod("getY", Null)
		#Else
		Dim a(2) As Int
		jo.RunMethod("getLocationInWindow", Array(a))
		Dim b(2) As Int
		Dim joRoot As JavaObject = mRoot
		joRoot.RunMethod("getLocationInWindow", Array(b))
		place(0) = a(0) - b(0)
		place(1) = a(1) - b(1)
		#End If
		place(2) = Part.Width
		place(3) = Part.Height
	End If
	Return place
End Sub

'Returns False if there was no menu open.
Public Sub CloseMenu As Boolean
	If MenuBox.IsInitialized = False Then Return False
	MenuShade.RemoveViewFromParent
	MenuBox.RemoveViewFromParent
	Dim none As B4XView
	MenuBox = none
	Return True
End Sub

Private Sub Close_Menu (Value As Object)
	CloseMenu
End Sub

Private Sub Choose_Menu (Choice As Object)
	Dim m As Map = Choice
	CloseMenu
	CallSub2(m.Get("target"), m.Get("action"), m.Get("value"))
End Sub

'Text shown when the mouse stops over a part (PC only). Returns the same part.
Public Sub Tip (Part As B4XView, Text As String) As B4XView
	#If B4J
	Dim t As JavaObject
	t.InitializeNewInstance("javafx.scene.control.Tooltip", Array(Text))
	Dim duration As JavaObject
	duration.InitializeStatic("javafx.util.Duration")
	t.RunMethod("setShowDelay", Array(duration.RunMethod("millis", Array(350.0))))
	t.RunMethod("setWrapText", Array(True))
	t.RunMethod("setMaxWidth", Array(420.0))
	t.RunMethod("install", Array(Part, t))
	#End If
	Return Part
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
	#If B4A
	PadField(x, 12dip)
	#End If
	Return x
End Sub

#If B4A
'Space between the border and the text. Without it, Android starts the text at the border.
Public Sub PadField (Field As B4XView, LeftSpace As Int)
	Dim native As JavaObject = Field
	native.RunMethod("setPadding", Array(LeftSpace, 6dip, 12dip, 6dip))
End Sub
#End If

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

'Field that receives what is inserted, even before it has the cursor.
Public Sub UseField (Field As B4XView)
	LastField = Field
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
	LastClicked = p
	Dim action As String = m.Get("action")
	#If B4J
	Dim info As JavaObject = EventData
	ShiftDown = info.RunMethod("isShiftDown", Null)
	'Right click opens the menu, in the parts that have one
	Dim clickedWith As String = info.RunMethod("getButton", Null)
	If clickedWith = "SECONDARY" Then
		If m.ContainsKey("right_action") = False Then Return
		action = m.Get("right_action")
	End If
	#End If
	CallSub2(m.Get("target"), action, m.Get("value"))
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
'Opens a file in the program that the computer or the phone uses for it; on the PC, also a folder.
Public Sub OpenExternal (Folder As String, FileName As String)
	#If B4J
	fx.ShowExternalDocument(File.GetUri(Folder, FileName))
	#Else
	Dim path As String = Folder
	If FileName <> "" Then path = File.Combine(Folder, FileName)
	CallSub2(mOwner, "Open_File", path)
	#End If
End Sub

Public Sub CopyText (Text As String)
	#If B4J
	fx.Clipboard.SetString(Text)
	#Else
	CallSub2(mOwner, "Copy_Text", Text)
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

#If B4J
'Space inside a field: top, right, bottom and left.
Public Sub Insets (Top As Double, Right As Double, Bottom As Double, Left As Double) As Object
	Dim jo As JavaObject
	jo.InitializeNewInstance("javafx.geometry.Insets", Array(Top, Right, Bottom, Left))
	Return jo
End Sub
#End If
