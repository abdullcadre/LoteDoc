B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Template editor. Page view: the first page as it looks, where a click on a text edits it.
'List view: one field per text, for the computers that cannot draw the page and for the other pages.
'Everything happens in working copies, one per change, so it can be undone. The template only changes on Save.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private cards As TemplateCards
	Private mEngine As Engine
	#If B4J
	Private pdf As PdfTools
	#End If
	Private Template As Map
	Private WorkFolder As String
	Private OriginalDate As Long
	'Numbers of the working copies, in order; Position is the current one
	Private Steps As List
	Private Position As Int
	Private LastNumber As Int
	Private Texts As List
	Private ListTexts As List
	'Number of the copy -> boxes found in it
	Private Pages As Map
	Private Counts As Map
	Private DrawnNumber As Int = -1
	Private ViewMode As String = "page"
	Private Selected As Int = -1
	Private IsEditing As Boolean
	Private FieldText As String
	Private Zoom As Double = 1
	Private ScrollPart As B4XView
	Private pnlCanvas As B4XView
	Private pnlTools As B4XView
	Private btnSave As B4XView
	Private ScrollTop As Double
	Private ScrollRoom As Int
	Private Const FIELD_NAMES As String = "nome,curso,evento,data,hora,local,carga_horaria,assunto,mensagem,numero,data_emissao,instituicao,departamento,endereco,local_emissao,responsavel,cargo"
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, mCards As TemplateCards)
	kit = mKit
	page = mPage
	cards = mCards
	mEngine.Initialize
	Steps.Initialize
	Texts.Initialize
	ListTexts.Initialize
	Pages.Initialize
	Counts.Initialize
	#If B4J
	pdf.Initialize(Me)
	#End If
End Sub

#Region Working copies
'Returns False if the file could not be read.
Public Sub Load (Id As Int) As Boolean
	Forget
	Try
		Template = Database.GetTemplate(Id)
		Dim fileName As String = Template.Get("file_name")
		OriginalDate = File.LastModified(TemplateLibrary.TemplatesFolder, fileName)
		WorkFolder = TemplateLibrary.NewWorkFolder
		File.Copy(TemplateLibrary.TemplatesFolder, fileName, WorkFolder, FileOf(LastNumber))
		Steps.Add(LastNumber)
		ReadStep
	Catch
		Log(LastException)
		Return False
	End Try
	ViewMode = "page"
	If CanDraw = False Then ViewMode = "list"
	Return True
End Sub

Private Sub Forget
	'Numbers never repeat, so a late picture is never taken for a new one
	LastNumber = LastNumber + 1
	Steps.Clear
	Texts.Clear
	ListTexts.Clear
	Pages.Clear
	Counts.Clear
	Position = 0
	DrawnNumber = -1
	Selected = -1
	IsEditing = False
	Zoom = 1
	ScrollTop = 0
	ScrollRoom = 0
	kit.ForgetField
End Sub

Private Sub FormatName As String
	Return Template.Get("format")
End Sub

Private Sub FileOf (Number As Int) As String
	Dim fileName As String = Template.Get("file_name")
	Return Number & fileName.SubString(fileName.LastIndexOf("."))
End Sub

Private Sub CurrentNumber As Int
	Return Steps.Get(Position)
End Sub

Private Sub CurrentPath As String
	Return File.Combine(WorkFolder, FileOf(CurrentNumber))
End Sub

Private Sub CanDraw As Boolean
	#If B4J
	Return pdf.CanDraw(FormatName)
	#Else
	Return False
	#End If
End Sub

'Reads the texts of the current copy and asks for its picture.
Private Sub ReadStep
	Texts.Clear
	Texts.AddAll(mEngine.ReadTexts(CurrentPath, FormatName))
	ListTexts.Clear
	ListTexts.AddAll(Texts)
	Counts.Put(CurrentNumber, Texts.Size)
	If Selected >= Texts.Size Then Selected = -1
	#If B4J
	If Pages.ContainsKey(CurrentNumber) Then
		DrawnNumber = CurrentNumber
	Else If CanDraw Then
		'The names must be plain and end differently from the pictures of other copies
		mEngine.MarkTexts(CurrentPath, FormatName, File.Combine(WorkFolder, "marked_" & FileOf(CurrentNumber)))
		pdf.DrawPage(CurrentNumber, CurrentPath, File.Combine(WorkFolder, "marked_" & FileOf(CurrentNumber)), FormatName, _
			File.Combine(WorkFolder, "page_" & CurrentNumber & ".png"), TemplateLibrary.CacheFolder)
	End If
	#End If
