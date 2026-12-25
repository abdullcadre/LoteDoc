B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'List of generated documents: open, print and find them.
'Used in the last step of a batch and from the history.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private table As DataList
	Private Location As String
	Private Paths As List
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	Paths.Initialize
	table.Initialize(kit, page, Me)
End Sub

'SavedAt: folder, ZIP file or single PDF. FullPaths: where each document can be opened.
Public Sub SetDocuments (SavedAt As String, FullPaths As List)
	If SavedAt <> Location Then table.ResetView
	Location = SavedAt
	Paths = FullPaths
End Sub

'Section opened from the history.
Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Host.AddView(kit.CreateButton(page, "Go_Section", "history", Lang.T("Back"), Theme.IC_BACK, "outline", 100dip, 38dip), margin, 0, 100dip, 38dip)
	Draw(Host, margin, 0, Width - 2 * margin, Height - 12dip, 110dip)
End Sub

Public Sub Draw (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, LeftUsed As Int)
	table.SetEmpty(Theme.IC_FILES, Lang.T("No documents"), Lang.T("The files are no longer in the folder."))
	table.Columns.Clear
	table.Columns.Add(Array As String(Lang.T("Document"), 78))
	table.Columns.Add(Array As String(Lang.T("Size"), 22, "wide"))
	table.Buttons.Clear
	table.Buttons.Add(Array As String("open", Theme.IC_VIEW, Lang.T("Open")))
	table.Buttons.Add(Array As String("menu", Theme.IC_MORE, Lang.T("Options")))
	table.Actions.Clear
	#If B4A
	table.Actions.Add(Array As String("share", Lang.T("Share"), Theme.IC_SHARE))
	#End If
	table.Actions.Add(Array As String("print", Lang.T("Print"), Theme.IC_PRINT))
	Dim items As List
	items.Initialize
	For i = 0 To Paths.Size - 1
		Dim path As String = Paths.Get(i)
		Dim name As String = TemplateLibrary.NameOf(path)
		items.Add(table.CreateItem(path, Array As String(name, SizeText(File.Size(path, ""))), "||", TemplateLibrary.FormatOf(name)))
	Next
	table.SetItems(items)
	If page.IsCompact Then
		DrawPhoneBar(Host, Left + LeftUsed, Top, Width - LeftUsed)
		table.Draw(Host, Left, Top + 46dip, Width, Height - 46dip, 0, 0, False)
		Return
	End If
	Dim used As Int = 0
	#If B4J
	used = 368dip
	Dim openText As String = Lang.T("Open folder")
	If Location.ToLowerCase.EndsWith(".zip") Then openText = Lang.T("Open ZIP")
	Host.AddView(kit.Tip(kit.CreateButton(Me, "Open_Location", "", openText, Theme.IC_FOLDER, "outline", 144dip, 38dip), Location), Left + Width - 306dip, Top, 144dip, 38dip)
	Host.AddView(kit.Tip(kit.CreateIconButton(Me, "Delivery_List", "", Theme.IC_CHECKLIST, Theme.RowText, Theme.SurfaceHover, 42dip, 38dip), Lang.T("Delivery list, to sign")), Left + Width - 354dip, Top, 42dip, 38dip)
	Host.AddView(kit.CreateButton(Me, "Print_All", "", Lang.T("Print all"), Theme.IC_PRINT, "primary", 154dip, 38dip), Left + Width - 154dip, Top, 154dip, 38dip)
	#End If
	table.Draw(Host, Left, Top, Width, Height, LeftUsed, used, False)
End Sub

Private Sub DrawPhoneBar (Host As B4XView, Left As Int, Top As Int, Width As Int)
	Host.AddView(kit.CreateButton(Me, "Share_All", "", Lang.T("Share"), Theme.IC_SHARE, "primary", Width - 144dip, 38dip), Left, Top, Width - 144dip, 38dip)
	Dim icons() As Int = Array As Int(Theme.IC_FOLDER, Theme.IC_PRINT, Theme.IC_CHECKLIST)
	Dim actions() As String = Array As String("Download_All", "Print_All", "Delivery_List")
	For i = 0 To 2
		Host.AddView(kit.CreateIconButton(Me, actions(i), "", icons(i), Theme.RowText, Theme.SurfaceHover, 42dip, 38dip), Left + Width - 138dip + i * 48dip, Top, 42dip, 38dip)
	Next
End Sub

Private Sub Share_All (Value As Object)
	page.SharePaths(Paths)
End Sub

Private Sub Download_All (Value As Object)
	page.DownloadPaths(Paths)
End Sub

Private Sub Share_One (Path As Object)
	Dim one As List
	one.Initialize
	one.Add(Path)
	page.SharePaths(one)
End Sub

Private Sub SizeText (Bytes As Long) As String
	If Bytes < 1048576 Then Return Max(1, Round(Bytes / 1024)) & " KB"
	Return NumberFormat(Bytes / 1048576, 1, 1) & " MB"
End Sub

Private Sub List_Open (Path As Object)
	If File.Exists(Path, "") Then
		kit.OpenExternal(Path, "")
	Else
		page.ShowToast(Lang.T("The file is no longer in the folder."))
	End If
End Sub

Private Sub List_Changed (Value As Object)
End Sub

Private Sub List_Button (Value As Object)
	Dim v() As String = Value
	If v(0) = "open" Then
		List_Open(v(1))
		Return
	End If
	Dim menu As List
	menu.Initialize
	menu.Add(kit.MenuItem("List_Open", v(1), Lang.T("Open"), Theme.IC_VIEW))
	menu.Add(kit.MenuItem("Print_One", v(1), Lang.T("Print"), Theme.IC_PRINT))
	#If B4J
	menu.Add(kit.MenuItem("Open_Location", "", Lang.T("Open folder"), Theme.IC_FOLDER))
	menu.Add(kit.MenuItem("Copy_Path", v(1), Lang.T("Copy the file path"), Theme.IC_COPY))
	#Else
	menu.Add(kit.MenuItem("Share_One", v(1), Lang.T("Share"), Theme.IC_SHARE))
	#End If
	kit.ShowMenu(Me, menu)
End Sub

Private Sub List_Action (Action As Object)
	If "share" = Action Then
		page.SharePaths(table.PickedKeys)
	Else
		page.PrintPaths(table.PickedKeys)
	End If
End Sub

Private Sub Delivery_List (Value As Object)
	page.MakeDeliveryList(Database.FindBatch(Location), Location)
End Sub

Private Sub Print_All (Value As Object)
	page.PrintPaths(Paths)
End Sub

Private Sub Print_One (Path As Object)
	Dim one As List
	one.Initialize
	one.Add(Path)
	page.PrintPaths(one)
End Sub

Private Sub Copy_Path (Path As Object)
	kit.CopyText(Path)
	page.ShowToast(Lang.T("Path copied."))
End Sub

Private Sub Open_Location (Value As Object)
	If Location.ToLowerCase.EndsWith(".pdf") Then
		kit.OpenExternal(DocumentStore.FolderOf(Location), "")
	Else
		kit.OpenExternal(Location, "")
	End If
End Sub
