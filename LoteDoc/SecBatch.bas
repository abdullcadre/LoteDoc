B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Current batch section, in four steps: files, data, output and documents.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private mBatch As Batch
	Private documents As SecDocuments
	#If B4J
	Private pdf As PdfTools
	#End If
	Private CurrentStep As Int = 1
	Private CurrentTab As String = "fields"
	Private pnlAction As B4XView
	Private lblPeople As B4XView
	Private lblToggle As B4XView
	Private lblExample As B4XView
	Private Rows As List
	Private Draft As Map
	Private DraftIndex As Int
	Private Generating As Boolean
	Private Stopping As Boolean
	Private Phase As String
	Private Position As Int
	Private Const MAX_ROWS As Int = 300
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, NewBatch As Batch, mDocuments As SecDocuments)
	kit = mKit
	page = mPage
	mBatch = NewBatch
	documents = mDocuments
	#If B4J
	pdf.Initialize(Me)
	#End If
End Sub

Public Sub IsGenerating As Boolean
	Return Generating
End Sub

'Back to the first step, after choosing another template or list.
Public Sub Restart
	CurrentStep = 1
	CurrentTab = "fields"
End Sub

'True if starting again would lose something.
Public Sub HasWork As Boolean
	Return CurrentStep < 4 And mBatch.People.Size > 0
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	DrawSteps(Host, margin, 0, usable)
	Dim top As Int = 58dip
	Dim bodyHeight As Int = Height - top - 92dip
	Select CurrentStep
		Case 1
			DrawFiles(Host, margin, top, usable, bodyHeight, Width)
		Case 2
			DrawData(Host, margin, top, usable, bodyHeight, Width)
		Case 3
			DrawOutput(Host, margin, top, usable, bodyHeight, Width)
		Case Else
			If Generating = False Then
				documents.SetDocuments(mBatch.BatchName, mBatch.OutputPath, mBatch.FilesFolder, mBatch.FileNames)
				documents.Draw(Host, margin, top, usable, bodyHeight)
			Else
				DrawWaiting(Host, margin, top, usable, bodyHeight)
			End If
	End Select
	pnlAction = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(pnlAction, margin, Height - 80dip, usable, 66dip)
	UpdateAction
End Sub

#Region Steps
Private Sub DrawSteps (Host As B4XView, Left As Int, Top As Int, Width As Int)
	Dim titles() As String = Array As String(Lang.T("Files"), Lang.T("Data"), Lang.T("Output"), Lang.T("Documents"))
	Dim w As Int = (Width - 24dip) / 4
	For i = 0 To 3
		Dim number As Int = i + 1
		Dim back As Int = Theme.Surface
		Dim border As Int = Theme.Line
		Dim circle As Int = Theme.SurfaceHover
		Dim color As Int = Theme.TextMuted
		Dim numberColor As Int = Theme.TextMuted
		If number = CurrentStep Then
			back = Theme.AccentSoft
			border = Theme.AccentSoft
			circle = Theme.PRIMARY
			color = Theme.Accent
			numberColor = Theme.WHITE
		Else If number < CurrentStep Then
			circle = Theme.AccentSoft
			color = Theme.TextMain
			numberColor = Theme.Accent
		End If
		Dim p As B4XView = kit.CreateClickable(Me, "Go_Step", number, back, back, border, 10dip)
		Host.AddView(p, Left + i * (w + 8dip), Top, w, 44dip)
		Dim c As B4XView = kit.CreateCard(circle, circle, 13dip)
		p.AddView(c, 10dip, 9dip, 26dip, 26dip)
		If number < CurrentStep Then
			c.AddView(kit.CreateIcon(Theme.IC_SAVE, Theme.RowAccent, 14dip), 6dip, 6dip, 14dip, 14dip)
		Else
			c.AddView(kit.CreateLabel(number, 13, numberColor, True, "CENTER", "CENTER"), 0, 0, 26dip, 26dip)
		End If
		If w > 110dip Then p.AddView(kit.CreateLabel(titles(i), 14, color, True, "CENTER", "LEFT"), 46dip, 0, w - 50dip, 44dip)
	Next
End Sub

'Only goes back; to advance, the Next button checks the step.
Private Sub Go_Step (Number As Object)
	Dim n As Int = Number
	If Generating Or n >= CurrentStep Then Return
	CurrentStep = n
	page.Redraw
End Sub

Private Sub Obstacle As String
	Dim problem As String = ""
	Select CurrentStep
		Case 1
			problem = mBatch.ObstacleFiles
		Case 2
			problem = mBatch.ObstacleFields
			If problem = "" Then problem = mBatch.ObstaclePeople
		Case 3
			If OutputFormat <> "original" And CanMakePdf = False Then
				problem = Lang.T("PDF needs LibreOffice or Microsoft Office on this computer. Choose the other format.")
				If mBatch.TemplateFormat = "HTML" Then problem = Lang.T("PDF needs Microsoft Edge or Chrome on this computer. Choose the other format.")
			End If
	End Select
	Return problem
End Sub

