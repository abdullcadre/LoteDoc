B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Drafts section: unfinished batches, to continue later.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private table As DataList
	Private NewName As String
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	table.Initialize(kit, page, Me)
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	table.SetEmpty(Theme.IC_DRAFTS, Lang.T("No drafts yet"), Lang.T("In a batch, choose Save draft to stop now and continue later."))
	table.SetEmptyButton(page, "New_Batch", "", Lang.T("New batch"), Theme.IC_PLUS)
	table.Columns.Clear
	table.Columns.Add(Array As String(Lang.T("Draft"), 36))
	table.Columns.Add(Array As String(Lang.T("Template"), 28, "wide"))
	table.Columns.Add(Array As String(Lang.T("People"), 14, "wide"))
	table.Columns.Add(Array As String(Lang.T("Saved on"), 22, "wide"))
	table.Buttons.Clear
	table.Buttons.Add(Array As String("open", Theme.IC_PLAY, Lang.T("Continue")))
	table.Buttons.Add(Array As String("menu", Theme.IC_MORE, Lang.T("Options")))
	table.Actions.Clear
	table.Actions.Add(Array As String("delete", Lang.T("Delete"), Theme.IC_TRASH))
	table.Filters.Clear
	table.Filters.Add(Array As String("", Lang.T("All")))
	table.Filters.Add(Array As String("PPTX", "PowerPoint"))
	table.Filters.Add(Array As String("DOCX", "Word"))
	table.Filters.Add(Array As String("HTML", "HTML"))

	Dim items As List
	items.Initialize
	Dim drafts As List = Database.ListDrafts
	For i = 0 To drafts.Size - 1
		Dim d As Map = drafts.Get(i)
		Dim template As Map = Database.GetTemplate(d.Get("template_id"))
		Dim fileName As String = d.Get("file_name")
		Dim templateName As String = Lang.T("Not chosen")
		If template.IsInitialized Then
			templateName = TemplateLibrary.DisplayName(template)
		Else If fileName <> "" Then
			templateName = Lang.T("Deleted")
		End If
		Dim format As String = TemplateLibrary.FormatOf(fileName)
		If format = "" Then format = "XLSX"
		Dim changed As Long = d.Get("updated_at")
		items.Add(table.CreateItem(d.Get("id"), Array As String(d.Get("name"), templateName, d.Get("total"), DateTime.Date(changed) & " " & DateTime.Time(changed)), "|" & format & "|", format))
	Next
	table.SetItems(items)
	table.Draw(Host, margin, 0, Width - 2 * margin, Height - 12dip, 0, 0, True)
End Sub

Private Sub List_Open (Key As Object)
	page.OpenDraft(Key)
End Sub

Private Sub List_Changed (Value As Object)
End Sub

Private Sub List_Button (Value As Object)
	Dim v() As String = Value
	If v(0) = "open" Then
		page.OpenDraft(v(1))
		Return
	End If
	Dim menu As List
	menu.Initialize
	menu.Add(kit.MenuItem("List_Open", v(1), Lang.T("Continue"), Theme.IC_PLAY))
	menu.Add(kit.MenuItem("Ask_Name", v(1), Lang.T("Rename"), Theme.IC_EDIT))
	menu.Add(kit.MenuItem("Duplicate_Draft", v(1), Lang.T("Duplicate"), Theme.IC_DUPLICATE))
	menu.Add(kit.DangerItem("Ask_Delete", v(1), Lang.T("Delete")))
	kit.ShowMenu(Me, menu)
End Sub

Private Sub List_Action (Action As Object)
	AskDelete(table.PickedKeys)
End Sub

Private Sub Ask_Delete (Id As Object)
	Dim keys As List
	keys.Initialize
	keys.Add(Id)
	AskDelete(keys)
End Sub

Private Sub AskDelete (Keys As List)
	Dim title As String = Lang.T("Delete this draft?")
	If Keys.Size > 1 Then title = Lang.F("Delete {1} drafts?", Keys.Size)
	page.AskConfirm(title, Lang.T("You can restore it from the recycle bin."), Lang.T("Delete"), Me, "Delete_Drafts", Keys)
End Sub

Private Sub Delete_Drafts (Keys As Object)
	If page.IsGenerating Then
		page.ShowToast(Lang.T("Wait until the documents are generated."))
		Return
	End If
	Dim ids As List = Keys
	For i = 0 To ids.Size - 1
		Database.DeleteBatch(ids.Get(i))
		page.DraftDeleted(ids.Get(i))
	Next
	table.ClearPicked
	page.Redraw
End Sub

Private Sub Duplicate_Draft (Id As Object)
	Dim d As Map = Database.GetBatch(Id)
	Database.SaveDraft(0, Lang.F("{1} (copy)", d.Get("name")), d.Get("template_id"), d.Get("file_name"), d.Get("options"), Database.ListDraftPeople(Id))
	page.Redraw
End Sub

Private Sub Ask_Name (Id As Object)
	NewName = Database.GetBatch(Id).Get("name")
	Dim width As Int = page.DialogWidth(440dip)
	Dim box As B4XView = page.OpenDialog(width, 184dip)
	box.AddView(kit.CreateLabel(Lang.T("Name of the draft"), 17, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, 16dip, width - 48dip, 32dip)
	box.AddView(kit.CreateField(Me, "Name_Changed", "", NewName, False), 24dip, 60dip, width - 48dip, 40dip)
	box.AddView(kit.CreateButton(page, "Close_Dialog", "", Lang.T("Cancel"), -1, "outline", 110dip, 42dip), width - 262dip, 120dip, 110dip, 42dip)
	box.AddView(kit.CreateButton(Me, "Save_Name", Id, Lang.T("Save"), Theme.IC_SAVE, "primary", 118dip, 42dip), width - 142dip, 120dip, 118dip, 42dip)
End Sub

Private Sub Name_Changed (Value As Object, Text As String)
	NewName = Text
End Sub

Private Sub Save_Name (Id As Object)
	If NewName.Trim = "" Then
		page.ShowToast(Lang.T("Write a name."))
		Return
	End If
	Database.RenameDraft(Id, NewName.Trim)
	page.DraftRenamed(Id, NewName.Trim)
	page.CloseDialog
	page.Redraw
End Sub
