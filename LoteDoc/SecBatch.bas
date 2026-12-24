B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Current batch section: files, template data, participants and the generate button.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private mBatch As Batch
	Private pnlAction As B4XView
	Private lblPeople As B4XView
	Private Rows As List
	Private Generating As Boolean
	Private Position As Int
	Private LastFolder As String
	Private LastTotal As Int
	Private Const MAX_ROWS As Int = 300
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, CurrentBatch As Batch)
	kit = mKit
	page = mPage
	mBatch = CurrentBatch
End Sub

'Forgets the previous result when the template or the Excel file changes.
Public Sub ClearResult
	LastFolder = ""
End Sub

Public Sub IsGenerating As Boolean
	Return Generating
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim top As Int = 4dip
	If usable >= 700dip Then
		Dim half As Int = (usable - 16dip) / 2
		DrawFile(content, "template", margin, top, half)
		DrawFile(content, "excel", margin + half + 16dip, top, half)
		top = top + 98dip
	Else
		DrawFile(content, "template", margin, top, usable)
		DrawFile(content, "excel", margin, top + 94dip, usable)
		top = top + 192dip
	End If
	If mBatch.Placeholders.Size > 0 And mBatch.People.Size > 0 Then top = DrawData(content, margin, top, usable)
	If mBatch.People.Size > 0 Then top = DrawPeople(content, margin, top, usable)
	Host.AddView(kit.CreateScroll(content, Width, top + 8dip), 0, 0, Width, Height - 84dip)

	pnlAction = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(pnlAction, margin, Height - 80dip, usable, 66dip)
	UpdateAction
End Sub

Private Sub DrawFile (Content As B4XView, Kind As String, Left As Int, Top As Int, Width As Int)
	Dim title As String = Lang.T("Template")
	Dim name As String = ""
	Dim format As String = ""
	If mBatch.HasTemplate Then
		name = TemplateLibrary.DisplayName(mBatch.Template)
		format = mBatch.Template.Get("format")
	End If
	If Kind = "excel" Then
		title = Lang.T("Participants")
		name = mBatch.ExcelFile
		format = "XLSX"
	End If
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, 82dip)
	Dim right As Int = Width - 114dip
	Dim action As String = Lang.T("Change")
	Dim back As Int = Theme.SurfaceSoft
	If name <> "" Then back = Theme.FormatTile(format)
	Dim tile As B4XView = kit.CreateCard(back, back, 10dip)
	c.AddView(tile, 12dip, 12dip, 58dip, 58dip)
	If name = "" Then
		name = Lang.T("No file chosen")
		action = Lang.T("Choose")
		tile.AddView(kit.CreateIcon(Theme.IC_UPLOAD, Theme.RowAccent, 26dip), 16dip, 16dip, 26dip, 26dip)
	Else
		tile.AddView(kit.CreateFormatIcon(format, 38dip), 10dip, 10dip, 38dip, 38dip)
		If Kind = "template" Then
			right = right - 48dip
			c.AddView(kit.CreateIconButton(Me, "Edit_Template", mBatch.Template.Get("id"), Theme.IC_EDIT, Theme.RowText, Theme.SurfaceHover, 40dip, 40dip), Width - 156dip, 21dip, 40dip, 40dip)
		End If
	End If
	c.AddView(kit.CreateLabel(title, 12, Theme.TextMuted, False, "BOTTOM", "LEFT"), 84dip, 11dip, right - 90dip, 22dip)
	c.AddView(kit.CreateLabel(name, 15, Theme.TextMain, True, "TOP", "LEFT"), 84dip, 35dip, right - 90dip, 42dip)
	If Kind = "excel" Then
		c.AddView(kit.CreateButton(page, "Choose_File", "excel", action, -1, "soft", 98dip, 40dip), Width - 112dip, 21dip, 98dip, 40dip)
	Else
		c.AddView(kit.CreateButton(page, "Go_Section", "templates", action, -1, "soft", 98dip, 40dip), Width - 112dip, 21dip, 98dip, 40dip)
	End If
End Sub

