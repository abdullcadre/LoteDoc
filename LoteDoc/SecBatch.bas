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
	Private pdf As PdfTools
	Private CurrentStep As Int = 1
	Private CurrentTab As String = "people"
	Private pnlAction As B4XView
	Private lblExample As B4XView
	Private people As DataList
	Private picker As DataList
	Private pnlPicker As B4XView
	Private templates As SecTemplates
	Private Draft As Map
	Private DraftIndex As Int
	Private AcceptedRepeats As String
	Private Generating As Boolean
	Private Stopping As Boolean
	Private Phase As String
	Private Position As Int
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, NewBatch As Batch, mDocuments As SecDocuments, mTemplates As SecTemplates, mCards As TemplateCards)
	kit = mKit
	page = mPage
	mBatch = NewBatch
	documents = mDocuments
	templates = mTemplates
	people.Initialize(kit, page, Me)
	people.ClickPicks = True
	picker.Initialize(kit, page, Me)
	picker.UseCards(mCards)
	picker.AsCards = True
	picker.CanPick = False
	picker.InWindow = True
	pdf.Initialize(Me)
End Sub

Public Sub IsGenerating As Boolean
	Return Generating
End Sub

'Back to the first step, after choosing another template or list.
Public Sub Restart
	CurrentStep = 1
	CurrentTab = "people"
	AcceptedRepeats = ""
	people.ResetView
End Sub

'Keeps the batch in the drafts, to continue later.
Public Sub SaveDraft As Boolean
	Return mBatch.SaveDraft(Min(3, CurrentStep))
End Sub

'Opens a draft in the step where it was, or in the first one that is not complete.
Public Sub OpenDraft (Id As Int)
	Restart
	Dim wanted As Int = mBatch.LoadDraft(Id)
	Do While wanted > 1
		If CanGo(wanted) Then Exit
		wanted = wanted - 1
	Loop
	CurrentStep = wanted
End Sub

Private Sub Save_Draft (Value As Object)
	If SaveDraft Then
		page.UpdateSide
		UpdateAction
		page.ShowToast(Lang.T("Draft saved. Continue it later in Drafts."))
	Else
		page.ShowToast(Lang.T("The draft could not be saved."))
	End If
End Sub

'True if starting again would lose something.
Public Sub HasWork As Boolean
	Return mBatch.People.Size > 0 And mBatch.HasUnsaved
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	DrawSteps(Host, margin, 0, usable)
	Dim top As Int = 58dip
	If page.IsCompact Then top = 70dip
	Dim bodyHeight As Int = Height - top - 90dip
	If CurrentStep = 4 And Generating = False And mBatch.HasResults = False Then CurrentStep = 1
	Select CurrentStep
		Case 1
			DrawFiles(Host, margin, top, usable, bodyHeight, Width)
		Case 2
			DrawData(Host, margin, top, usable, bodyHeight, Width)
		Case 3
			DrawOutput(Host, margin, top, usable, bodyHeight, Width)
		Case Else
			If Generating = False Then
				documents.SetDocuments(mBatch.OutputPath, mBatch.OutputFiles)
				documents.Draw(Host, margin, top, usable, bodyHeight, 0)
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
	Dim normal As Int = (Width - 24dip) / 4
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
		Else If CanGo(number) Then
			circle = Theme.AccentSoft
			color = Theme.TextMain
			numberColor = Theme.Accent
		End If
		Dim hover As Int = back
		If number <> CurrentStep And CanGo(number) Then hover = Theme.SurfaceHover
		Dim w As Int = normal
		'The last one ends exactly at the margin
		If i = 3 Then w = Width - 3 * (normal + 8dip)
		Dim p As B4XView = kit.CreateClickable(Me, "Go_Step", number, back, hover, border, 10dip)
		Dim small As Boolean = page.IsCompact
		Dim c As B4XView = kit.CreateCard(circle, circle, 13dip)
		If small Then
			'The name goes below the number
			Host.AddView(p, Left + i * (normal + 8dip), Top, w, 58dip)
			p.AddView(c, (w - 26dip) / 2, 6dip, 26dip, 26dip)
			p.AddView(kit.CreateLabel(titles(i), 11, color, True, "CENTER", "CENTER"), 0, 34dip, w, 20dip)
		Else
			Host.AddView(p, Left + i * (normal + 8dip), Top, w, 44dip)
			p.AddView(c, 10dip, 9dip, 26dip, 26dip)
		End If
		If number <> CurrentStep And IsDone(number) Then
			c.AddView(kit.CreateIcon(Theme.IC_SAVE, Theme.RowAccent, 14dip), 6dip, 6dip, 14dip, 14dip)
		Else
			c.AddView(kit.CreateLabel(number, 13, numberColor, True, "CENTER", "CENTER"), 0, 0, 26dip, 26dip)
		End If
		If small = False And w > 110dip Then p.AddView(kit.CreateLabel(titles(i), 14, color, True, "CENTER", "LEFT"), 46dip, 0, w - 50dip, 44dip)
	Next
End Sub

'A step is open when all the ones before it are complete.
Private Sub CanGo (Number As Int) As Boolean
	If Number = 4 Then Return mBatch.HasResults
	For i = 1 To Number - 1
		If ObstacleOf(i) <> "" Then Return False
	Next
	Return True
End Sub

Private Sub IsDone (Number As Int) As Boolean
	If Number = 4 Then Return mBatch.HasResults
	Return CanGo(Number) And ObstacleOf(Number) = ""
End Sub