End Sub

#If B4J
Private Sub Pdf_Page (Number As Int, Boxes As String)
	If Steps.IndexOf(Number) = -1 Then Return
	If Boxes = "" Then
		'Without a picture the texts can still be edited in the list
		If CurrentNumber <> Number Then Return
		ViewMode = "list"
		IsEditing = False
		If page.IsShowing("editor") Then
			page.Redraw
			page.ShowToast(Lang.T("The page could not be shown. Edit the texts in the list."))
		End If
		Return
	End If
	Pages.Put(Number, Boxes)
	If Number <> CurrentNumber Then Return
	DrawnNumber = Number
	If page.IsShowing("editor") And ViewMode = "page" Then DrawCanvas
End Sub
#End If

'New working copy with other texts or another look. Name is empty when only the text changes.
Private Sub AddStep (NewTexts As List, Name As String, Value As String) As Boolean
	Dim before As String = CurrentPath
	LastNumber = LastNumber + 1
	Try
		File.Copy(before, "", WorkFolder, FileOf(LastNumber))
		Dim path As String = File.Combine(WorkFolder, FileOf(LastNumber))
		mEngine.WriteTexts(path, FormatName, Texts, NewTexts)
		If Name <> "" Then mEngine.WriteFormat(path, FormatName, Selected, Name, Value)
	Catch
		Log(LastException)
		page.ShowToast(Lang.T("This change could not be made."))
		Return False
	End Try
	'What had been undone is lost
	Do While Steps.Size > Position + 1
		Steps.RemoveAt(Steps.Size - 1)
	Loop
	Steps.Add(LastNumber)
	Position = Position + 1
	ReadStep
	Return True
End Sub

'Puts what is being written into a new copy, if it is different.
Private Sub KeepText
	If ViewMode = "list" Then
		If ListChanged Then
			Dim fromList As List
			fromList.Initialize
			fromList.AddAll(ListTexts)
			Selected = -1
			AddStep(fromList, "", "")
		End If
		Return
	End If
	Dim different As Boolean = FieldChanged
	IsEditing = False
	kit.ForgetField
	If different = False Then Return
	Dim changed As List
	changed.Initialize
	changed.AddAll(Texts)
	changed.Set(Selected, FieldText)
	If FieldText.Trim = "" Then Selected = -1
	AddStep(changed, "", "")
End Sub

Private Sub FieldChanged As Boolean
	If IsEditing = False Then Return False
	Dim before As String = Texts.Get(Selected)
	Return before <> FieldText
End Sub

Private Sub ListChanged As Boolean
	For i = 0 To ListTexts.Size - 1
		Dim before As String = Texts.Get(i)
		Dim after As String = ListTexts.Get(i)
		If before <> after Then Return True
	Next
	Return False
End Sub

Public Sub HasChanges As Boolean
	If Steps.Size = 0 Then Return False
	Return Position > 0 Or FieldChanged Or (ViewMode = "list" And ListChanged)
End Sub
#End Region

