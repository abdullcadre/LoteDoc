B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'History section: the batches already generated.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private table As DataList
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	table.Initialize(kit, page, Me)
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	table.SetEmpty(Theme.IC_HISTORY, Lang.T("No batches yet"), Lang.T("Each batch you generate stays here, to open or print."))
	table.SetEmptyButton(page, "New_Batch", "", Lang.T("New batch"), Theme.IC_PLUS)
	table.AddFilterEmpty("hidden", Theme.IC_HIDE, Lang.T("No hidden batches"), Lang.T("To hide a batch, open its menu and choose Hide."))
	table.AddFilterEmpty("", Theme.IC_HIDE, Lang.T("All batches are hidden"), Lang.T("They were not deleted. Show them to open or print them."))
	table.Columns.Clear
	table.Columns.Add(Array As String(Lang.T("Batch"), 62))
	table.Columns.Add(Array As String(Lang.T("Documents"), 16, "wide"))
	table.Columns.Add(Array As String(Lang.T("Date"), 22, "wide"))
	table.Buttons.Clear
	table.Buttons.Add(Array As String("print", Theme.IC_PRINT, Lang.T("Print all")))
	table.Buttons.Add(Array As String("menu", Theme.IC_MORE, Lang.T("Options")))
	table.Actions.Clear
	table.Actions.Add(Array As String("print", Lang.T("Print"), Theme.IC_PRINT))
	table.Actions.Add(Array As String("hide", Lang.T("Hide"), Theme.IC_HIDE))
	table.Actions.Add(Array As String("delete", Lang.T("Delete"), Theme.IC_TRASH))
	table.Filters.Clear
	table.Filters.Add(Array As String("", Lang.T("All")))
	table.Filters.Add(Array As String("PPTX", "PowerPoint"))
	table.Filters.Add(Array As String("DOCX", "Word"))
	table.Filters.Add(Array As String("HTML", "HTML"))
	table.Filters.Add(Array As String("hidden", Lang.T("Hidden")))

	Dim items As List
	items.Initialize
	Dim batches As List = Database.ListBatches
	For i = 0 To batches.Size - 1
		Dim b As Map = batches.Get(i)
		Dim savedAt As String = b.Get("folder")
		Dim created As Long = b.Get("created_at")
		Dim hidden As Int = b.Get("hidden")
		Dim tags As String = "|" & TemplateLibrary.FormatOf(b.Get("file_name")) & "|"
		If hidden = 1 Then tags = "|hidden|"
		Dim folderText As String = Lang.T("Files not found")
		If DocumentStore.Exists(savedAt) Then folderText = TemplateLibrary.NameOf(savedAt)
		Dim when As String = DateTime.Date(created) & " " & DateTime.Time(created)
		If page.IsCompact Then folderText = Lang.Documents(b.Get("total")) & ", " & when
		Dim m As Map = table.CreateItem(b.Get("id"), Array As String(b.Get("name"), b.Get("total"), when), tags, DocumentStore.KindOf(savedAt, b.Get("file_name")))
		m.Put("sub", folderText)
		m.Put("sub_tip", Lang.F("Open folder: {1}", TemplateLibrary.FullPath(DocumentStore.FolderOf(savedAt))))
		items.Add(m)
	Next
	table.SetItems(items)
	table.Draw(Host, margin, 0, Width - 2 * margin, Height - 12dip, 0, 0, True)
End Sub

Private Sub SavedAtOf (Id As Int) As String
	Return Database.GetBatch(Id).Get("folder")
End Sub

Private Sub List_Open (Key As Object)
	page.OpenDocuments(Key)
End Sub

Private Sub List_Link (Key As Object)
	If page.IsCompact Then
		List_Open(Key)
	Else
		Open_Folder(Key)
	End If
End Sub

Private Sub List_Changed (Value As Object)
End Sub