Private Sub Go_Step (Number As Object)
	Dim n As Int = Number
	If Generating Or n = CurrentStep Then Return
	If CurrentStep < 3 And n = 3 And CanGo(n) Then
		If CurrentStep = 1 Then
			CurrentTab = "people"
			CurrentStep = 2
			page.Redraw
		End If
		Next_Step("")
		Return
	End If
	If CanGo(n) Then
		CurrentStep = n
		page.Redraw
		Return
	End If
	'Goes to the first incomplete step and says what is missing there
	For i = 1 To 3
		Dim problem As String = ObstacleOf(i)
		If problem <> "" Then
			CurrentStep = i
			page.Redraw
			page.ShowToast(problem)
			Return
		End If
	Next
	page.ShowToast(Lang.T("Generate the documents first."))
End Sub

Private Sub ObstacleOf (Number As Int) As String
	Dim problem As String = ""
	Select Number
		Case 1
			problem = mBatch.ObstacleFiles
		Case 2
			problem = mBatch.ObstacleFields
			If problem = "" Then problem = mBatch.ObstaclePeople
		Case 3
			If OutputFormat <> "original" And CanMakePdf = False Then
				problem = Lang.T("PDF and PNG need Microsoft Edge or Chrome on this computer. Choose the other format.")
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
		If page.IsCompact Then
			Dim half As Int = (width - 32dip) / 2
			pnlAction.AddView(kit.CreateButton(Me, "Go_Step", 3, Lang.T("Generate again"), -1, "outline", half, 42dip), 12dip, 12dip, half, 42dip)
			pnlAction.AddView(kit.CreateButton(page, "New_Batch", "", Lang.T("New batch"), Theme.IC_PLUS, "primary", half, 42dip), 20dip + half, 12dip, half, 42dip)
			Return
		End If
		pnlAction.AddView(kit.CreateIcon(Theme.IC_OK, Theme.RowAccent, 24dip), 18dip, 21dip, 24dip, 24dip)
		pnlAction.AddView(kit.CreateLabel(Lang.F("Created: {1}", Lang.Documents(mBatch.TotalCreated)), 15, Theme.TextMain, True, "CENTER", "LEFT"), 54dip, 0, width - 380dip, 66dip)
		pnlAction.AddView(kit.CreateButton(Me, "Go_Step", 3, Lang.T("Generate again"), -1, "outline", 146dip, 42dip), width - 304dip, 12dip, 146dip, 42dip)
		pnlAction.AddView(kit.CreateButton(page, "New_Batch", "", Lang.T("New batch"), Theme.IC_PLUS, "primary", 134dip, 42dip), width - 146dip, 12dip, 134dip, 42dip)
		Return
	End If
	Dim textLeft As Int = 18dip
	If CurrentStep > 1 And page.IsCompact Then
		pnlAction.AddView(kit.CreateIconButton(Me, "Go_Step", CurrentStep - 1, Theme.IC_BACK, Theme.RowText, Theme.SurfaceHover, 42dip, 42dip), 12dip, 12dip, 42dip, 42dip)
	Else If CurrentStep > 1 Then
		pnlAction.AddView(kit.CreateButton(Me, "Go_Step", CurrentStep - 1, Lang.T("Back"), Theme.IC_BACK, "outline", 104dip, 42dip), 12dip, 12dip, 104dip, 42dip)
		textLeft = 130dip
	End If
	Dim nextWidth As Int = 134dip
	If CurrentStep = 3 Then nextWidth = 214dip
	Dim right As Int = width - nextWidth - 12dip
	If mBatch.HasUnsaved Then
		'Only the icon on narrow screens
		Dim save As B4XView
		If width >= 680dip Then
			right = right - 196dip
			save = kit.CreateButton(Me, "Save_Draft", "", Lang.T("Save draft"), Theme.IC_DRAFTS, "outline", 188dip, 42dip)
			pnlAction.AddView(save, right, 12dip, 188dip, 42dip)
		Else
			right = right - 50dip
			save = kit.CreateIconButton(Me, "Save_Draft", "", Theme.IC_DRAFTS, Theme.RowText, Theme.SurfaceHover, 42dip, 42dip)
			pnlAction.AddView(kit.Tip(save, Lang.T("Save draft")), right, 12dip, 42dip, 42dip)
		End If
	End If
	Dim problem As String = ObstacleOf(CurrentStep)
	Dim style As String = "primary"
	If problem <> "" Then
		style = "soft"
		'On a phone there is no room: the message appears when the button is pressed
		If page.IsCompact = False Then pnlAction.AddView(kit.CreateIcon(Theme.IC_WARNING, Theme.RowText, 20dip), textLeft, 23dip, 20dip, 20dip)
		If page.IsCompact = False Then pnlAction.AddView(kit.CreateLabel(problem, 14, Theme.TextMain, False, "CENTER", "LEFT"), textLeft + 30dip, 0, right - textLeft - 42dip, 66dip)
	End If
	If CurrentStep = 3 Then
		pnlAction.AddView(kit.CreateButton(Me, "Generate_All", "", Lang.F("Generate {1}", Lang.Documents(mBatch.CountSelected)), Theme.IC_GENERATE, style, 214dip, 42dip), width - 226dip, 12dip, 214dip, 42dip)
	Else
		pnlAction.AddView(kit.CreateButton(Me, "Next_Step", "", Lang.T("Next"), Theme.IC_NEXT, style, 134dip, 42dip), width - 146dip, 12dip, 134dip, 42dip)
	End If
End Sub