#Region Drawing
Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim bodyHeight As Int = Height - 90dip
	If page.IsCompact Then ViewMode = "list"
	If ViewMode = "list" Then
		DrawList(Host, margin, usable, Width, bodyHeight)
	Else
		Dim toolsHeight As Int = 54dip
		If usable < 800dip Then toolsHeight = 98dip
		pnlTools = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
		Host.AddView(pnlTools, margin, 0, usable, toolsHeight)
		pnlCanvas = kit.CreateCard(Theme.SurfaceSoft, Theme.Line, 14dip)
		Host.AddView(pnlCanvas, margin, toolsHeight + 10dip, usable, bodyHeight - toolsHeight - 10dip)
		DrawTools
		DrawCanvas
	End If

	Dim bar As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(bar, margin, Height - 80dip, usable, 66dip)
	bar.AddView(kit.CreateButton(Me, "Cancel_Edit", "", Lang.T("Cancel"), -1, "outline", 104dip, 42dip), 12dip, 12dip, 104dip, 42dip)
	#If B4J
	If page.IsCompact = False Then bar.AddView(kit.CreateButton(Me, "Open_External", "", cards.OpenText(FormatName), Theme.IC_EXTERNAL, "outline", 214dip, 42dip), 124dip, 12dip, 214dip, 42dip)
	#End If
	If CanDraw And page.IsCompact = False Then
		Dim views As List
		views.Initialize
		views.Add(Array As String("page", Lang.T("Page"), Theme.IC_VIEW))
		views.Add(Array As String("list", Lang.T("List"), Theme.IC_LIST))
		kit.AddSegments(bar, Me, "Set_View", views, ViewMode, 350dip, 11dip, 96dip, 44dip)
	End If
	btnSave = kit.CreateButton(Me, "Save_Template", "", Lang.T("Save"), Theme.IC_SAVE, "primary", 124dip, 42dip)
	bar.AddView(btnSave, usable - 136dip, 12dip, 124dip, 42dip)
	btnSave.Visible = HasChanges
End Sub

'Undo, letter, size, alignment, colour and fields.
Private Sub DrawTools
	pnlTools.RemoveAllViews
	Dim look As Map
	look.Initialize
	If Selected >= 0 Then look = mEngine.ReadFormat(CurrentPath, FormatName, Selected)
	Dim x As Int = 8dip
	x = AddTool(x, "Undo_Step", "", Theme.IC_UNDO, Lang.T("Undo"), Position > 0 Or FieldChanged, False)
	x = AddTool(x, "Redo_Step", "", Theme.IC_REDO, Lang.T("Redo"), Position < Steps.Size - 1, False)
	x = AddGap(x)
	Dim ready As Boolean = (Selected >= 0)
	Dim bold As Boolean = ("1" = look.GetDefault("bold", "0"))
	Dim italic As Boolean = ("1" = look.GetDefault("italic", "0"))
	x = AddTool(x, "Toggle_Look", "bold", Theme.IC_BOLD, Lang.T("Bold"), ready, bold)
	x = AddTool(x, "Toggle_Look", "italic", Theme.IC_ITALIC, Lang.T("Italic"), ready, italic)
	x = AddGap(x)
	x = AddTool(x, "Change_Size", -1, Theme.IC_MINIMIZE, Lang.T("Smaller"), ready, False)
	Dim size As String = look.GetDefault("size", "")
	If size <> "" And FormatName = "HTML" Then size = size & "%"
	pnlTools.AddView(kit.Tip(kit.CreateLabel(size, 14, Theme.TextMain, True, "CENTER", "CENTER"), Lang.T("Size")), x, 8dip, 46dip, 38dip)
	x = x + 48dip
	x = AddTool(x, "Change_Size", 1, Theme.IC_PLUS, Lang.T("Larger"), ready, False)
	x = AddGap(x)
	If FormatName <> "HTML" Then
		Dim align As String = look.GetDefault("align", "")
		x = AddTool(x, "Set_Align", "left", Theme.IC_ALIGN_LEFT, Lang.T("Align left"), ready, align = "left")
		x = AddTool(x, "Set_Align", "center", Theme.IC_ALIGN_CENTER, Lang.T("Centre"), ready, align = "center")
		x = AddTool(x, "Set_Align", "right", Theme.IC_ALIGN_RIGHT, Lang.T("Align right"), ready, align = "right")
		x = AddGap(x)
	End If
	Dim top As Int = 8dip
	If pnlTools.Height > 60dip Then
		x = 12dip
		top = 52dip
	End If
	Dim codes() As String = Array As String("1F1F1F", "6B6B78", "1F3A7A", "0E6B62", "7A2638", "C8901C", "FFFFFF")
	Dim values() As Int = Array As Int(0xFF1F1F1F, 0xFF6B6B78, 0xFF1F3A7A, 0xFF0E6B62, 0xFF7A2638, 0xFFC8901C, 0xFFFFFFFF)
	Dim names() As String = Array As String(Lang.T("Black"), Lang.T("Grey"), Lang.T("Blue"), Lang.T("Green"), Lang.T("Burgundy"), Lang.T("Gold"), Lang.T("White"))
	Dim current As String = look.GetDefault("color", "")
	For i = 0 To codes.Length - 1
		Dim border As Int = Theme.Line
		If ready And current.EqualsIgnoreCase(codes(i)) Then border = Theme.Accent
		Dim ring As B4XView = kit.CreateClickable(Me, "Set_Color", codes(i), Theme.CLEAR, Theme.SurfaceHover, Theme.CLEAR, 8dip)
		pnlTools.AddView(kit.Tip(ring, names(i)), x, top + 4dip, 30dip, 30dip)
		Dim dot As B4XView = kit.CreatePanel(Theme.CLEAR)
		Dim thickness As Int = 1dip
		If border = Theme.Accent Then thickness = 3dip
		dot.SetColorAndBorder(values(i), thickness, border, 10dip)
		ring.AddView(dot, 5dip, 5dip, 20dip, 20dip)
		x = x + 31dip
	Next
	pnlTools.AddView(kit.CreateDropDown(Me, "Field_Menu", "", Lang.T("Insert a field"), -1, 150dip, 38dip), pnlTools.Width - 160dip, top, 150dip, 38dip)
