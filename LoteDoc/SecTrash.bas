B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Recycle bin: deleted templates and batches, to restore or delete for good.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private table As DataList
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	table.Initialize(kit, page, Me)
	table.ClickPicks = True
End Sub

'Keys: t12 is template 12, b5 is batch 5 and d7 is draft 7.
Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	table.SetEmpty(Theme.IC_TRASH, Lang.T("The recycle bin is empty"), Lang.T("Deleted templates, batches and drafts come here, and you can restore them."))
	table.AddFilterEmpty("template", Theme.IC_TEMPLATES, Lang.T("No deleted templates"), Lang.T("The templates you delete come here."))
	table.AddFilterEmpty("batch", Theme.IC_BATCH, Lang.T("No deleted batches"), Lang.T("The batches you delete come here."))
	table.AddFilterEmpty("draft", Theme.IC_DRAFTS, Lang.T("No deleted drafts"), Lang.T("The drafts you delete come here."))
	table.Columns.Clear
	table.Columns.Add(Array As String(Lang.T("Name"), 50))
	table.Columns.Add(Array As String(Lang.T("Type"), 24, "wide"))
	table.Columns.Add(Array As String(Lang.T("Deleted on"), 26, "wide"))
	table.Buttons.Clear
	table.Buttons.Add(Array As String("restore", Theme.IC_RESTORE, Lang.T("Restore")))
	table.Buttons.Add(Array As String("purge", Theme.IC_TRASH, Lang.T("Delete for good")))
	table.Actions.Clear
	table.Actions.Add(Array As String("restore", Lang.T("Restore"), Theme.IC_RESTORE))
	table.Actions.Add(Array As String("purge", Lang.T("Delete for good"), Theme.IC_TRASH))
	table.Filters.Clear
	table.Filters.Add(Array As String("", Lang.T("All")))
	table.Filters.Add(Array As String("template", Lang.T("Templates")))
	table.Filters.Add(Array As String("batch", Lang.T("Batches")))
	table.Filters.Add(Array As String("draft", Lang.T("Drafts")))

	Dim items As List
	items.Initialize
	Dim templates As List = Database.ListDeletedTemplates
	For i = 0 To templates.Size - 1
		Dim t As Map = templates.Get(i)
		items.Add(table.CreateItem("t" & t.Get("id"), Array As String(TemplateLibrary.DisplayName(t), Lang.T("Template"), WhenText(t.Get("deleted_at"))), "|template|", t.Get("format")))
	Next
	Dim batches As List = Database.ListDeletedBatches
	For i = 0 To batches.Size - 1
		Dim b As Map = batches.Get(i)
		If "draft" = b.Get("status") Then
			items.Add(table.CreateItem("d" & b.Get("id"), Array As String(b.Get("name"), Lang.F("Draft, people: {1}", b.Get("total")), WhenText(b.Get("deleted_at"))), "|draft|", TemplateLibrary.FormatOf(b.Get("file_name"))))
		Else
			items.Add(table.CreateItem("b" & b.Get("id"), Array As String(b.Get("name"), Lang.F("Batch: {1}", Lang.Documents(b.Get("total"))), WhenText(b.Get("deleted_at"))), "|batch|", DocumentStore.KindOf(b.Get("folder"), b.Get("file_name"))))
		End If
	Next
	table.SetItems(items)
	Dim used As Int = 0
	If items.Size > 0 Then
		used = 148dip
		Host.AddView(kit.CreateButton(Me, "Ask_Empty", "", Lang.T("Empty"), Theme.IC_TRASH, "outline", 136dip, 38dip), margin + usable - 136dip, 0, 136dip, 38dip)
	End If
	table.Draw(Host, margin, 0, usable, Height - 12dip, 0, used, True)
End Sub

Private Sub WhenText (Moment As Long) As String
	Return DateTime.Date(Moment) & " " & DateTime.Time(Moment)
End Sub

Private Sub List_Open (Key As Object)
End Sub

Private Sub List_Changed (Value As Object)
End Sub

Private Sub List_Button (Value As Object)
	Dim v() As String = Value
	Dim keys As List
	keys.Initialize
	keys.Add(v(1))
	If v(0) = "restore" Then
		Restore(keys)
	Else
		AskPurge(keys)
	End If
End Sub

Private Sub List_Action (Action As Object)
	If "restore" = Action Then
		Restore(table.PickedKeys)
	Else
		AskPurge(table.PickedKeys)
	End If
End Sub

Private Sub Restore (Keys As List)
	For i = 0 To Keys.Size - 1
		Dim key As String = Keys.Get(i)
		If key.StartsWith("t") Then
			Database.RestoreTemplate(key.SubString(1))
		Else
			Database.RestoreBatch(key.SubString(1))
		End If
	Next
	table.ClearPicked
	page.Redraw
	page.ShowToast(Lang.F("Restored: {1}", Keys.Size))
End Sub

Private Sub Ask_Empty (Value As Object)
	Dim keys As List
	keys.Initialize
	Dim templates As List = Database.ListDeletedTemplates
	For i = 0 To templates.Size - 1
		Dim t As Map = templates.Get(i)
		keys.Add("t" & t.Get("id"))
	Next
	Dim batches As List = Database.ListDeletedBatches
	For i = 0 To batches.Size - 1
		Dim b As Map = batches.Get(i)
		Dim letter As String = "b"
		If "draft" = b.Get("status") Then letter = "d"
		keys.Add(letter & b.Get("id"))
	Next
	AskPurge(keys)
End Sub

Private Sub AskPurge (Keys As List)
	Dim choice As String = ""
	For i = 0 To Keys.Size - 1
		Dim key As String = Keys.Get(i)
		If key.StartsWith("b") Then choice = Lang.T("Also delete the documents from the folder")
	Next
	'Without batches there is no tick box, so the answer brings only the keys
	Dim action As String = "Purge_Templates"
	If choice <> "" Then action = "Purge_Items"
	page.AskConfirmOption(Lang.T("Delete for good?"), Lang.F("Items: {1}. This cannot be undone.", Keys.Size), Lang.T("Delete for good"), choice, False, Me, action, Keys)
End Sub

Private Sub Purge_Templates (Keys As Object)
	Purge_Items(Keys, False)
End Sub

Private Sub Purge_Items (Keys As Object, WithDocuments As Boolean)
	Dim ids As List = Keys
	Dim failed As Int = 0
	Dim templates As List = Database.ListDeletedTemplates
	For i = 0 To ids.Size - 1
		Dim key As String = ids.Get(i)
		Dim id As Int = key.SubString(1)
		Try
			If key.StartsWith("t") Then
				For j = 0 To templates.Size - 1
					Dim t As Map = templates.Get(j)
					Dim templateId As Int = t.Get("id")
					If templateId = id Then TemplateLibrary.DeleteFile(t)
				Next
				Database.PurgeTemplate(id)
			Else
				If WithDocuments And key.StartsWith("b") Then DocumentStore.DeleteDocuments(id, Database.GetBatch(id).Get("folder"))
				Database.PurgeBatch(id)
			End If
		Catch
			Log(LastException)
			failed = failed + 1
		End Try
	Next
	table.ClearPicked
	page.Redraw
	If failed > 0 Then page.ShowToast(Lang.F("Not deleted, because the files are in use: {1}", failed))
End Sub