Private Sub Next_Step (Value As Object)
	If CurrentStep >= 3 Then Return
	Dim problem As String = ObstacleOf(CurrentStep)
	If problem <> "" Then
		page.ShowToast(problem)
		If CurrentStep = 2 Then
			Dim needed As String = "people"
			If mBatch.ObstacleFields <> "" Then needed = "fields"
			If CurrentTab <> needed Then Set_Tab(needed)
		End If
		Return
	End If
	If CurrentStep = 2 Then
		Dim repeated As Map = mBatch.RepeatedTicked
		If repeated.Size > 0 And RepeatsText(repeated) <> AcceptedRepeats Then
			page.AskConfirmOption(Lang.T("Repeated names"), Lang.F("People with a name that is already on the list: {1}. Check that it is not the same person twice.", repeated.Size), Lang.T("Continue"), _
				Lang.T("Untick the repeated ones"), False, Me, "Accept_Repeats", "")
			Return
		End If
	End If
	If CurrentStep = 1 Then CurrentTab = "people"
	CurrentStep = CurrentStep + 1
	page.Redraw
End Sub

Private Sub Accept_Repeats (Value As Object, Untick As Boolean)
	Dim repeated As Map = mBatch.RepeatedTicked
	If Untick Then
		For i = 0 To repeated.Size - 1
			mBatch.SelectPerson(repeated.GetKeyAt(i), False)
		Next
	Else
		AcceptedRepeats = RepeatsText(repeated)
	End If
	Next_Step("")
End Sub

'To ask again only if the repeated people change.
Private Sub RepeatsText (Repeated As Map) As String
	Dim sb As StringBuilder
	sb.Initialize
	For i = 0 To Repeated.Size - 1
		sb.Append(Repeated.GetKeyAt(i)).Append(",")
	Next
	Return sb.ToString
End Sub
#End Region

#Region 1. Files
Private Sub DrawFiles (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, HostWidth As Int)
	Dim w As Int = Width
	Dim rowHeight As Int = 116dip
	If page.IsCompact Then rowHeight = 158dip
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, w, 2 * rowHeight + 1dip)
	Dim format As String = mBatch.TemplateFormat
	Dim name As String = Lang.T("Choose a template")
	Dim detail As String = Lang.T("PowerPoint, Word or HTML")
	If mBatch.HasTemplate Then
		name = TemplateLibrary.DisplayName(mBatch.Template)
		detail = Lang.F2("{1}, fields: {2}", TemplateLibrary.ProgramName(format), mBatch.Placeholders.Size)
	End If
	Dim tile As B4XView = DrawFileRow(c, 0, w, mBatch.HasTemplate, Lang.T("Template"), name, detail, format, "Template_Menu")
	If mBatch.HasTemplate Then
		page.TemplatePicture(tile, mBatch.Template, tile.Width, 88dip)
	Else
		tile.AddView(kit.CreateIcon(Theme.IC_TEMPLATES, Theme.RowAccent, 30dip), (tile.Width - 30dip) / 2, 29dip, 30dip, 30dip)
	End If
	c.AddView(kit.CreatePanel(Theme.Line), 18dip, rowHeight, w - 36dip, 1dip)
	Dim hasList As Boolean = (mBatch.People.Size > 0)
	name = Lang.T("Choose the Excel list")
	detail = Lang.T("The first row of the Excel file has the headings.")
	If hasList Then
		name = mBatch.ExcelFile
		detail = Lang.F2("People: {1}, columns: {2}", mBatch.People.Size, mBatch.Headings.Size)
	End If
	tile = DrawFileRow(c, rowHeight + 1dip, w, hasList, Lang.T("Participants"), name, detail, "XLSX", "Excel_Menu")
	tile.AddView(kit.CreateFormatIcon("XLSX", 44dip), (tile.Width - 44dip) / 2, 22dip, 44dip, 44dip)
	#If B4J
	If page.IsCompact = False Then Host.AddView(kit.CreateLabel(Lang.T("You can also drop the files anywhere in the window."), 13, Theme.TextMuted, False, "CENTER", "LEFT"), Left + 4dip, Top + 243dip, w, 28dip)
	#End If
End Sub

'Returns the picture area.
Private Sub DrawFileRow (Card As B4XView, Top As Int, Width As Int, Chosen As Boolean, Title As String, Name As String, Detail As String, Format As String, Action As String) As B4XView
	Dim back As Int = Theme.SurfaceSoft
	If Chosen Then back = Theme.FormatTile(Format)
	Dim tile As B4XView = kit.CreateCard(back, back, 10dip)
	Dim tileWidth As Int = 124dip
	Dim textLeft As Int = 158dip
	Dim textWidth As Int = Width - 330dip
	Dim buttonLeft As Int = Width - 148dip
	Dim buttonTop As Int = Top + 37dip
	If page.IsCompact Then
		'The button goes below the text
		tileWidth = 96dip
		textLeft = 130dip
		textWidth = Width - 144dip
		buttonLeft = 130dip
		buttonTop = Top + 110dip
	End If
	Card.AddView(tile, 18dip, Top + 14dip, tileWidth, 88dip)
	Card.AddView(kit.CreateLabel(Title, 12, Theme.TextMuted, True, "BOTTOM", "LEFT"), textLeft, Top + 14dip, textWidth, 22dip)
	Card.AddView(kit.CreateLabel(Name, 16, Theme.TextMain, True, "CENTER", "LEFT"), textLeft, Top + 36dip, textWidth, 42dip)
	Card.AddView(kit.CreateLabel(Detail, 13, Theme.TextMuted, False, "TOP", "LEFT"), textLeft, Top + 78dip, textWidth, 32dip)
	Dim text As String = Lang.T("Choose")
	If Chosen Then text = Lang.T("Change")
	If Chosen Or Action = "Template_Menu" Then
		Card.AddView(kit.CreateDropDown(Me, Action, "", text, -1, 130dip, 38dip), buttonLeft, buttonTop, 130dip, 38dip)
	Else
		Card.AddView(kit.CreateButton(Me, Action, "", text, Theme.IC_UPLOAD, "soft", 130dip, 38dip), buttonLeft, buttonTop, 130dip, 38dip)
	End If
	Return tile