End Sub

Private Sub AddTool (Left As Int, Action As String, Value As Object, Icon As Int, TipText As String, Enabled As Boolean, Active As Boolean) As Int
	Dim row As Int = Theme.RowText
	Dim back As Int = Theme.CLEAR
	If Enabled = False Then row = Theme.ROW_GREY
	If Active Then
		row = Theme.RowAccent
		back = Theme.AccentSoft
	End If
	Dim p As B4XView = kit.CreateClickable(Me, Action, Value, back, Theme.SurfaceHover, Theme.CLEAR, 8dip)
	pnlTools.AddView(kit.Tip(p, TipText), Left, 9dip, 36dip, 36dip)
	p.AddView(kit.CreateIcon(Icon, row, 18dip), 9dip, 9dip, 18dip, 18dip)
	Return Left + 38dip
End Sub

Private Sub AddGap (Left As Int) As Int
	pnlTools.AddView(kit.CreatePanel(Theme.Line), Left + 5dip, 15dip, 1dip, 24dip)
	Return Left + 12dip
End Sub

'The page, with one clickable area over each text.
Private Sub DrawCanvas
	RememberScroll
	pnlCanvas.RemoveAllViews
	Dim width As Int = pnlCanvas.Width - 2dip
	Dim height As Int = pnlCanvas.Height - 2dip
	Dim updating As Boolean = (Steps.Size > 0 And DrawnNumber <> CurrentNumber)
	If DrawnNumber < 0 Then
		pnlCanvas.AddView(kit.CreateLabel(Lang.T("Opening the page..."), 15, Theme.TextMuted, False, "CENTER", "CENTER"), 1dip, 1dip, width, height)
		Return
	End If
	Dim picture As B4XBitmap = kit.LoadPicture(WorkFolder, "page_" & DrawnNumber & ".png")
	Dim ratio As Double = picture.Height / picture.Width
	'A landscape page fits whole; a portrait one is wider than that, to be readable
	Dim base As Double = Min(width - 40dip, 760dip)
	If ratio < 1 Then base = Min(width - 40dip, (height - 24dip) / ratio)
	Dim pageWidth As Int = Max(240dip, Min(width - 28dip, base * Zoom))
	Dim pageHeight As Int = pageWidth * ratio
	Dim left As Int = (width - pageWidth) / 2
	If pageWidth < picture.Width * 0.4 Then picture = kit.LoadPicture(WorkFolder, "page_" & DrawnNumber & "_half.png")
	Dim top As Int = Max(12dip, (height - pageHeight) / 2)
	Dim total As Int = Max(height, pageHeight + 24dip)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	content.AddView(kit.CreateCard(Theme.WHITE, Theme.Line, 2dip), left - 1dip, top - 1dip, pageWidth + 2dip, pageHeight + 2dip)
	kit.AddBitmap(content, picture, left, top, pageWidth, pageHeight)

	Dim found As Int = 0
	Dim fieldTop As Int = 0
	Dim fieldBottom As Int = 0
	Dim drawnCount As Int = Counts.Get(DrawnNumber)
	'If a text appeared or disappeared, the old positions are no good
	If drawnCount = Texts.Size Then
		Dim items() As String = Regex.Split(";", Pages.Get(DrawnNumber))
		For i = 1 To items.Length - 1
			Dim v() As String = Regex.Split(",", items(i))
			Dim index As Int = v(0)
			If index >= Texts.Size Then Continue
			found = found + 1
			Dim bx As Int = left + Share(v(1), pageWidth) - 4dip
			Dim by As Int = top + Share(v(2), pageHeight) - 3dip
			Dim bw As Int = Share(v(3), pageWidth) + 8dip
			Dim bh As Int = Share(v(4), pageHeight) + 6dip
			Dim border As Int = Theme.CLEAR
			If index = Selected Then border = Theme.PRIMARY
			Dim area As B4XView = kit.CreateClickable(Me, "Pick_Text", index, Theme.CLEAR, 0x26DE3A1F, border, 4dip)
			content.AddView(area, bx, by, bw, bh)
			If index = Selected And IsEditing Then
				fieldTop = Max(0, by - 30dip)
				fieldBottom = DrawField(content, bx, by, bw, bh, width)
				total = Max(total, fieldBottom)
			End If
		Next
	End If
	ScrollPart = kit.CreateScroll(content, width, total)
	pnlCanvas.AddView(ScrollPart, 1dip, 1dip, width, height)
	RestoreScroll(total, height, fieldTop, fieldBottom)

	pnlCanvas.AddView(ZoomButton(-1, Theme.IC_ZOOM_OUT, Lang.T("Zoom out")), width - 92dip, height - 44dip, 36dip, 36dip)
	pnlCanvas.AddView(ZoomButton(1, Theme.IC_ZOOM_IN, Lang.T("Zoom in")), width - 52dip, height - 44dip, 36dip, 36dip)
	Dim note As String = ""
	If updating Then
		note = Lang.T("Updating the page...")
	Else If found < Texts.Size Then
		note = Lang.F("Texts that are not on this page: {1}. Edit them in List.", Texts.Size - found)
	End If
	If note <> "" Then
		Dim noteWidth As Int = Min(width - 120dip, 28dip + note.Length * 6.8dip)
		Dim card As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 8dip)
		pnlCanvas.AddView(card, 12dip, height - 42dip, noteWidth, 32dip)
		card.AddView(kit.CreateLabel(note, 12, Theme.TextMuted, False, "CENTER", "CENTER"), 6dip, 0, noteWidth - 12dip, 32dip)
	End If