Private Sub List_Button (Value As Object)
	Dim v() As String = Value
	If v(0) = "print" Then
		Print_Batch(v(1))
		Return
	End If
	Dim id As Int = v(1)
	Dim hidden As Int = Database.GetBatch(id).Get("hidden")
	Dim menu As List
	menu.Initialize
	menu.Add(kit.MenuItem("List_Open", id, Lang.T("See the documents"), Theme.IC_VIEW))
	#If B4J
	menu.Add(kit.MenuItem("Open_Folder", id, Lang.T("Open folder"), Theme.IC_FOLDER))
	menu.Add(kit.MenuItem("Copy_Path", id, Lang.T("Copy the folder path"), Theme.IC_COPY))
	#Else
	menu.Add(kit.MenuItem("Share_Batch", id, Lang.T("Share"), Theme.IC_SHARE))
	menu.Add(kit.MenuItem("Download_Batch", id, Lang.T("Save in Downloads"), Theme.IC_FOLDER))
	#End If
	menu.Add(kit.MenuItem("Print_Batch", id, Lang.T("Print all"), Theme.IC_PRINT))
	menu.Add(kit.MenuItem("Delivery_List", id, Lang.T("Delivery list"), Theme.IC_CHECKLIST))
	menu.Add(kit.MenuItem("Same_Template", id, Lang.T("New batch with this template"), Theme.IC_PLUS))
	If hidden = 1 Then
		menu.Add(kit.MenuItem("Toggle_Hidden", id, Lang.T("Show again"), Theme.IC_VIEW))
	Else
		menu.Add(kit.MenuItem("Toggle_Hidden", id, Lang.T("Hide"), Theme.IC_HIDE))
	End If
	menu.Add(kit.DangerItem("Ask_Delete", id, Lang.T("Delete")))
	kit.ShowMenu(Me, menu)
End Sub

Private Sub Open_Folder (Id As Object)
	Dim savedAt As String = SavedAtOf(Id)
	If DocumentStore.Exists(savedAt) Then
		kit.OpenExternal(DocumentStore.FolderOf(savedAt), "")
	Else
		page.ShowToast(Lang.T("The files are no longer in the folder."))
	End If
End Sub

Private Sub Copy_Path (Id As Object)
	kit.CopyText(TemplateLibrary.FullPath(DocumentStore.FolderOf(SavedAtOf(Id))))
	page.ShowToast(Lang.T("Path copied."))
End Sub

#If B4A
Private Sub Share_Batch (Id As Object)
	page.SharePaths(DocumentStore.PathsOf(Id, SavedAtOf(Id)))
End Sub

Private Sub Download_Batch (Id As Object)
	page.DownloadPaths(DocumentStore.PathsOf(Id, SavedAtOf(Id)))
End Sub
#End If

Private Sub Print_Batch (Id As Object)
	page.PrintPaths(DocumentStore.PathsOf(Id, SavedAtOf(Id)))
End Sub

Private Sub Delivery_List (Id As Object)
	Dim savedAt As String = SavedAtOf(Id)
	If DocumentStore.Exists(savedAt) Then
		page.MakeDeliveryList(Id, savedAt)
	Else
		page.ShowToast(Lang.T("The files are no longer in the folder."))
	End If
End Sub

Private Sub Same_Template (Id As Object)
	Dim templateId As Int = Database.GetBatch(Id).Get("template_id")
	If Database.GetTemplate(templateId).IsInitialized Then
		page.UseTemplate(templateId)
	Else
		page.ShowToast(Lang.T("That template was deleted. Look in the recycle bin."))
	End If
End Sub

Private Sub Toggle_Hidden (Id As Object)
	Dim hidden As Int = Database.GetBatch(Id).Get("hidden")
	Database.SetHidden(Id, hidden = 0)
	page.Redraw
	If hidden = 0 Then page.ShowToast(Lang.T("Batch hidden. Use the Hidden filter to see it."))
End Sub

Private Sub Ask_Delete (Id As Object)
	Dim keys As List
	keys.Initialize
	keys.Add(Id)
	AskDelete(keys)
End Sub

Private Sub AskDelete (Keys As List)
	page.AskConfirm(Lang.F("Delete {1}?", Lang.Batches(Keys.Size)), Lang.T("Moved to the recycle bin. The documents stay in the folder."), Lang.T("Delete"), Me, "Delete_Batches", Keys)
End Sub

Private Sub Delete_Batches (Keys As Object)
	Dim ids As List = Keys
	For i = 0 To ids.Size - 1
		Database.DeleteBatch(ids.Get(i))
	Next
	table.ClearPicked
	page.Redraw
End Sub

Private Sub List_Action (Action As Object)
	Dim keys As List = table.PickedKeys
	Select Action
		Case "delete"
			AskDelete(keys)
		Case "hide"
			For i = 0 To keys.Size - 1
				Database.SetHidden(keys.Get(i), True)
			Next
			table.ClearPicked
			page.Redraw
		Case "print"
			Dim paths As List
			paths.Initialize
			For i = 0 To keys.Size - 1
				paths.AddAll(DocumentStore.PathsOf(keys.Get(i), SavedAtOf(keys.Get(i))))
			Next
			page.PrintPaths(paths)
	End Select
End Sub