End Sub

Private Sub Template_Menu (Value As Object)
	Dim menu As List
	menu.Initialize
	menu.Add(kit.MenuItem("Pick_Template", "", Lang.T("From my templates"), Theme.IC_TEMPLATES))
	menu.Add(kit.MenuItem("Pick_File", "template", Lang.T("From the computer"), Theme.IC_UPLOAD))
	If mBatch.HasTemplate Then
		Dim id As Int = mBatch.Template.Get("id")
		menu.Add(kit.MenuItem("Edit_Template", id, Lang.T("Edit texts"), Theme.IC_EDIT))
		#If B4J
		menu.Add(kit.MenuItem("Open_Template", id, templates.OpenText(mBatch.TemplateFormat), Theme.IC_EXTERNAL))
		#End If
	End If
	kit.ShowMenu(Me, menu)
End Sub

Private Sub Excel_Menu (Value As Object)
	If mBatch.People.Size = 0 Then
		Pick_File("excel")
		Return
	End If
	Dim menu As List
	menu.Initialize
	menu.Add(kit.MenuItem("Pick_File", "excel", Lang.T("From the computer"), Theme.IC_UPLOAD))
	#If B4J
	menu.Add(kit.MenuItem("Open_Excel", "", Lang.T("Open in Excel"), Theme.IC_EXTERNAL))
	menu.Add(kit.MenuItem("Ask_Reload", "", Lang.T("Read the file again"), Theme.IC_REFRESH))
	#End If
	kit.ShowMenu(Me, menu)
End Sub

Private Sub Pick_File (Kind As Object)
	page.ChooseFile(Kind)
End Sub

Private Sub Open_Template (Id As Object)
	page.OpenTemplate(Id)
End Sub

Private Sub Open_Excel (Value As Object)
	If File.Exists(mBatch.ExcelFolder, mBatch.ExcelFile) Then
		kit.OpenExternal(mBatch.ExcelFolder, mBatch.ExcelFile)
	Else
		page.ShowToast(Lang.T("The Excel file is no longer in that folder. The list stays in this batch."))
	End If
End Sub

Private Sub Ask_Reload (Value As Object)
	page.AskConfirm(Lang.T("Read the file again?"), Lang.T("Corrections made here to the participants are lost."), Lang.T("Read again"), Me, "Reload_Excel", "")
End Sub

Private Sub Reload_Excel (Value As Object)
	mBatch.SetExcel(mBatch.ExcelFolder, mBatch.ExcelFile)
	page.Redraw
	If mBatch.ErrorText <> "" Then page.ShowToast(mBatch.ErrorText)
End Sub