End Sub

Private Sub Share (Part As String, Total As Int) As Int
	Dim n As Double = Part
	Return Total * n / 10000
End Sub

Private Sub ZoomButton (Direction As Int, Icon As Int, TipText As String) As B4XView
	Dim p As B4XView = kit.CreateClickable(Me, "Change_Zoom", Direction, Theme.Surface, Theme.SurfaceHover, Theme.Line, 8dip)
	p.AddView(kit.CreateIcon(Icon, Theme.RowText, 18dip), 9dip, 9dip, 18dip, 18dip)
	Return kit.Tip(p, TipText)
End Sub

'Field over the text, with its two buttons. Returns where it ends.
Private Sub DrawField (Content As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, Limit As Int) As Int
	Dim w As Int = Min(Limit - 32dip, Max(300dip, Width + 20dip))
	Dim x As Int = Max(12dip, Min(Limit - w - 20dip, Left + Width / 2 - w / 2))
	Dim rows As Int = Min(6, Ceil((FieldText.Length + 1) * 7.6dip / (w - 28dip)))
	Dim h As Int = Max(Height + 8dip, 24dip + rows * 20dip)
	Dim y As Int = Max(4dip, Top + Height / 2 - h / 2)
	Dim box As B4XView = kit.CreateCard(Theme.Surface, Theme.PRIMARY, 10dip)
	Content.AddView(box, x, y, w, h + 54dip)
	Dim input As B4XView = kit.CreateField(Me, "Field_Changed", "", FieldText, True)
	box.AddView(input, 6dip, 6dip, w - 12dip, h)
	box.AddView(kit.CreateButton(Me, "Drop_Text", "", Lang.T("Cancel"), -1, "outline", 92dip, 34dip), w - 210dip, h + 13dip, 92dip, 34dip)
	box.AddView(kit.CreateButton(Me, "Keep_Text", "", Lang.T("Apply"), Theme.IC_SAVE, "primary", 106dip, 34dip), w - 112dip, h + 13dip, 106dip, 34dip)
	kit.UseField(input)
	FocusLater(input)
	Return y + h + 66dip