'What the template asks for: columns found in Excel, and fields for what is missing there.
Private Sub DrawData (Content As B4XView, Left As Int, Top As Int, Width As Int) As Int
	Dim found As List
	found.Initialize
	Dim missing As List
	missing.Initialize
	For i = 0 To mBatch.Placeholders.Size - 1
		Dim name As String = mBatch.Placeholders.Get(i)
		If mBatch.SourceOf(name) = "common" Then
			missing.Add(name)
		Else
			found.Add(name)
		End If
	Next
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Dim y As Int = 14dip
	If found.Size > 0 Then
		c.AddView(kit.CreateLabel(Lang.T("Data found"), 16, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, y, Width - 36dip, 28dip)
		y = y + 38dip
		Dim columns As Int = Max(1, Floor((Width - 28dip) / 166dip))
		Dim w As Int = (Width - 36dip - (columns - 1) * 8dip) / columns
		For i = 0 To found.Size - 1
			Dim chip As B4XView = kit.CreateCard(Theme.SurfaceSoft, Theme.SurfaceSoft, 8dip)
			c.AddView(chip, 18dip + (i Mod columns) * (w + 8dip), y + Floor(i / columns) * 42dip, w, 34dip)
			chip.AddView(kit.CreateIcon(Theme.IC_OK, Theme.RowAccent, 16dip), 10dip, 9dip, 16dip, 16dip)
			chip.AddView(kit.CreateLabel(TemplateLibrary.PlaceholderLabel(found.Get(i)), 13, Theme.TextMain, False, "CENTER", "LEFT"), 34dip, 0, w - 38dip, 34dip)
		Next
		y = y + Ceil(found.Size / columns) * 42dip + 6dip
	End If
	If missing.Size > 0 Then
		c.AddView(kit.CreateLabel(Lang.T("The same for everyone"), 16, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, y, Width - 36dip, 28dip)
		c.AddView(kit.CreateLabel(Lang.T("These are not in the Excel file. Type them once and they stay for the next batch."), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 18dip, y + 28dip, Width - 36dip, 24dip)
		y = y + 62dip
		Dim fieldColumns As Int = Max(1, Min(3, Floor((Width - 20dip) / 280dip)))
		Dim fw As Int = (Width - 36dip - (fieldColumns - 1) * 16dip) / fieldColumns
		For i = 0 To missing.Size - 1
			Dim x As Int = 18dip + (i Mod fieldColumns) * (fw + 16dip)
			Dim fy As Int = y + Floor(i / fieldColumns) * 72dip
			Dim missingName As String = missing.Get(i)
			c.AddView(kit.CreateLabel(TemplateLibrary.PlaceholderLabel(missingName), 13, Theme.TextMain, True, "CENTER", "LEFT"), x, fy, fw, 22dip)
			c.AddView(kit.CreateField(Me, "Common_Changed", missingName, mBatch.CommonValue(missingName), False), x, fy + 24dip, fw, 38dip)
		Next
		y = y + Ceil(missing.Size / fieldColumns) * 72dip
	End If
	Content.AddView(c, Left, Top, Width, y + 6dip)
	Return Top + y + 22dip
End Sub

Private Sub DrawPeople (Content As B4XView, Left As Int, Top As Int, Width As Int) As Int
	Dim total As Int = mBatch.People.Size
	Dim visible As Int = Min(MAX_ROWS, total)
	Dim height As Int = 72dip + visible * 44dip
	If total > visible Then height = height + 36dip
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, height)
	lblPeople = kit.CreateLabel("", 16, Theme.TextMain, True, "CENTER", "LEFT")
	c.AddView(lblPeople, 18dip, 14dip, Width - 240dip, 36dip)
	c.AddView(kit.CreateButton(Me, "Tick_All", True, Lang.T("All"), -1, "outline", 88dip, 36dip), Width - 208dip, 14dip, 88dip, 36dip)
	c.AddView(kit.CreateButton(Me, "Tick_All", False, Lang.T("None"), -1, "outline", 96dip, 36dip), Width - 112dip, 14dip, 96dip, 36dip)

	'Shows the name and one more column: the course if there is one, or the second in Excel
	Dim first As String = mBatch.Headings.Get(0)
	If mBatch.Headings.IndexOf("nome") >= 0 Then first = "nome"
	Dim second As String = ""
	If mBatch.Headings.IndexOf("curso") >= 0 Then
		second = "curso"
	Else If mBatch.Headings.Size > 1 Then
		second = mBatch.Headings.Get(1)
	End If

	Rows.Initialize
	For i = 0 To visible - 1
		Dim p As Map = mBatch.People.Get(i)
		Dim data As Map = p.Get("data")
		Dim row As B4XView = kit.CreateClickable(Me, "Toggle_Person", i, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, 8dip)
		c.AddView(row, 8dip, 60dip + i * 44dip, Width - 16dip, 42dip)
		Dim ticked As B4XView = kit.CreateIcon(Theme.IC_CHECKED, Theme.RowAccent, 20dip)
		Dim empty As B4XView = kit.CreateIcon(Theme.IC_SQUARE, Theme.ROW_GREY, 20dip)
		row.AddView(ticked, 12dip, 11dip, 20dip, 20dip)
		row.AddView(empty, 12dip, 11dip, 20dip, 20dip)
		Dim middle As Int = (Width - 220dip) * 0.55
		Dim rest As Int = Width - 220dip - middle
		row.AddView(kit.CreateLabel(data.GetDefault(first, ""), 14, Theme.TextMain, False, "CENTER", "LEFT"), 46dip, 0, middle - 8dip, 42dip)
		If second <> "" Then row.AddView(kit.CreateLabel(data.GetDefault(second, ""), 14, Theme.TextMuted, False, "CENTER", "LEFT"), 46dip + middle, 0, rest - 8dip, 42dip)
		Dim problem As String = mBatch.ProblemOf(i)
		If problem = "" Then
			row.AddView(kit.CreateLabel(Lang.T("Ready"), 13, Theme.Success, True, "CENTER", "LEFT"), Width - 170dip, 0, 146dip, 42dip)
		Else
			row.AddView(kit.CreateLabel(problem, 13, Theme.Warning, True, "CENTER", "LEFT"), Width - 170dip, 0, 146dip, 42dip)
		End If
		Dim m As Map
		m.Initialize
		m.Put("ticked", ticked)
		m.Put("empty", empty)
		Rows.Add(m)
	Next
	If total > visible Then
		c.AddView(kit.CreateLabel(Lang.F("and {1} more participants, who are also generated if ticked.", total - visible), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 24dip, height - 42dip, Width - 48dip, 28dip)
	End If
	UpdateTicks
	Return Top + height + 16dip
End Sub

Private Sub UpdateTicks
	For i = 0 To Rows.Size - 1
		Dim m As Map = Rows.Get(i)
		Dim ticked As B4XView = m.Get("ticked")
		Dim empty As B4XView = m.Get("empty")
		ticked.Visible = mBatch.IsSelected(i)
		empty.Visible = Not(mBatch.IsSelected(i))
	Next
	lblPeople.Text = Lang.F2("Participants: {1} of {2}", mBatch.CountSelected, mBatch.People.Size)
End Sub

'The bottom bar: what is missing, the progress, or the result.
Private Sub UpdateAction
	pnlAction.RemoveAllViews
	Dim width As Int = pnlAction.Width
	If Generating Then
		Dim total As Int = mBatch.TotalToGenerate
		pnlAction.AddView(kit.CreateLabel(Lang.F2("Generating {1} of {2}", Position, total), 14, Theme.TextMain, True, "CENTER", "LEFT"), 18dip, 8dip, width - 36dip, 28dip)
		pnlAction.AddView(kit.CreateCard(Theme.SurfaceHover, Theme.SurfaceHover, 4dip), 18dip, 42dip, width - 36dip, 8dip)
		If Position > 0 Then
			pnlAction.AddView(kit.CreateCard(Theme.PRIMARY, Theme.PRIMARY, 4dip), 18dip, 42dip, Max(8dip, (width - 36dip) * Position / total), 8dip)
		End If
		Return
	End If
	If LastFolder <> "" Then
		pnlAction.AddView(kit.CreateIcon(Theme.IC_OK, Theme.RowAccent, 24dip), 18dip, 21dip, 24dip, 24dip)
		pnlAction.AddView(kit.CreateLabel(Lang.F("Created: {1}", Lang.Documents(LastTotal)), 15, Theme.TextMain, True, "CENTER", "LEFT"), 54dip, 0, width - 400dip, 66dip)
		pnlAction.AddView(kit.CreateButton(Me, "Generate_Again", "", Lang.T("Generate again"), -1, "outline", 146dip, 42dip), width - 318dip, 12dip, 146dip, 42dip)
		pnlAction.AddView(kit.CreateButton(Me, "Open_Folder", LastFolder, Lang.T("Open folder"), Theme.IC_FOLDER, "primary", 148dip, 42dip), width - 160dip, 12dip, 148dip, 42dip)
		Return
	End If
	Dim problem As String = mBatch.Obstacle
	If problem <> "" Then
		pnlAction.AddView(kit.CreateIcon(Theme.IC_WARNING, Theme.RowText, 22dip), 18dip, 22dip, 22dip, 22dip)
		pnlAction.AddView(kit.CreateLabel(problem, 14, Theme.TextMain, False, "CENTER", "LEFT"), 52dip, 0, width - 70dip, 66dip)
		Return
	End If
	pnlAction.AddView(kit.CreateLabel(Lang.F("They go to {1}", TemplateLibrary.DocumentsFolder), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 18dip, 0, width - 260dip, 66dip)
	pnlAction.AddView(kit.CreateButton(Me, "Generate_All", "", Lang.F("Generate {1}", Lang.Documents(mBatch.CountSelected)), Theme.IC_GENERATE, "primary", 214dip, 42dip), width - 226dip, 12dip, 214dip, 42dip)
End Sub

#Region Clicks
Private Sub Edit_Template (Id As Object)
	If Generating = False Then page.EditTemplate(Id)
End Sub

Private Sub Common_Changed (Name As Object, Text As String)
	If Generating Then Return
	'Creating the field also raises this event, with the value already saved
	If mBatch.CommonValue(Name) = Text.Trim Then Return
	mBatch.SaveCommonValue(Name, Text)
	LastFolder = ""
	UpdateAction
End Sub

Private Sub Toggle_Person (Index As Object)
	If Generating Then Return
	Dim i As Int = Index
	mBatch.SelectPerson(i, Not(mBatch.IsSelected(i)))
	AfterTicking
End Sub

Private Sub Tick_All (Yes As Object)
	If Generating Then Return
	Dim wanted As Boolean = Yes
	For i = 0 To mBatch.People.Size - 1
		mBatch.SelectPerson(i, wanted And mBatch.ProblemOf(i) = "")
	Next
	AfterTicking
End Sub

Private Sub AfterTicking
	LastFolder = ""
	UpdateTicks
	UpdateAction
End Sub

Private Sub Open_Folder (Folder As Object)
	kit.OpenExternal(Folder, "")
End Sub

Private Sub Generate_Again (Value As Object)
	LastFolder = ""
	UpdateAction
End Sub

Private Sub Generate_All (Value As Object)
	If Generating Then Return
	Try
		mBatch.StartGeneration
		Generating = True
		Position = 0
	Catch
		Log(LastException)
		page.ShowToast(Lang.T("The documents folder could not be created. Choose another one in Settings."))
	End Try
	UpdateAction
	If Generating Then CallSubDelayed(Me, "Generate_Next")
End Sub

'One document at a time, so the window never freezes.
Private Sub Generate_Next
	Dim failed As Boolean = False
	Try
		mBatch.GenerateOne(Position)
	Catch
		Log(LastException)
		failed = True
	End Try
	If failed Then
		Generating = False
		page.Redraw
		page.ShowToast(Lang.F("It stopped at document {1}. Check the space and permissions of the folder.", Position + 1))
		Return
	End If
	Position = Position + 1
	If Position < mBatch.TotalToGenerate Then
		UpdateAction
		CallSubDelayed(Me, "Generate_Next")
		Return
	End If
	Generating = False
	mBatch.FinishGeneration
	LastFolder = mBatch.OutputFolder
	LastTotal = Position
	page.Redraw
End Sub
#End Region
