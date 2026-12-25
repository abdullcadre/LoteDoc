B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Templates section: the library, as cards or as a list.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private cards As TemplateCards
	Private table As DataList
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, mCards As TemplateCards)
	kit = mKit
	page = mPage
	cards = mCards
	table.Initialize(kit, page, Me)
	table.UseCards(cards)
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim view As String = Database.GetSetting("templates_view", "grid")
	Dim views As List
	views.Initialize
	views.Add(Array As String("grid", "", Theme.IC_GRID))
	views.Add(Array As String("list", "", Theme.IC_LIST))
	Dim used As Int = 292dip
	If page.IsCompact Then
		'Cards only; the space is for the search
		used = 52dip
		view = "grid"
		Host.AddView(kit.Tip(kit.CreateIconButton(page, "Choose_File", "import", Theme.IC_UPLOAD, Theme.RowAccent, Theme.SurfaceHover, 42dip, 38dip), Lang.T("Import template")), margin + usable - 42dip, 0, 42dip, 38dip)
	Else
		kit.AddSegments(Host, Me, "Set_View", views, view, margin + usable - 96dip, 0, 44dip, 40dip)
		Host.AddView(kit.CreateButton(page, "Choose_File", "import", Lang.T("Import template"), Theme.IC_UPLOAD, "primary", 176dip, 40dip), margin + usable - 280dip, 0, 176dip, 40dip)
	End If

	table.AsCards = (view = "grid")
	table.Columns.Clear
	table.Columns.Add(Array As String(Lang.T("Name"), 56))
	table.Columns.Add(Array As String(Lang.T("Type"), 24))
	table.Columns.Add(Array As String(Lang.T("Format"), 20))
	table.Buttons.Clear
	table.Buttons.Add(Array As String("star", Theme.IC_STAR, Lang.T("Favourite")))
	table.Buttons.Add(Array As String("menu", Theme.IC_MORE, Lang.T("Options")))
	table.Actions.Clear
	table.Actions.Add(Array As String("star", Lang.T("Favourite"), Theme.IC_STAR))
	table.Actions.Add(Array As String("delete", Lang.T("Delete"), Theme.IC_TRASH))
	FillFilters(table)
	table.SetItems(TemplateItems(table))
	table.Draw(Host, margin, 0, usable, Height - 12dip, 0, used, True)
End Sub

'Also used by the window that chooses a template for the batch.
Public Sub FillFilters (List1 As DataList)
	List1.SetEmpty(Theme.IC_TEMPLATES, Lang.T("No templates"), Lang.T("Import a PowerPoint, Word or HTML file with fields such as {{nome}}."))
	List1.SetEmptyButton(page, "Choose_File", "import", Lang.T("Import template"), Theme.IC_UPLOAD)
	List1.AddFilterEmpty("star", Theme.IC_STAR, Lang.T("No favourites yet"), Lang.T("Click the star of a template to find it here."))
	List1.AddFilterEmpty("mine", Theme.IC_TEMPLATES, Lang.T("No templates of yours yet"), Lang.T("The templates you import or duplicate appear here."))
	List1.Filters.Clear
	List1.Filters.Add(Array As String("", Lang.T("All")))
	List1.Filters.Add(Array As String("star", Lang.T("Favourites")))
	List1.Filters.Add(Array As String("mine", Lang.T("Mine")))
	List1.Filters.Add(Array As String("PPTX", "PowerPoint"))
	List1.Filters.Add(Array As String("DOCX", "Word"))
	List1.Filters.Add(Array As String("HTML", "HTML"))
End Sub

Public Sub OpenText (Format As String) As String
	Return cards.OpenText(Format)
End Sub

Public Sub TemplateItems (List1 As DataList) As List
	Dim result As List
	result.Initialize
	Dim all As List = Database.ListTemplates
	For i = 0 To all.Size - 1
		Dim t As Map = all.Get(i)
		Dim format As String = t.Get("format")
		Dim tags As String = "|" & format & "|"
		Dim favourite As Int = t.Get("favourite")
		Dim included As Int = t.Get("included")
		If favourite = 1 Then tags = tags & "star|"
		If included = 0 Then tags = tags & "mine|"
		Dim m As Map = List1.CreateItem(t.Get("id"), Array As String(TemplateLibrary.DisplayName(t), Lang.T(t.Get("category")), TemplateLibrary.ProgramName(format)), tags, format)
		m.Put("data", t)
		m.Put("star", favourite = 1)
		result.Add(m)
	Next
	Return result
End Sub

Private Sub Set_View (Value As Object)
	Database.SaveSetting("templates_view", Value)
	page.Redraw
End Sub

Private Sub List_Open (Key As Object)
	page.UseTemplate(Key)
End Sub

Private Sub List_Button (Value As Object)
	Dim v() As String = Value
	If v(0) = "star" Then
		Database.ToggleFavourite(v(1))
		page.Redraw
	Else
		cards.OpenMenu(v(1))
	End If
End Sub

Private Sub List_Changed (Value As Object)
End Sub

Private Sub List_Action (Action As Object)
	Dim keys As List = table.PickedKeys
	If "star" = Action Then
		'If they are all favourites, removes them; otherwise adds the missing ones
		Dim missing As Int = 0
		For i = 0 To keys.Size - 1
			If IsFavourite(keys.Get(i)) = False Then missing = missing + 1
		Next
		For i = 0 To keys.Size - 1
			If missing = 0 Or IsFavourite(keys.Get(i)) = False Then Database.ToggleFavourite(keys.Get(i))
		Next
		table.ClearPicked
		page.Redraw
		Return
	End If
	Dim own As Int = 0
	For i = 0 To keys.Size - 1
		If IsIncluded(keys.Get(i)) = False Then own = own + 1
	Next
	If own = 0 Then
		page.ShowToast(Lang.T("The templates that come with LoteDoc cannot be deleted."))
	Else
		page.AskConfirm(Lang.T("Delete the ticked templates?"), Lang.F("Moved to the recycle bin: {1}. The templates that come with LoteDoc stay.", own), Lang.T("Delete"), Me, "Delete_Ticked", "")
	End If
End Sub

Private Sub Delete_Ticked (Value As Object)
	Dim keys As List = table.PickedKeys
	For i = 0 To keys.Size - 1
		If IsIncluded(keys.Get(i)) = False Then
			Database.DeleteTemplate(keys.Get(i))
			page.ForgetTemplate(keys.Get(i))
		End If
	Next
	table.ClearPicked
	page.Redraw
End Sub

Private Sub IsFavourite (Id As Int) As Boolean
	Dim n As Int = Database.GetTemplate(Id).Get("favourite")
	Return n = 1
End Sub

Private Sub IsIncluded (Id As Int) As Boolean
	Dim n As Int = Database.GetTemplate(Id).Get("included")
	Return n = 1
End Sub