End Sub

Private Sub FocusLater (Input As B4XView)
	Sleep(0)
	Input.RequestFocus
	Input.SetSelection(FieldText.Length, 0)
End Sub

Private Sub RememberScroll
	#If B4J
	If ScrollPart.IsInitialized And ScrollRoom > 0 Then
		Dim jo As JavaObject = ScrollPart
		Dim part As Double = jo.RunMethod("getVvalue", Null)
		ScrollTop = part * ScrollRoom
	End If
	#End If
End Sub

'Goes back to where the page was, so that a text being edited is all visible.
Private Sub RestoreScroll (Total As Int, Height As Int, FieldTop As Int, FieldBottom As Int)
	If FieldBottom > 0 Then
		ScrollTop = Max(ScrollTop, FieldBottom - Height)
		ScrollTop = Min(ScrollTop, FieldTop)
	End If
	ScrollRoom = Total - Height
	ScrollTop = Max(0, Min(ScrollRoom, ScrollTop))
	#If B4J
	If ScrollRoom <= 0 Then Return
	Dim jo As JavaObject = ScrollPart
	Dim part As Double = ScrollTop / ScrollRoom
	Sleep(0)
	jo.RunMethod("setVvalue", Array(part))
	#End If
End Sub

'One field per text and the fields at the side.
Private Sub DrawList (Host As B4XView, Margin As Int, Usable As Int, Width As Int, Height As Int)
	Dim wide As Boolean = (Usable >= 760dip)
	Dim side As Int = 288dip
	Dim textWidth As Int = Usable
	Dim listTop As Int = 0
	If wide Then
		textWidth = Usable - side - 20dip
		DrawPlaceholders(Host, Margin + textWidth + 20dip, 0, side, Min(Height, 492dip), 2)
	Else
		DrawPlaceholders(Host, Margin, 0, Usable, 176dip, Max(2, Floor(Usable / 150dip)))
		listTop = 188dip
	End If

	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	content.AddView(kit.CreateFormatIcon(FormatName, 28dip), Margin, 4dip, 28dip, 28dip)
	content.AddView(kit.CreateLabel(TemplateLibrary.DisplayName(Template), 16, Theme.TextMain, True, "CENTER", "LEFT"), Margin + 38dip, 0, textWidth - 40dip, 36dip)
	Dim top As Int = 46dip
	For i = 0 To ListTexts.Size - 1
		Dim text As String = ListTexts.Get(i)
		Dim multi As Boolean = (text.Length * 6.8dip > textWidth - 30dip)
		Dim fieldHeight As Int = 44dip
		If multi Then fieldHeight = 26dip + 20dip * Min(8, Ceil(text.Length * 6.8dip / (textWidth - 30dip)))
		content.AddView(kit.CreateField(Me, "List_Changed", i, text, multi), Margin, top, textWidth, fieldHeight)
		top = top + fieldHeight + 10dip
	Next
	If ListTexts.Size = 0 Then content.AddView(kit.CreateLabel(Lang.T("This template has no texts to edit here. Open it in its own program."), 14, Theme.TextMuted, False, "TOP", "LEFT"), Margin, top, textWidth, 60dip)
	Dim scrollWidth As Int = Width
	If wide Then scrollWidth = Margin + textWidth + 14dip
	Host.AddView(kit.CreateScroll(content, scrollWidth, top + 8dip), 0, listTop, scrollWidth, Height - listTop)