'The bottom bar: back, what is missing, and the next step.
Private Sub UpdateAction
	pnlAction.RemoveAllViews
	Dim width As Int = pnlAction.Width
	If Generating Then
		pnlAction.AddView(kit.CreateButton(Me, "Stop_Generating", "", Lang.T("Cancel"), -1, "outline", 110dip, 42dip), width - 122dip, 12dip, 110dip, 42dip)
		Return
	End If
	If CurrentStep = 4 Then
		pnlAction.AddView(kit.CreateIcon(Theme.IC_OK, Theme.RowAccent, 24dip), 18dip, 21dip, 24dip, 24dip)
		pnlAction.AddView(kit.CreateLabel(Lang.F("Created: {1}", Lang.Documents(mBatch.FileNames.Size)), 15, Theme.TextMain, True, "CENTER", "LEFT"), 54dip, 0, width - 380dip, 66dip)
		pnlAction.AddView(kit.CreateButton(Me, "Go_Step", 3, Lang.T("Generate again"), -1, "outline", 146dip, 42dip), width - 304dip, 12dip, 146dip, 42dip)
		pnlAction.AddView(kit.CreateButton(page, "New_Batch", "", Lang.T("New batch"), Theme.IC_PLUS, "primary", 134dip, 42dip), width - 146dip, 12dip, 134dip, 42dip)
		Return
	End If
	Dim textLeft As Int = 18dip
	If CurrentStep > 1 Then
		pnlAction.AddView(kit.CreateButton(Me, "Go_Step", CurrentStep - 1, Lang.T("Back"), Theme.IC_BACK, "outline", 104dip, 42dip), 12dip, 12dip, 104dip, 42dip)
		textLeft = 130dip
	End If
	Dim problem As String = Obstacle
	Dim style As String = "primary"
	If problem <> "" Then
		style = "soft"
		pnlAction.AddView(kit.CreateIcon(Theme.IC_WARNING, Theme.RowText, 20dip), textLeft, 23dip, 20dip, 20dip)
		pnlAction.AddView(kit.CreateLabel(problem, 14, Theme.TextMain, False, "CENTER", "LEFT"), textLeft + 30dip, 0, width - textLeft - 260dip, 66dip)
	End If
	If CurrentStep = 3 Then
		pnlAction.AddView(kit.CreateButton(Me, "Generate_All", "", Lang.F("Generate {1}", Lang.Documents(mBatch.CountSelected)), Theme.IC_GENERATE, style, 214dip, 42dip), width - 226dip, 12dip, 214dip, 42dip)
	Else
		pnlAction.AddView(kit.CreateButton(Me, "Next_Step", "", Lang.T("Next"), Theme.IC_NEXT, style, 134dip, 42dip), width - 146dip, 12dip, 134dip, 42dip)
	End If
End Sub

Private Sub Next_Step (Value As Object)
	If CurrentStep >= 3 Then Return
	Dim problem As String = Obstacle
	If problem <> "" Then
		page.ShowToast(problem)
		If CurrentStep = 2 Then
			Dim needed As String = "people"
			If mBatch.ObstacleFields <> "" Then needed = "fields"
			If CurrentTab <> needed Then Set_Tab(needed)
		End If
		Return
	End If
	If CurrentStep = 1 Then
		CurrentTab = "people"
		If mBatch.ObstacleFields <> "" Then CurrentTab = "fields"
	End If
	CurrentStep = CurrentStep + 1
	page.Redraw
End Sub
#End Region

#Region 1. Files
Private Sub DrawFiles (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, HostWidth As Int)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim total As Int
	If Width >= 640dip Then
		Dim half As Int = (Width - 16dip) / 2
		Dim h As Int = Max(300dip, Min(Height - 4dip, 420dip))
		DrawTemplate(content, Left, 0, half, h)
		DrawExcel(content, Left + half + 16dip, 0, half, h)
		total = h
	Else
		DrawTemplate(content, Left, 0, Width, 300dip)
		DrawExcel(content, Left, 316dip, Width, 300dip)
		total = 624dip
	End If
	Host.AddView(kit.CreateScroll(content, HostWidth, total), 0, Top, HostWidth, Height)
End Sub