'Window with the templates of the library.
Private Sub Pick_Template (Value As Object)
	Dim width As Int = page.DialogWidth(860dip)
	Dim height As Int = page.DialogHeight(620dip)
	Dim box As B4XView = page.OpenDialog(width, height)
	box.AddView(kit.CreateLabel(Lang.T("Choose a template"), 18, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, 14dip, width - 100dip, 34dip)
	box.AddView(kit.CreateIconButton(page, "Close_Dialog", "", Theme.IC_CLOSE, Theme.RowText, Theme.SurfaceHover, 38dip, 38dip), width - 54dip, 12dip, 38dip, 38dip)
	picker.ResetView
	templates.FillFilters(picker)
	picker.SetItems(templates.TemplateItems(picker))
	pnlPicker = kit.CreatePanel(Theme.CLEAR)
	box.AddView(pnlPicker, 24dip, 58dip, width - 40dip, height - 70dip)
	List_Redraw("")
End Sub

Private Sub List_Redraw (Value As Object)
	pnlPicker.RemoveAllViews
	picker.Draw(pnlPicker, 0, 0, pnlPicker.Width, pnlPicker.Height, 0, 0, False)
End Sub

Private Sub Edit_Template (Id As Object)
	page.EditTemplate(Id)
End Sub
#End Region

#Region 2. Data
Private Sub DrawData (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, HostWidth As Int)
	Dim tabs As List
	tabs.Initialize
	tabs.Add(Array As String("people", Lang.F("Participants ({1})", mBatch.People.Size)))
	tabs.Add(Array As String("fields", Lang.F("Fields ({1})", mBatch.Placeholders.Size)))
	'Leaves room for the button that adds a person
	kit.AddPills(Host, Me, "Set_Tab", tabs, CurrentTab, Left, Top + 1dip, Min(146dip, (Width - 58dip) / 2))
	If CurrentTab = "people" And page.IsCompact Then
		Host.AddView(kit.CreateIconButton(Me, "Add_Person", "", Theme.IC_ADD_PERSON, Theme.RowAccent, Theme.SurfaceHover, 42dip, 38dip), Left + Width - 42dip, Top, 42dip, 38dip)
		FillPeople
		people.Draw(Host, Left, Top + 46dip, Width, Height - 46dip, 0, 0, False)
		Return
	End If
	If CurrentTab = "people" Then
		Host.AddView(kit.CreateButton(Me, "Add_Person", "", Lang.T("Add"), Theme.IC_ADD_PERSON, "soft", 112dip, 38dip), Left + Width - 112dip, Top, 112dip, 38dip)
		FillPeople
		people.Draw(Host, Left, Top, Width, Height, 316dip, 120dip, False)
		Return
	End If
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim total As Int = DrawFields(content, Left, Width)
	Host.AddView(kit.CreateScroll(content, HostWidth, total + 4dip), 0, Top + 48dip, HostWidth, Height - 48dip)
End Sub

Private Sub FillPeople
	Dim first As String = NameColumn
	Dim second As String = mBatch.ColumnOf("curso")
	If second = "" And mBatch.Headings.IndexOf("curso") >= 0 Then second = "curso"
	If second = "" And mBatch.Headings.Size > 1 Then second = mBatch.Headings.Get(1)
	people.SetEmpty(Theme.IC_ADD_PERSON, Lang.T("No participants"), Lang.T("Add people one by one, or choose another Excel list in the Files step."))
	people.SetEmptyButton(Me, "Add_Person", "", Lang.T("Add"), Theme.IC_ADD_PERSON)
	people.AddFilterEmpty("on", Theme.IC_CHECKED, Lang.T("Nobody ticked"), Lang.T("Tick the people who will receive a document."))
	people.AddFilterEmpty("off", Theme.IC_OK, Lang.T("Everyone is ticked"), Lang.T("All the people on the list will receive a document."))
	people.AddFilterEmpty("missing", Theme.IC_OK, Lang.T("No missing data"), Lang.T("Everyone has the data that the template needs."))
	people.AddFilterEmpty("repeated", Theme.IC_OK, Lang.T("No repeated names"), Lang.T("Each name appears only once on the list."))
	people.Columns.Clear
	people.Columns.Add(Array As String(mBatch.TitleOf(first), 44))
	people.Columns.Add(Array As String(mBatch.TitleOf(second), 30, "wide"))
	people.Columns.Add(Array As String(Lang.T("State"), 30))
	people.Buttons.Clear
	people.Buttons.Add(Array As String("edit", Theme.IC_EDIT, Lang.T("Edit participant")))
	people.Buttons.Add(Array As String("delete", Theme.IC_TRASH, Lang.T("Remove")))
	people.Actions.Clear
	people.Actions.Add(Array As String("delete", Lang.T("Remove"), Theme.IC_TRASH))
	people.Filters.Clear
	people.Filters.Add(Array As String("", Lang.T("All")))
	people.Filters.Add(Array As String("on", Lang.T("Ticked")))
	people.Filters.Add(Array As String("off", Lang.T("Not ticked")))
	people.Filters.Add(Array As String("missing", Lang.T("Missing data")))
	people.Filters.Add(Array As String("repeated", Lang.T("Repeated names")))
	Dim repeated As Map = mBatch.RepeatedPeople
	Dim items As List
	items.Initialize
	Dim keys As List
	keys.Initialize
	For i = 0 To mBatch.People.Size - 1
		Dim data As Map = mBatch.PersonData(i)
		Dim problem As String = mBatch.ProblemOf(i)
		Dim tags As String = "|off|"
		If mBatch.IsSelected(i) Then
			tags = "|on|"
			keys.Add("" & i)
		End If
		If problem <> "" Then tags = tags & "missing|"
		Dim state As String = Lang.T("Ready")
		If repeated.ContainsKey("" & i) Then
			tags = tags & "repeated|"
			state = Lang.T("Repeated name")
		End If
		If problem <> "" Then state = problem
		Dim m As Map = people.CreateItem(i, Array As String(data.GetDefault(first, ""), data.GetDefault(second, ""), state), tags, "")
		m.Put("tone", "ok")
		If repeated.ContainsKey("" & i) Then m.Put("tone", "warn")
		If problem <> "" Then
			m.Put("tone", "warn")
			m.Put("locked", True)
			m.Put("lock_tip", problem)
		End If
		items.Add(m)
	Next
	people.SetItems(items)
	people.SetPicked(keys)
End Sub

'Excel column with the names, or the first one.
Private Sub NameColumn As String
	Dim column As String = mBatch.ColumnOf("nome")
	If column = "" Then column = mBatch.Headings.Get(0)
	Return column
End Sub

Private Sub List_Changed (Value As Object)
	Dim keys As Map
	keys.Initialize
	Dim picked As List = people.PickedKeys
	For i = 0 To picked.Size - 1
		keys.Put(picked.Get(i), True)
	Next
	For i = 0 To mBatch.People.Size - 1
		mBatch.SelectPerson(i, keys.ContainsKey("" & i))
	Next
	UpdateAction
End Sub

Private Sub List_Open (Key As Object)
	page.UseTemplate(Key)
End Sub

Private Sub List_Button (Value As Object)
	Dim v() As String = Value
	If v(0) = "edit" Then
		OpenPerson(v(1))
	Else
		Dim one As List
		one.Initialize
		one.Add(v(1))
		AskRemove(one)
	End If
End Sub

Private Sub List_Action (Action As Object)
	AskRemove(people.PickedKeys)
End Sub

Private Sub Set_Tab (Value As Object)
	CurrentTab = Value
	page.Redraw
End Sub

'What the template expects against what the Excel file has.
Private Sub DrawFields (Content As B4XView, Left As Int, Width As Int) As Int
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Dim count As Int = mBatch.Placeholders.Size
	'On narrow screens the name of the field goes above the rest, and there are no titles
	Dim compact As Boolean = page.IsCompact
	Dim start As Int = 42dip
	Dim rowStep As Int = 44dip
	If compact Then
		start = 8dip
		rowStep = 78dip
	End If
	Dim height As Int = start + count * rowStep + 8dip
	Content.AddView(c, Left, 0, Width, height)
	Dim w1 As Int = Width * 0.28
	Dim w2 As Int = Width * 0.32
	Dim x2 As Int = 18dip + w1
	Dim x3 As Int = x2 + w2 + 14dip
	Dim w3 As Int = Width - x3 - 18dip
	If compact Then
		x2 = 18dip
		w2 = (Width - 48dip) / 2
		x3 = x2 + w2 + 12dip
		w3 = w2
	Else
		c.AddView(kit.CreateLabel(Lang.T("The template expects"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), 18dip, 6dip, w1, 32dip)
		c.AddView(kit.CreateLabel(Lang.T("Comes from"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), x2, 6dip, w2, 32dip)
		c.AddView(kit.CreateLabel(Lang.T("Value"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), x3, 6dip, w3, 32dip)
	End If
	For i = 0 To count - 1
		Dim name As String = mBatch.Placeholders.Get(i)
		Dim source As String = mBatch.SourceOf(name)
		Dim y As Int = start + i * rowStep
		If compact Then
			c.AddView(kit.CreateLabel(TemplateLibrary.PlaceholderLabel(name), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, y, Width - 36dip, 26dip)
			y = y + 28dip
		Else
			c.AddView(kit.CreateLabel(TemplateLibrary.PlaceholderLabel(name), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, y, w1 - 8dip, 40dip)
		End If
		Dim text As String = Lang.T("The same for everyone")
		If source = "excel" Then text = Lang.F("Excel: {1}", mBatch.TitleOf(mBatch.ColumnOf(name)))
		If source = "auto" Then text = Lang.T("Automatic")
		Dim b As B4XView = kit.CreateDropDown(Me, "Choose_Source", name, text, -1, w2, 38dip)
		c.AddView(b, x2, y, w2, 38dip)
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

Private Sub Choose_Source (Name As Object)
	Dim field As String = Name
	Dim items As List
	items.Initialize
	items.Add(kit.MenuItem("Set_Source", Array As String(field, "common"), Lang.T("The same for everyone"), Theme.IC_EDIT))
	If field = "numero" Or field = "data_emissao" Then items.Add(kit.MenuItem("Set_Source", Array As String(field, "auto"), Lang.T("Automatic"), Theme.IC_GENERATE))
	For i = 0 To mBatch.Headings.Size - 1
		Dim heading As String = mBatch.Headings.Get(i)
		items.Add(kit.MenuItem("Set_Source", Array As String(field, "excel:" & heading), Lang.F("Excel: {1}", mBatch.TitleOf(heading)), Theme.IC_LIST))
	Next
	kit.ShowMenu(Me, items)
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

Private Sub AskRemove (Keys As List)
	Dim text As String = Lang.F("Leaving this batch: {1}. The Excel file does not change.", Keys.Size)
	If Keys.Size = 1 Then text = Lang.F("{1} leaves this batch. The Excel file does not change.", mBatch.PersonData(Keys.Get(0)).GetDefault(NameColumn, ""))
	page.AskConfirm(Lang.T("Remove from the batch?"), text, Lang.T("Remove"), Me, "Remove_People", Keys)
End Sub

Private Sub Remove_People (Keys As Object)
	Dim list1 As List = Keys
	'From the last to the first, so the positions stay right
	For i = list1.Size - 1 To 0 Step -1
		mBatch.RemovePerson(list1.Get(i))
	Next
	people.ClearPicked
	page.Redraw
End Sub

Private Sub Add_Person (Value As Object)
	OpenPerson(-1)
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
'pdf, original, both or png.
Private Sub OutputFormat As String
	Dim defaultFormat As String = "pdf"
	If CanMakePdf = False Then defaultFormat = "original"
	Return Database.GetSetting("output_format", defaultFormat)
End Sub

Private Sub CanMakePdf As Boolean
	Return pdf.CanConvert(mBatch.TemplateFormat)
End Sub

'One card with four lines, always visible without scrolling.
Private Sub DrawOutput (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, HostWidth As Int)
	If page.IsCompact Then
		DrawOutputPhone(Host, Left, Top, Width, Height)
		Return
	End If
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, Width, 300dip)
	Dim x As Int = 150dip
	Dim itemWidth As Int = (Width - x - 18dip - 8dip) / 3
	'Everything on the right ends where the options end
	Dim free As Int = 3 * itemWidth + 8dip
	Dim w As Int = x + free + 18dip
	Dim program As String = TemplateLibrary.ProgramName(mBatch.TemplateFormat)

	DrawTitle(c, 0, w, Lang.T("Format"))
	Dim formats As List
	formats.Initialize
	formats.Add(Array As String("pdf", "PDF", "PDF"))
	formats.Add(Array As String("original", program, mBatch.TemplateFormat))
	formats.Add(Array As String("both", Lang.T("Both"), "PDF+" & mBatch.TemplateFormat))
	formats.Add(Array As String("png", "PNG", "PNG"))
	kit.AddSegments(c, Me, "Set_Format", formats, OutputFormat, x, 13dip, (free - 8dip) / 4, 44dip)

	DrawTitle(c, 1, w, Lang.T("Save as"))
	Dim modes As List
	modes.Initialize
	modes.Add(Array As String("files", Lang.T("Separate files"), Theme.IC_FILES))
	If OutputFormat = "pdf" Then modes.Add(Array As String("single", Lang.T("A single PDF"), "PDF"))
	modes.Add(Array As String("zip", "ZIP", "ZIP"))
	kit.AddSegments(c, Me, "Set_Mode", modes, OutputMode, x, 83dip, itemWidth, 44dip)

	DrawTitle(c, 2, w, Lang.T("Folder"))
	Dim folder As String = TemplateLibrary.FullPath(TemplateLibrary.DocumentsFolder)
	Dim lbl As B4XView = kit.CreateLabel(folder, 13, Theme.TextMuted, False, "CENTER", "LEFT")
	c.AddView(kit.Tip(lbl, folder), x, 154dip, free - 164dip, 42dip)
	#If B4J
	c.AddView(kit.CreateButton(page, "Choose_Folder", "", Lang.T("Change folder"), Theme.IC_FOLDER, "outline", 152dip, 40dip), x + free - 152dip, 155dip, 152dip, 40dip)
	#End If

	DrawTitle(c, 3, w, Lang.T("File names"))
	lblExample = kit.CreateLabel("", 12, Theme.TextMuted, False, "TOP", "LEFT")
	If OutputMode = "single" Then
		c.AddView(kit.CreateLabel(Lang.T("A single PDF gets the name of the event and the date."), 13, Theme.TextMuted, False, "CENTER", "LEFT"), x, 218dip, free, 54dip)
	Else
		c.AddView(kit.CreateField(Me, "Pattern_Changed", "", mBatch.NamePattern, False), x, 220dip, free - 164dip, 40dip)
		c.AddView(kit.CreateDropDown(Me, "Name_Menu", "", Lang.T("Insert a field"), -1, 152dip, 40dip), x + free - 152dip, 220dip, 152dip, 40dip)
		c.AddView(lblExample, x + 2dip, 264dip, free, 24dip)
	End If
	UpdateExample
End Sub

'The same choices, one below the other.
Private Sub DrawOutputPhone (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim c As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim w As Int = Width - 36dip
	Dim program As String = TemplateLibrary.ProgramName(mBatch.TemplateFormat)
	c.AddView(kit.CreateLabel(Lang.T("Format"), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 12dip, w, 26dip)
	Dim first As List
	first.Initialize
	first.Add(Array As String("pdf", "PDF", "PDF"))
	first.Add(Array As String("original", program, mBatch.TemplateFormat))
	kit.AddSegments(c, Me, "Set_Format", first, OutputFormat, 18dip, 42dip, (w - 8dip) / 2, 44dip)
	Dim second As List
	second.Initialize
	second.Add(Array As String("both", Lang.T("Both"), "PDF+" & mBatch.TemplateFormat))
	second.Add(Array As String("png", "PNG", "PNG"))
	kit.AddSegments(c, Me, "Set_Format", second, OutputFormat, 18dip, 92dip, (w - 8dip) / 2, 44dip)
	c.AddView(kit.CreatePanel(Theme.Line), 18dip, 152dip, w, 1dip)
	c.AddView(kit.CreateLabel(Lang.T("Save as"), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 162dip, w, 26dip)
	Dim modes As List
	modes.Initialize
	modes.Add(Array As String("files", Lang.T("Separate files"), "-1"))
	If OutputFormat = "pdf" Then modes.Add(Array As String("single", Lang.T("A single PDF"), "-1"))
	modes.Add(Array As String("zip", "ZIP", "-1"))
	kit.AddSegments(c, Me, "Set_Mode", modes, OutputMode, 18dip, 192dip, (w - 8dip) / modes.Size, 44dip)
	Dim total As Int = 252dip
	lblExample = kit.CreateLabel("", 12, Theme.TextMuted, False, "TOP", "LEFT")
	If OutputMode <> "single" Then
		c.AddView(kit.CreatePanel(Theme.Line), 18dip, 252dip, w, 1dip)
		c.AddView(kit.CreateLabel(Lang.T("File names"), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 262dip, w, 26dip)
		c.AddView(kit.CreateField(Me, "Pattern_Changed", "", mBatch.NamePattern, False), 18dip, 292dip, w, 44dip)
		c.AddView(kit.CreateDropDown(Me, "Name_Menu", "", Lang.T("Insert a field"), -1, 160dip, 40dip), 18dip, 344dip, 160dip, 40dip)
		c.AddView(lblExample, 18dip, 392dip, w, 36dip)
		total = 436dip
	End If
	Dim card As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Dim shown As Int = Min(total, Height)
	Host.AddView(card, Left, Top, Width, shown)
	card.AddView(kit.CreateScroll(c, Width - 2dip, total - 4dip), 1dip, 2dip, Width - 2dip, shown - 4dip)
	UpdateExample
End Sub

Private Sub DrawTitle (Card As B4XView, Index As Int, Width As Int, Title As String)
	If Index > 0 Then Card.AddView(kit.CreatePanel(Theme.Line), 18dip, Index * 70dip, Width - 36dip, 1dip)
	Card.AddView(kit.CreateLabel(Title, 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, Index * 70dip, 126dip, 70dip)
End Sub

'files, single or zip. A single file is only possible in PDF.
Private Sub OutputMode As String
	Dim mode As String = Database.GetSetting("output_mode", "files")
	If mode = "single" And OutputFormat <> "pdf" Then mode = "files"
	Return mode
End Sub

Private Sub Set_Format (Value As Object)
	Dim wanted As String = Value
	If wanted <> "original" And CanMakePdf = False Then
		page.AskEdge
		Return
	End If
	Database.SaveSetting("output_format", Value)
	page.Redraw
End Sub

Private Sub Set_Mode (Value As Object)
	Database.SaveSetting("output_mode", Value)
	page.Redraw
End Sub

'Fields of the Excel file and of the template, for the file names.
Private Sub Name_Menu (Value As Object)
	Dim menu As List
	menu.Initialize
	For i = 0 To mBatch.Headings.Size - 1
		menu.Add(kit.MenuItem("Insert_Name", mBatch.Headings.Get(i), mBatch.TitleOf(mBatch.Headings.Get(i)), Theme.IC_PLUS))
	Next
	For i = 0 To mBatch.Placeholders.Size - 1
		Dim name As String = mBatch.Placeholders.Get(i)
		If mBatch.Headings.IndexOf(name) = -1 Then menu.Add(kit.MenuItem("Insert_Name", name, TemplateLibrary.PlaceholderLabel(name), Theme.IC_PLUS))
	Next
	kit.ShowMenu(Me, menu)
End Sub

Private Sub Pattern_Changed (Value As Object, Text As String)
	If Text = mBatch.NamePattern Then Return
	Database.SaveSetting("name_pattern", Text)
	UpdateExample
	UpdateAction
End Sub

Private Sub UpdateExample
	Dim extension As String = ".pdf"
	If OutputFormat = "png" Then extension = ".png"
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
	If Phase = "pdf" And OutputFormat = "png" Then
		text = Lang.F2("Creating picture {1} of {2}", Position, total)
	Else If Phase = "pdf" Then
		text = Lang.F2("Creating PDF {1} of {2}", Position, total)
	End If
	c.AddView(kit.CreateLabel(text, 18, Theme.TextMain, True, "CENTER", "CENTER"), 20dip, y, Width - 40dip, 34dip)
	Dim w As Int = Min(460dip, Width - 60dip)
	c.AddView(kit.CreateCard(Theme.SurfaceHover, Theme.SurfaceHover, 5dip), (Width - w) / 2, y + 48dip, w, 10dip)
	If Position > 0 Then c.AddView(kit.CreateCard(Theme.PRIMARY, Theme.PRIMARY, 5dip), (Width - w) / 2, y + 48dip, Max(10dip, w * Min(1, Position / total)), 10dip)
End Sub

Private Sub Generate_All (Value As Object)
	If Generating Then Return
	Dim problem As String = ObstacleOf(CurrentStep)
	If problem <> "" Then
		If CurrentStep = 3 Then
			page.AskEdge
			Return
		End If
		page.ShowToast(problem)
		Return
	End If
	Dim drawn As Boolean = pdf.IsOwn(mBatch.TemplateFormat)
	If OutputFormat = "png" Then drawn = (mBatch.TemplateFormat <> "HTML")
	If OutputFormat <> "original" And drawn And "sure" <> Value Then
		Dim pages As OfficePages
		pages.Initialize
		If pages.IsIncomplete(mBatch.TemplatePath) Then
			Dim advice As String = Lang.T("The template has a chart, a diagram or a picture that LoteDoc cannot draw. To have it complete, install LibreOffice or Office and choose Automatic in Settings.")
			If OutputFormat = "png" Then advice = Lang.T("The template has a chart, a diagram or a picture that LoteDoc cannot draw. To have it complete, choose PDF or the format of the template.")
			page.AskConfirm(Lang.T("Something will be missing"), advice, Lang.T("Generate anyway"), Me, "Generate_All", "sure")
			Return
		End If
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
	Phase = "pdf"
	Position = 0
	ShowProgress
	If OutputFormat = "png" Then
		pdf.Pictures(mBatch.WorkFiles, mBatch.TemplateFormat, TemplateLibrary.CacheFolder)
	Else
		pdf.Convert(mBatch.WorkFiles, mBatch.TemplateFormat, TemplateLibrary.CacheFolder)
	End If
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
	Else If OutputMode = "single" And Done > 0 Then
		pdf.Join(mBatch.WorkPdfs, mBatch.SinglePdf)
	Else If OutputMode = "single" Then
		StopNow(Lang.T("The PDF could not be created. Choose the other format or try again."))
	Else
		FinishNow
	End If
End Sub

Private Sub Pdf_Joined (Path As String)
	If Generating = False Then Return
	If Path = "" Then
		StopNow(Lang.T("The PDF could not be created. Choose the other format or try again."))
	Else
		FinishNow
	End If
End Sub

Private Sub Pdf_Thumbnail (Id As Int)
End Sub

Private Sub FinishNow
	Dim failed As Int = -1
	Try
		failed = mBatch.FinishGeneration(OutputMode)
	Catch
		Log(LastException)
	End Try
	If failed < 0 Then
		StopNow(Lang.T("The documents could not be saved. Check the folder or choose another one."))
		Return
	End If
	Generating = False
	page.Redraw
	If failed > 0 Then page.ShowToast(Lang.F("Not converted: {1}. They stay in the format of the template.", Lang.Documents(failed)))
End Sub

Private Sub StopNow (Message As String)
	Generating = False
	CurrentStep = 3
	page.Redraw
	page.ShowToast(Message)
End Sub

Private Sub Stop_Generating (Value As Object)
	Stopping = True
	If Phase = "pdf" Then pdf.Cancel
End Sub
#End Region