End Sub

Private Sub DrawPlaceholders (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, Columns As Int)
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, Width, Height)
	c.AddView(kit.CreateLabel(Lang.T("Insert a field"), 16, Theme.TextMain, True, "CENTER", "LEFT"), 16dip, 12dip, Width - 32dip, 26dip)
	c.AddView(kit.CreateLabel(Lang.T("Click a text, then the field to put there. It will be replaced with each person's data."), 13, Theme.TextMuted, False, "TOP", "LEFT"), 16dip, 40dip, Width - 32dip, 54dip)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim names() As String = Regex.Split(",", FIELD_NAMES)
	Dim w As Int = (Width - 32dip - (Columns - 1) * 8dip) / Columns
	For i = 0 To names.Length - 1
		Dim p As B4XView = kit.CreateButton(Me, "Insert_Placeholder", names(i), TemplateLibrary.PlaceholderLabel(names(i)), -1, "soft", w, 34dip)
		content.AddView(p, 16dip + (i Mod Columns) * (w + 8dip), Floor(i / Columns) * 42dip, w, 34dip)
	Next
	c.AddView(kit.CreateScroll(content, Width - 2dip, Ceil(names.Length / Columns) * 42dip), 1dip, 98dip, Width - 2dip, Height - 106dip)
End Sub
#End Region

#Region Page view
Private Sub Pick_Text (Index As Object)
	Dim i As Int = Index
	If IsEditing And i = Selected Then Return
	Dim before As Int = Texts.Size
	KeepText
	'If the text left empty was removed, the others changed position
	If Texts.Size <> before Then
		page.Redraw
		Return
	End If
	Selected = i
	IsEditing = True
	FieldText = Texts.Get(i)
	Refresh
End Sub

Private Sub Field_Changed (Value As Object, Text As String)
	If Text = FieldText Then Return
	FieldText = Text
	btnSave.Visible = HasChanges
End Sub

Private Sub Keep_Text (Value As Object)
	KeepText
	Refresh
End Sub

Private Sub Drop_Text (Value As Object)
	IsEditing = False
	kit.ForgetField
	Refresh
End Sub

Private Sub Refresh
	DrawTools
	DrawCanvas
	btnSave.Visible = HasChanges
End Sub

Private Sub NothingSelected As Boolean
	If Selected >= 0 Then Return False
	page.ShowToast(Lang.T("Click a text on the page first."))
	Return True
End Sub

'Changes the look of the selected text, together with what is being written in it.
Private Sub SetLook (Name As String, Value As String)
	Dim changed As List
	changed.Initialize
	changed.AddAll(Texts)
	If IsEditing And FieldText.Trim <> "" Then changed.Set(Selected, FieldText)
	IsEditing = False
	kit.ForgetField
	AddStep(changed, Name, Value)
	Refresh
End Sub

Private Sub LookOf (Name As String) As String
	Return mEngine.ReadFormat(CurrentPath, FormatName, Selected).Get(Name)
End Sub

Private Sub Toggle_Look (Name As Object)
	If NothingSelected Then Return
	Dim value As String = "1"
	If LookOf(Name) = "1" Then value = "0"
	SetLook(Name, value)
End Sub

Private Sub Change_Size (Direction As Object)
	If NothingSelected Then Return
	Dim change As Int = Direction
	Dim size As Double = LookOf("size")
	If FormatName = "HTML" Then
		size = Max(40, Min(300, size + change * 10))
	Else
		'Bigger letters change in bigger steps
		Dim jump As Int = 1
		If size >= 20 Then jump = 2
		If size >= 40 Then jump = 4
		size = Max(6, Min(120, size + change * jump))
	End If
	SetLook("size", size)