Private Sub DrawTemplate (Content As B4XView, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, Height)
	c.AddView(kit.CreateLabel(Lang.T("Template"), 16, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 12dip, Width - 80dip, 28dip)
	Dim half As Int = (Width - 44dip) / 2
	Dim areaHeight As Int = Height - 158dip
	If mBatch.HasTemplate Then
		Dim format As String = mBatch.TemplateFormat
		Dim tile As B4XView = kit.CreateCard(Theme.FormatTile(format), Theme.FormatTile(format), 10dip)
		c.AddView(tile, 18dip, 48dip, Width - 36dip, areaHeight)
		page.TemplatePicture(tile, mBatch.Template, Width - 36dip, areaHeight)
		c.AddView(kit.CreateIconButton(Me, "Edit_Template", mBatch.Template.Get("id"), Theme.IC_EDIT, Theme.RowText, Theme.SurfaceHover, 36dip, 36dip), Width - 50dip, 8dip, 36dip, 36dip)
		c.AddView(kit.CreateFormatIcon(format, 26dip), 18dip, Height - 100dip, 26dip, 26dip)
		c.AddView(kit.CreateLabel(TemplateLibrary.DisplayName(mBatch.Template), 15, Theme.TextMain, True, "CENTER", "LEFT"), 52dip, Height - 106dip, Width - 70dip, 40dip)
	Else
		Dim zone As B4XView = kit.CreateDropZone(page, "Go_Section", "templates")
		c.AddView(zone, 18dip, 48dip, Width - 36dip, areaHeight)
		zone.AddView(kit.CreateIcon(Theme.IC_TEMPLATES, Theme.RowAccent, 34dip), (Width - 70dip) / 2, areaHeight / 2 - 40dip, 34dip, 34dip)
		zone.AddView(kit.CreateLabel(Lang.T("Choose a template"), 15, Theme.TextMain, True, "CENTER", "CENTER"), 8dip, areaHeight / 2 + 4dip, Width - 52dip, 26dip)
		c.AddView(kit.CreateLabel(Lang.T("PowerPoint, Word or HTML"), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 18dip, Height - 106dip, Width - 36dip, 40dip)
	End If
	c.AddView(kit.CreateButton(page, "Go_Section", "templates", Lang.T("Library"), Theme.IC_TEMPLATES, "soft", half, 42dip), 18dip, Height - 58dip, half, 42dip)
	c.AddView(kit.CreateButton(page, "Choose_File", "template", Lang.T("From a file"), Theme.IC_UPLOAD, "outline", half, 42dip), 26dip + half, Height - 58dip, half, 42dip)
End Sub

Private Sub DrawExcel (Content As B4XView, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, Height)
	c.AddView(kit.CreateLabel(Lang.T("Participants"), 16, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 12dip, Width - 36dip, 28dip)
	Dim areaHeight As Int = Height - 158dip
	Dim action As String = Lang.T("Choose the Excel list")
	If mBatch.People.Size > 0 Then
		action = Lang.T("Choose another list")
		Dim tile As B4XView = kit.CreateCard(Theme.FormatTile("XLSX"), Theme.FormatTile("XLSX"), 10dip)
		c.AddView(tile, 18dip, 48dip, Width - 36dip, areaHeight)
		Dim half As Int = (Width - 36dip) / 2
		tile.AddView(kit.CreateLabel(mBatch.People.Size, 40, Theme.TextMain, True, "BOTTOM", "CENTER"), 0, areaHeight / 2 - 52dip, half, 56dip)
		tile.AddView(kit.CreateLabel(Lang.T("people"), 14, Theme.TextMuted, False, "TOP", "CENTER"), 0, areaHeight / 2 + 8dip, half, 24dip)
		tile.AddView(kit.CreateLabel(mBatch.Headings.Size, 40, Theme.TextMain, True, "BOTTOM", "CENTER"), half, areaHeight / 2 - 52dip, half, 56dip)
		tile.AddView(kit.CreateLabel(Lang.T("columns"), 14, Theme.TextMuted, False, "TOP", "CENTER"), half, areaHeight / 2 + 8dip, half, 24dip)
		c.AddView(kit.CreateFormatIcon("XLSX", 26dip), 18dip, Height - 100dip, 26dip, 26dip)
		c.AddView(kit.CreateLabel(mBatch.ExcelFile, 15, Theme.TextMain, True, "CENTER", "LEFT"), 52dip, Height - 106dip, Width - 70dip, 40dip)
	Else
		Dim zone As B4XView = kit.CreateDropZone(page, "Choose_File", "excel")
		c.AddView(zone, 18dip, 48dip, Width - 36dip, areaHeight)
		zone.AddView(kit.CreateFormatIcon("XLSX", 38dip), (Width - 74dip) / 2, areaHeight / 2 - 44dip, 38dip, 38dip)
		zone.AddView(kit.CreateLabel(Lang.T("Drop your files here"), 15, Theme.TextMain, True, "CENTER", "CENTER"), 8dip, areaHeight / 2 + 4dip, Width - 52dip, 26dip)
		c.AddView(kit.CreateLabel(Lang.T("The first row of the Excel file has the headings."), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 18dip, Height - 106dip, Width - 36dip, 40dip)
	End If
	c.AddView(kit.CreateButton(page, "Choose_File", "excel", action, Theme.IC_UPLOAD, "soft", Width - 36dip, 42dip), 18dip, Height - 58dip, Width - 36dip, 42dip)
End Sub

Private Sub Edit_Template (Id As Object)
	page.EditTemplate(Id)
End Sub
#End Region

#Region 2. Data
Private Sub DrawData (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, HostWidth As Int)
	Dim tabs As List
	tabs.Initialize
	tabs.Add(Array As String("fields", Lang.F("Fields ({1})", mBatch.Placeholders.Size)))
	tabs.Add(Array As String("people", Lang.F("Participants ({1})", mBatch.People.Size)))
	kit.AddPills(Host, Me, "Set_Tab", tabs, CurrentTab, Left, Top, 156dip)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim total As Int
	If CurrentTab = "fields" Then
		total = DrawFields(content, Left, Width)
		'Room for the menu with the Excel columns
		total = Max(total, (mBatch.Headings.Size + 2) * 42dip + 40dip)
	Else
		DrawPeopleBar(Host, Left, Top, Width)
		total = DrawPeople(content, Left, Width)
	End If
	Dim listTop As Int = 48dip
	If CurrentTab = "people" And Width < 760dip Then listTop = 94dip
	Host.AddView(kit.CreateScroll(content, HostWidth, Max(total + 4dip, Height - listTop - 2dip)), 0, Top + listTop, HostWidth, Height - listTop)
End Sub

Private Sub Set_Tab (Value As Object)
	CurrentTab = Value
	page.Redraw
End Sub

'What the template expects against what the Excel file has.
Private Sub DrawFields (Content As B4XView, Left As Int, Width As Int) As Int
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Dim count As Int = mBatch.Placeholders.Size
	Dim height As Int = 52dip + count * 48dip + 8dip
	Content.AddView(c, Left, 0, Width, height)
	Dim w1 As Int = Width * 0.28
	Dim w2 As Int = Width * 0.32
	Dim x2 As Int = 18dip + w1
	Dim x3 As Int = x2 + w2 + 14dip
	Dim w3 As Int = Width - x3 - 18dip
	c.AddView(kit.CreateLabel(Lang.T("The template expects"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), 18dip, 10dip, w1, 32dip)
	c.AddView(kit.CreateLabel(Lang.T("Comes from"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), x2, 10dip, w2, 32dip)
	c.AddView(kit.CreateLabel(Lang.T("Value"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), x3, 10dip, w3, 32dip)
	For i = 0 To count - 1
		Dim name As String = mBatch.Placeholders.Get(i)
		Dim source As String = mBatch.SourceOf(name)
		Dim y As Int = 48dip + i * 48dip
		c.AddView(kit.CreateLabel(TemplateLibrary.PlaceholderLabel(name), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, y, w1 - 8dip, 40dip)
		Dim text As String = Lang.T("The same for everyone")
		If source = "excel" Then text = Lang.F("Excel: {1}", mBatch.TitleOf(mBatch.ColumnOf(name)))
		If source = "auto" Then text = Lang.T("Automatic")
		Dim place As Map
		place.Initialize
		place.Put("content", Content)
		place.Put("name", name)
		place.Put("right", Left + x2 + w2)
		place.Put("top", y + 44dip)
		Dim b As B4XView = kit.CreateClickable(Me, "Choose_Source", place, Theme.Surface, Theme.SurfaceHover, Theme.Line, 8dip)
		c.AddView(b, x2, y, w2, 38dip)
		b.AddView(kit.CreateLabel(text, 13, Theme.TextMain, False, "CENTER", "LEFT"), 12dip, 0, w2 - 46dip, 38dip)
		b.AddView(kit.CreateIcon(Theme.IC_DOWN, Theme.RowText, 16dip), w2 - 28dip, 11dip, 16dip, 16dip)
		If source = "common" Then
			c.AddView(kit.CreateField(Me, "Common_Changed", name, mBatch.CommonValue(name), False), x3, y, w3, 38dip)
		Else
			c.AddView(kit.CreateLabel(mBatch.ExampleOf(name), 13, Theme.TextMuted, False, "CENTER", "LEFT"), x3, y, w3, 38dip)
		End If
	Next

	Dim unused As List = mBatch.UnusedHeadings
	If unused.Size > 0 Then
		Dim sb As StringBuilder
		sb.Initialize
		For i = 0 To unused.Size - 1
			If i > 0 Then sb.Append(", ")
			sb.Append(mBatch.TitleOf(unused.Get(i)))
		Next
		Content.AddView(kit.CreateLabel(Lang.F("Excel columns this template does not use: {1}.", sb.ToString), 13, Theme.TextMuted, False, "TOP", "LEFT"), Left + 4dip, height + 10dip, Width - 8dip, 44dip)
		height = height + 54dip
	End If
	Return height
End Sub

Private Sub Choose_Source (Place As Object)
	Dim m As Map = Place
	Dim name As String = m.Get("name")
	Dim items As List
	items.Initialize
	For i = 0 To mBatch.Headings.Size - 1
		Dim heading As String = mBatch.Headings.Get(i)
		items.Add(SourceItem(name, "excel:" & heading, Lang.F("Excel: {1}", mBatch.TitleOf(heading)), Theme.IC_LIST))
	Next
	items.Add(SourceItem(name, "common", Lang.T("The same for everyone"), Theme.IC_EDIT))
	If name = "numero" Or name = "data_emissao" Then items.Add(SourceItem(name, "auto", Lang.T("Automatic"), Theme.IC_GENERATE))
	Dim parent As B4XView = m.Get("content")
	Dim right As Int = m.Get("right")
	Dim top As Int = m.Get("top")
	kit.ShowMenu(parent, Me, items, right, top)
End Sub

Private Sub SourceItem (Name As String, Source As String, Text As String, Icon As Int) As Map
	Dim m As Map
	m.Initialize
	m.Put("action", "Set_Source")
	m.Put("value", Array As String(Name, Source))
	m.Put("text", Text)
	m.Put("icon", Icon)
	m.Put("row", Theme.RowText)
	m.Put("color", Theme.TextMain)
	Return m
End Sub

Private Sub Set_Source (Value As Object)
	Dim v() As String = Value
	mBatch.SetSource(v(0), v(1))
	page.Redraw
End Sub

Private Sub Common_Changed (Name As Object, Text As String)
	'Creating the field also raises this event, with the value already saved
	If mBatch.CommonValue(Name) = Text.Trim Then Return
	mBatch.SaveCommonValue(Name, Text)
	UpdateAction
End Sub

Private Sub DrawPeopleBar (Host As B4XView, Left As Int, Top As Int, Width As Int)
	Dim y As Int = Top
	Dim x As Int = Left + Width
	If Width < 760dip Then y = Top + 46dip
	Host.AddView(kit.CreateButton(Me, "Add_Person", "", Lang.T("Add"), Theme.IC_ADD_PERSON, "soft", 116dip, 36dip), x - 116dip, y, 116dip, 36dip)
	Host.AddView(kit.CreateButton(Me, "Invert_All", "", Lang.T("Invert"), Theme.IC_INVERT, "outline", 116dip, 36dip), x - 240dip, y, 116dip, 36dip)
	'One button for both actions; the text follows what is ticked
	Dim b As B4XView = kit.CreateClickable(Me, "Toggle_All", "", Theme.Surface, Theme.SurfaceHover, Theme.Line, 8dip)
	lblToggle = kit.CreateLabel("", 14, Theme.TextMain, True, "CENTER", "CENTER")
	b.AddView(lblToggle, 6dip, 0, 146dip, 36dip)
	Host.AddView(b, x - 406dip, y, 158dip, 36dip)
End Sub

Private Sub DrawPeople (Content As B4XView, Left As Int, Width As Int) As Int
	Dim total As Int = mBatch.People.Size
	Dim visible As Int = Min(MAX_ROWS, total)
	Dim height As Int = 52dip + visible * 44dip
	If total > visible Then height = height + 36dip
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, 0, Width, height)
	lblPeople = kit.CreateLabel("", 14, Theme.TextMuted, True, "CENTER", "LEFT")
	c.AddView(lblPeople, 18dip, 8dip, Width - 36dip, 30dip)

	'Shows the name and one more column: the course if there is one, or the next in Excel
	Dim first As String = mBatch.ColumnOf("nome")
	If first = "" Then first = mBatch.Headings.Get(0)
	Dim second As String = mBatch.ColumnOf("curso")
	If second = "" And mBatch.Headings.IndexOf("curso") >= 0 Then second = "curso"
	If second = "" And mBatch.Headings.Size > 1 Then second = mBatch.Headings.Get(1)

	Rows.Initialize
	Dim rowWidth As Int = Width - 100dip
	For i = 0 To visible - 1
		Dim data As Map = mBatch.PersonData(i)
		Dim y As Int = 42dip + i * 44dip
		Dim row As B4XView = kit.CreateClickable(Me, "Toggle_Person", i, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, 8dip)
		c.AddView(row, 8dip, y, rowWidth, 42dip)
		Dim ticked As B4XView = kit.CreateIcon(Theme.IC_CHECKED, Theme.RowAccent, 20dip)
		Dim empty As B4XView = kit.CreateIcon(Theme.IC_SQUARE, Theme.ROW_GREY, 20dip)
		row.AddView(ticked, 12dip, 11dip, 20dip, 20dip)
		row.AddView(empty, 12dip, 11dip, 20dip, 20dip)
		Dim space As Int = rowWidth - 200dip
		Dim middle As Int = space * 0.56
		row.AddView(kit.CreateLabel(data.GetDefault(first, ""), 14, Theme.TextMain, False, "CENTER", "LEFT"), 46dip, 0, middle - 8dip, 42dip)
		If second <> "" Then row.AddView(kit.CreateLabel(data.GetDefault(second, ""), 14, Theme.TextMuted, False, "CENTER", "LEFT"), 46dip + middle, 0, space - middle - 8dip, 42dip)
		Dim problem As String = mBatch.ProblemOf(i)
		If problem = "" Then
			row.AddView(kit.CreateLabel(Lang.T("Ready"), 13, Theme.Success, True, "CENTER", "LEFT"), rowWidth - 150dip, 0, 146dip, 42dip)
		Else
			row.AddView(kit.CreateLabel(problem, 13, Theme.Warning, True, "CENTER", "LEFT"), rowWidth - 150dip, 0, 146dip, 42dip)
		End If
		c.AddView(kit.CreateIconButton(Me, "Edit_Person", i, Theme.IC_EDIT, Theme.RowText, Theme.SurfaceHover, 38dip, 38dip), Width - 86dip, y + 2dip, 38dip, 38dip)
		c.AddView(kit.CreateIconButton(Me, "Ask_Remove", i, Theme.COLOR_TRASH, Theme.ROW_COLOR, Theme.DangerSoft, 38dip, 38dip), Width - 46dip, y + 2dip, 38dip, 38dip)
		Dim m As Map
		m.Initialize
		m.Put("ticked", ticked)
		m.Put("empty", empty)
		Rows.Add(m)
	Next
	If total > visible Then
		c.AddView(kit.CreateLabel(Lang.F("and {1} more participants, who are also generated if ticked.", total - visible), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 24dip, height - 38dip, Width - 48dip, 28dip)
	End If
	UpdateTicks
	Return height
End Sub

Private Sub UpdateTicks
	For i = 0 To Rows.Size - 1
		Dim m As Map = Rows.Get(i)
		Dim ticked As B4XView = m.Get("ticked")
		Dim empty As B4XView = m.Get("empty")
		ticked.Visible = mBatch.IsSelected(i)
		empty.Visible = Not(mBatch.IsSelected(i))
	Next
	lblPeople.Text = Lang.F2("{1} of {2} ticked", mBatch.CountSelected, mBatch.People.Size)
	If mBatch.AllSelected Then
		lblToggle.Text = Lang.T("Untick all")
	Else
		lblToggle.Text = Lang.T("Tick all")
	End If
End Sub

Private Sub Toggle_Person (Index As Object)
	Dim i As Int = Index
	mBatch.SelectPerson(i, Not(mBatch.IsSelected(i)))
	UpdateTicks
	UpdateAction
End Sub

Private Sub Toggle_All (Value As Object)
	mBatch.SelectAll(Not(mBatch.AllSelected))
	UpdateTicks
	UpdateAction
End Sub

Private Sub Invert_All (Value As Object)
	mBatch.InvertSelection
	UpdateTicks
	UpdateAction
End Sub

Private Sub Ask_Remove (Index As Object)
	Dim i As Int = Index
	Dim column As String = mBatch.ColumnOf("nome")
	If column = "" Then column = mBatch.Headings.Get(0)
	Dim name As String = mBatch.PersonData(i).GetDefault(column, "")
	page.AskConfirm(Lang.T("Remove this participant?"), Lang.F("{1} leaves this batch. The Excel file does not change.", name), Lang.T("Remove"), Me, "Remove_Person", i)
End Sub

Private Sub Remove_Person (Index As Object)
	mBatch.RemovePerson(Index)
	page.Redraw
End Sub

Private Sub Add_Person (Value As Object)
	OpenPerson(-1)
End Sub

Private Sub Edit_Person (Index As Object)
	OpenPerson(Index)
End Sub

'Index -1 is a new participant.
Private Sub OpenPerson (Index As Int)
	DraftIndex = Index
	Draft.Initialize
	Dim title As String = Lang.T("New participant")
	If Index >= 0 Then
		title = Lang.T("Edit participant")
		Dim data As Map = mBatch.PersonData(Index)
		For i = 0 To mBatch.Headings.Size - 1
			Draft.Put(mBatch.Headings.Get(i), data.GetDefault(mBatch.Headings.Get(i), ""))
		Next
	End If
	Dim count As Int = mBatch.Headings.Size
	Dim width As Int = page.DialogWidth(520dip)
	Dim height As Int = page.DialogHeight(130dip + count * 68dip)
	Dim box As B4XView = page.OpenDialog(width, height)
	box.AddView(kit.CreateLabel(title, 18, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, 16dip, width - 48dip, 32dip)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	For i = 0 To count - 1
		Dim heading As String = mBatch.Headings.Get(i)
		content.AddView(kit.CreateLabel(mBatch.TitleOf(heading), 13, Theme.TextMuted, True, "CENTER", "LEFT"), 24dip, i * 68dip, width - 48dip, 22dip)
		content.AddView(kit.CreateField(Me, "Draft_Changed", heading, Draft.GetDefault(heading, ""), False), 24dip, 24dip + i * 68dip, width - 48dip, 38dip)
	Next
	box.AddView(kit.CreateScroll(content, width - 4dip, count * 68dip), 2dip, 56dip, width - 4dip, height - 128dip)
	box.AddView(kit.CreateButton(page, "Close_Dialog", "", Lang.T("Cancel"), -1, "outline", 110dip, 42dip), width - 256dip, height - 60dip, 110dip, 42dip)
	box.AddView(kit.CreateButton(Me, "Save_Person", "", Lang.T("Save"), Theme.IC_SAVE, "primary", 118dip, 42dip), width - 138dip, height - 60dip, 118dip, 42dip)
End Sub

Private Sub Draft_Changed (Heading As Object, Text As String)
	Draft.Put(Heading, Text)
End Sub

Private Sub Save_Person (Value As Object)
	Dim data As Map
	data.Initialize
	Dim filled As Boolean = False
	For i = 0 To mBatch.Headings.Size - 1
		Dim heading As String = mBatch.Headings.Get(i)
		Dim text As String = Draft.GetDefault(heading, "")
		If text.Trim <> "" Then filled = True
		data.Put(heading, text.Trim)
	Next
	If filled = False Then
		page.ShowToast(Lang.T("Fill in at least one field."))
		Return
	End If
	If DraftIndex < 0 Then
		mBatch.AddPerson(data)
		DraftIndex = mBatch.People.Size - 1
	End If
	mBatch.SavePerson(DraftIndex, data)
	page.CloseDialog
	page.Redraw
End Sub
#End Region

#Region 3. Output
'pdf, original or both.
Private Sub OutputFormat As String
	Dim defaultFormat As String = "pdf"
	If CanMakePdf = False Then defaultFormat = "original"
	Return Database.GetSetting("output_format", defaultFormat)
End Sub

Private Sub CanMakePdf As Boolean
	#If B4J
	Return pdf.CanConvert(mBatch.TemplateFormat)
	#Else
	Return False
	#End If
End Sub

Private Sub DrawOutput (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, HostWidth As Int)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim format As String = mBatch.TemplateFormat
	Dim program As String = TemplateLibrary.ProgramName(format)
	Dim inner As Int = Width - 36dip

	Dim c As B4XView = DrawCard(content, Lang.T("Format"), Left, 0, Width, 138dip)
	Dim w As Int = (inner - 24dip) / 3
	Dim selected As String = OutputFormat
	DrawOption(c, "Set_Format", "pdf", "PDF", "PDF", Lang.T("To print and send"), selected = "pdf", 18dip, 48dip, w)
	DrawOption(c, "Set_Format", "original", format, program, Lang.T("To edit afterwards"), selected = "original", 30dip + w, 48dip, w)
	DrawOption(c, "Set_Format", "both", "PDF", Lang.F("PDF and {1}", program), Lang.T("Two files per person"), selected = "both", 42dip + 2 * w, 48dip, w)

	c = DrawCard(content, Lang.T("Save as"), Left, 154dip, Width, 138dip)
	Dim zip As Boolean = (Database.GetSetting("output_zip", "0") = "1")
	DrawOption(c, "Set_Zip", "0", "", Lang.T("Folder"), Lang.T("Separate files"), Not(zip), 18dip, 48dip, w)
	DrawOption(c, "Set_Zip", "1", "ZIP", "ZIP", Lang.T("One file with everything"), zip, 30dip + w, 48dip, w)
	c.AddView(kit.CreateLabel(TemplateLibrary.DocumentsFolder, 12, Theme.TextMuted, False, "CENTER", "LEFT"), 48dip + 2 * w, 44dip, w - 6dip, 36dip)
	#If B4J
	c.AddView(kit.CreateButton(page, "Choose_Folder", "", Lang.T("Change folder"), Theme.IC_FOLDER, "outline", 150dip, 36dip), 48dip + 2 * w, 84dip, 150dip, 36dip)
	#End If

	'File names: fields of the Excel file and of the template
	Dim fields As List
	fields.Initialize
	fields.AddAll(mBatch.Headings)
	For i = 0 To mBatch.Placeholders.Size - 1
		If fields.IndexOf(mBatch.Placeholders.Get(i)) = -1 Then fields.Add(mBatch.Placeholders.Get(i))
	Next
	Dim columns As Int = Max(2, Floor((inner + 8dip) / 140dip))
	Dim chipWidth As Int = (inner - (columns - 1) * 8dip) / columns
	Dim chipsHeight As Int = Ceil(fields.Size / columns) * 40dip
	c = DrawCard(content, Lang.T("File names"), Left, 308dip, Width, 138dip + chipsHeight)
	c.AddView(kit.CreateField(Me, "Pattern_Changed", "", mBatch.NamePattern, False), 18dip, 48dip, inner, 40dip)
	lblExample = kit.CreateLabel("", 13, Theme.TextMuted, False, "CENTER", "LEFT")
	c.AddView(lblExample, 18dip, 92dip, inner, 28dip)
	UpdateExample
	For i = 0 To fields.Size - 1
		Dim name As String = fields.Get(i)
		Dim chipText As String = TemplateLibrary.PlaceholderLabel(name)
		If mBatch.Headings.IndexOf(name) >= 0 Then chipText = mBatch.TitleOf(name)
		c.AddView(kit.CreateButton(Me, "Insert_Name", name, chipText, -1, "soft", chipWidth, 32dip), 18dip + (i Mod columns) * (chipWidth + 8dip), 126dip + Floor(i / columns) * 40dip, chipWidth, 32dip)
	Next
	Host.AddView(kit.CreateScroll(content, HostWidth, 454dip + chipsHeight), 0, Top, HostWidth, Height)
End Sub

Private Sub DrawCard (Content As B4XView, Title As String, Left As Int, Top As Int, Width As Int, Height As Int) As B4XView
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, Height)
	c.AddView(kit.CreateLabel(Title, 16, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 12dip, Width - 36dip, 28dip)
	Return c
End Sub

Private Sub DrawOption (Parent As B4XView, Action As String, Value As String, Icon As String, Title As String, Text As String, Selected As Boolean, Left As Int, Top As Int, Width As Int)
	Dim back As Int = Theme.Surface
	Dim hover As Int = Theme.SurfaceHover
	Dim border As Int = Theme.Line
	If Selected Then
		back = Theme.AccentSoft
		hover = Theme.AccentSoft
		border = Theme.Accent
	End If
	Dim p As B4XView = kit.CreateClickable(Me, Action, Value, back, hover, border, 10dip)
	Parent.AddView(p, Left, Top, Width, 72dip)
	If Icon = "" Then
		p.AddView(kit.CreateIcon(Theme.IC_FOLDER, Theme.RowAccent, 28dip), 16dip, 22dip, 28dip, 28dip)
	Else
		p.AddView(kit.CreateFormatIcon(Icon, 32dip), 14dip, 20dip, 32dip, 32dip)
	End If
	p.AddView(kit.CreateLabel(Title, 14, Theme.TextMain, True, "BOTTOM", "LEFT"), 58dip, 12dip, Width - 64dip, 24dip)
	p.AddView(kit.CreateLabel(Text, 12, Theme.TextMuted, False, "TOP", "LEFT"), 58dip, 38dip, Width - 64dip, 22dip)
End Sub

Private Sub Set_Format (Value As Object)
	Database.SaveSetting("output_format", Value)
	page.Redraw
End Sub

Private Sub Set_Zip (Value As Object)
	Database.SaveSetting("output_zip", Value)
	page.Redraw
End Sub

Private Sub Pattern_Changed (Value As Object, Text As String)
	If Text = mBatch.NamePattern Then Return
	Database.SaveSetting("name_pattern", Text)
	UpdateExample
End Sub

Private Sub UpdateExample
	Dim extension As String = ".pdf"
	If OutputFormat = "original" Then extension = "." & mBatch.TemplateFormat.ToLowerCase
	lblExample.Text = Lang.F("Example: {1}", mBatch.ExampleName & extension)
End Sub

Private Sub Insert_Name (Name As Object)
	If kit.InsertInField("{{" & Name & "}}") = False Then page.ShowToast(Lang.T("Click the file name first."))
End Sub
#End Region

#Region 4. Generation
Private Sub DrawWaiting (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, Width, Height)
	Dim y As Int = Height / 2 - 50dip
	Dim total As Int = Max(1, mBatch.TotalToGenerate)
	Dim text As String = Lang.F2("Filling in {1} of {2}", Position, total)
	If Phase = "pdf" Then text = Lang.F2("Creating PDF {1} of {2}", Position, total)
	c.AddView(kit.CreateLabel(text, 18, Theme.TextMain, True, "CENTER", "CENTER"), 20dip, y, Width - 40dip, 34dip)
	Dim w As Int = Min(460dip, Width - 60dip)
	c.AddView(kit.CreateCard(Theme.SurfaceHover, Theme.SurfaceHover, 5dip), (Width - w) / 2, y + 48dip, w, 10dip)
	If Position > 0 Then c.AddView(kit.CreateCard(Theme.PRIMARY, Theme.PRIMARY, 5dip), (Width - w) / 2, y + 48dip, Max(10dip, w * Min(1, Position / total)), 10dip)
End Sub

Private Sub Generate_All (Value As Object)
	If Generating Then Return
	Dim problem As String = Obstacle
	If problem <> "" Then
		page.ShowToast(problem)
		Return
	End If
	Try
		mBatch.StartGeneration(OutputFormat)
		Generating = True
	Catch
		Log(LastException)
	End Try
	If Generating = False Then
		page.ShowToast(Lang.T("The template could not be read. Open it in its own program and save it again."))
		Return
	End If
	Stopping = False
	Phase = "fill"
	Position = 0
	CurrentStep = 4
	page.Redraw
	CallSubDelayed(Me, "Generate_Next")
End Sub

'A few documents at a time, so the window never freezes.
Private Sub Generate_Next
	If Stopping Then
		StopNow(Lang.T("Generation cancelled."))
		Return
	End If
	Dim failed As Boolean = False
	Try
		For i = 1 To 5
			If Position < mBatch.TotalToGenerate Then
				mBatch.GenerateOne(Position)
				Position = Position + 1
			End If
		Next
	Catch
		Log(LastException)
		failed = True
	End Try
	If failed Then
		StopNow(Lang.F("It stopped at document {1}. Check the free space on the disk.", Position + 1))
		Return
	End If
	If Position < mBatch.TotalToGenerate Then
		ShowProgress
		CallSubDelayed(Me, "Generate_Next")
		Return
	End If
	If OutputFormat = "original" Then
		FinishNow
		Return
	End If
	#If B4J
	Phase = "pdf"
	Position = 0
	ShowProgress
	pdf.Convert(mBatch.WorkFiles, mBatch.TemplateFormat, TemplateLibrary.TempFolder)
	#End If
End Sub

Private Sub ShowProgress
	If page.IsShowing("batch") Then page.Redraw
End Sub

Private Sub Pdf_Progress (Done As Int)
	If Generating = False Or Done <= Position Then Return
	Position = Done
	ShowProgress
End Sub

Private Sub Pdf_Finished (Done As Int)
	If Generating = False Then Return
	If Stopping Then
		StopNow(Lang.T("Generation cancelled."))
	Else
		FinishNow
	End If
End Sub

Private Sub FinishNow
	Dim failed As Int = -1
	Try
		failed = mBatch.FinishGeneration(Database.GetSetting("output_zip", "0") = "1")
	Catch
		Log(LastException)
	End Try
	If failed < 0 Then
		StopNow(Lang.T("The documents could not be saved. Check the folder or choose another one."))
		Return
	End If
	Generating = False
	page.Redraw
	If failed > 0 Then page.ShowToast(Lang.F("Not converted to PDF: {1}. They stay in the format of the template.", Lang.Documents(failed)))
End Sub

Private Sub StopNow (Message As String)
	Generating = False
	CurrentStep = 3
	page.Redraw
	page.ShowToast(Message)
End Sub

Private Sub Stop_Generating (Value As Object)
	Stopping = True
	#If B4J
	If Phase = "pdf" Then pdf.Cancel
	#End If
End Sub
#End Region