End Sub

Private Sub Set_Align (Value As Object)
	If NothingSelected Then Return
	SetLook("align", Value)
End Sub

Private Sub Set_Color (Value As Object)
	If NothingSelected Then Return
	SetLook("color", Value)
End Sub

Private Sub Change_Zoom (Direction As Object)
	Dim change As Int = Direction
	Zoom = Max(0.5, Min(2.5, Zoom * Power(1.25, change)))
	DrawCanvas
End Sub

Private Sub Undo_Step (Value As Object)
	If IsEditing And FieldChanged Then
		Drop_Text("")
		Return
	End If
	If Position = 0 Then Return
	GoToStep(Position - 1)
End Sub

Private Sub Redo_Step (Value As Object)
	If Position >= Steps.Size - 1 Then Return
	GoToStep(Position + 1)
End Sub

Private Sub GoToStep (NewPosition As Int)
	IsEditing = False
	kit.ForgetField
	Position = NewPosition
	ReadStep
	Refresh
End Sub

Private Sub Field_Menu (Value As Object)
	If NothingSelected Then Return
	Dim menu As List
	menu.Initialize
	Dim names() As String = Regex.Split(",", FIELD_NAMES)
	For i = 0 To names.Length - 1
		menu.Add(kit.MenuItem("Insert_Here", names(i), TemplateLibrary.PlaceholderLabel(names(i)), Theme.IC_PLUS))
	Next
	kit.ShowMenu(Me, menu)
End Sub

'At the cursor, or at the end if the text is not open.
Private Sub Insert_Here (Name As Object)
	If IsEditing Then
		kit.InsertInField("{{" & Name & "}}")
		Return
	End If
	FieldText = Texts.Get(Selected) & " {{" & Name & "}}"
	IsEditing = True
	Refresh
End Sub
#End Region

#Region List view
Private Sub List_Changed (Index As Object, Text As String)
	Dim i As Int = Index
	ListTexts.Set(i, Text)
	If btnSave.IsInitialized Then btnSave.Visible = HasChanges
End Sub

Private Sub Insert_Placeholder (Name As Object)
	If kit.InsertInField("{{" & Name & "}}") = False Then page.ShowToast(Lang.T("Click the text where the field should go first."))
End Sub
#End Region

#Region Bottom bar
Private Sub Set_View (Value As Object)
	If ViewMode = Value Then Return
	KeepText
	kit.ForgetField
	ViewMode = Value
	page.Redraw
End Sub

Private Sub Cancel_Edit (Value As Object)
	If HasChanges Then
		page.AskConfirm(Lang.T("Discard the changes?"), Lang.T("The changes to the template were not saved."), Lang.T("Discard"), Me, "Discard_Edit", "")
	Else
		Close
	End If
End Sub

Private Sub Discard_Edit (Value As Object)
	Close
End Sub

'Forgets the changes and returns to the library.
Private Sub Close
	Forget
	page.OpenSection("templates")
End Sub

Private Sub Open_External (Value As Object)
	If HasChanges Then
		page.ShowToast(Lang.T("Save or cancel your changes first."))
		Return
	End If
	Dim id As Int = Template.Get("id")
	Close
	page.OpenTemplate(id)
End Sub

Private Sub Save_Template (Value As Object)
	KeepText
	Dim fileName As String = Template.Get("file_name")
	Dim problem As String = ""
	If File.LastModified(TemplateLibrary.TemplatesFolder, fileName) <> OriginalDate Then
		problem = Lang.T("The template was changed in another program. Cancel and open it again.")
	Else
		Try
			File.Copy(CurrentPath, "", TemplateLibrary.TemplatesFolder, fileName)
		Catch
			Log(LastException)
			problem = Lang.T("It could not be saved. Close the file in the other program and try again.")
		End Try
	End If
	If problem <> "" Then
		page.Redraw
		page.ShowToast(problem)
		Return
	End If
	Close
	page.ShowToast(Lang.T("Template saved."))
End Sub
#End Region
