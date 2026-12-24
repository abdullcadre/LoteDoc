B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Template cards and rows, with the menu to use, edit, open, duplicate and delete.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Public Const CARD_HEIGHT As Int = 232dip
	Public Const ROW_HEIGHT As Int = 64dip
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
End Sub

Public Sub DrawCard (Content As B4XView, Template As Map, Left As Int, Top As Int, Width As Int)
	Dim format As String = Template.Get("format")
	Dim c As B4XView = kit.CreateClickable(page, "Use_Template", Template.Get("id"), Theme.Surface, Theme.Surface, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, CARD_HEIGHT)
	Dim tile As B4XView = kit.CreateCard(Theme.FormatTile(format), Theme.FormatTile(format), 10dip)
	c.AddView(tile, 8dip, 8dip, Width - 16dip, 146dip)
	page.TemplatePicture(tile, Template, Width - 16dip, 146dip)
	c.AddView(kit.CreateFormatIcon(format, 26dip), 12dip, 174dip, 26dip, 26dip)
	c.AddView(kit.CreateLabel(TemplateLibrary.DisplayName(Template), 14, Theme.TextMain, True, "CENTER", "LEFT"), 46dip, 160dip, Width - 58dip, 40dip)
	c.AddView(kit.CreateLabel(Lang.T(Template.Get("category")), 12, Theme.TextMuted, False, "CENTER", "LEFT"), 46dip, 200dip, Width - 58dip, 20dip)
	AddCorner(Content, Template, Left + Width - 46dip, Top + 14dip, 32dip, Theme.Surface)
End Sub

Public Sub DrawRow (Content As B4XView, Template As Map, Left As Int, Top As Int, Width As Int)
	Dim format As String = Template.Get("format")
	Dim c As B4XView = kit.CreateClickable(page, "Use_Template", Template.Get("id"), Theme.Surface, Theme.SurfaceHover, Theme.Line, 12dip)
	Content.AddView(c, Left, Top, Width, ROW_HEIGHT - 8dip)
	c.AddView(kit.CreateFormatIcon(format, 32dip), 14dip, 12dip, 32dip, 32dip)
	Dim nameWidth As Int = (Width - 130dip) * 0.6
	c.AddView(kit.CreateLabel(TemplateLibrary.DisplayName(Template), 14, Theme.TextMain, True, "CENTER", "LEFT"), 60dip, 0, nameWidth, 56dip)
	c.AddView(kit.CreateLabel(Lang.T(Template.Get("category")), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 66dip + nameWidth, 0, Width - 170dip - nameWidth, 56dip)
	AddCorner(Content, Template, Left + Width - 46dip, Top + 12dip, 32dip, Theme.CLEAR)
End Sub

'The three-dot button sits over the card, not inside it, so a click does not reach both.
Private Sub AddCorner (Content As B4XView, Template As Map, Left As Int, Top As Int, Side As Int, Back As Int)
	Dim favourite As Int = Template.Get("favourite")
	If favourite = 1 Then Content.AddView(kit.CreateIcon(Theme.COLOR_STAR, Theme.ROW_COLOR, 18dip), Left - 26dip, Top + 7dip, 18dip, 18dip)
	Dim place As Map
	place.Initialize
	place.Put("content", Content)
	place.Put("template", Template)
	place.Put("right", Left + Side)
	place.Put("top", Top + Side + 4dip)
	Dim b As B4XView = kit.CreateIconButton(Me, "Open_Menu", place, Theme.IC_MORE, Theme.RowText, Theme.SurfaceHover, Side, Side)
	kit.SetColors(b, Back, Theme.SurfaceHover, Theme.CLEAR)
	Content.AddView(b, Left, Top, Side, Side)
End Sub

Private Sub Open_Menu (Place As Object)
	Dim m As Map = Place
	Dim template As Map = m.Get("template")
	Dim id As Int = template.Get("id")
	Dim items As List
	items.Initialize
	items.Add(MenuItem("Use_Item", id, Lang.T("Use this template"), Theme.IC_PLAY))
	items.Add(MenuItem("Edit_Item", id, Lang.T("Edit texts"), Theme.IC_EDIT))
	#If B4J
	items.Add(MenuItem("Open_Item", id, OpenText(template.Get("format")), Theme.IC_EXTERNAL))
	#End If
	items.Add(MenuItem("Duplicate_Item", id, Lang.T("Duplicate"), Theme.IC_DUPLICATE))
	Dim favourite As Int = template.Get("favourite")
	If favourite = 1 Then
		items.Add(MenuItem("Favourite_Item", id, Lang.T("Remove from favourites"), Theme.IC_STAR))
	Else
		items.Add(MenuItem("Favourite_Item", id, Lang.T("Add to favourites"), Theme.IC_STAR))
	End If
	Dim included As Int = template.Get("included")
	If included = 0 Then
		Dim remove As Map = MenuItem("Ask_Delete", id, Lang.T("Delete"), Theme.COLOR_TRASH)
		remove.Put("row", Theme.ROW_COLOR)
		items.Add(remove)
	Else If TemplateLibrary.WasEdited(template) Then
		items.Add(MenuItem("Ask_Restore", id, Lang.T("Restore the original"), Theme.IC_RESTORE))
	End If
	Dim parent As B4XView = m.Get("content")
	Dim right As Int = m.Get("right")
	Dim top As Int = m.Get("top")
	kit.ShowMenu(parent, Me, items, right, top)
End Sub

Private Sub MenuItem (Action As String, Id As Int, Text As String, Icon As Int) As Map
	Dim m As Map
	m.Initialize
	m.Put("action", Action)
	m.Put("value", Id)
	m.Put("text", Text)
	m.Put("icon", Icon)
	m.Put("row", Theme.RowText)
	m.Put("color", Theme.TextMain)
	Return m
End Sub

Public Sub OpenText (Format As String) As String
	Dim result As String = Lang.T("Open in the browser")
	If Format = "PPTX" Then result = Lang.T("Open in PowerPoint")
	If Format = "DOCX" Then result = Lang.T("Open in Word")
	Return result
End Sub

#Region Menu actions
Private Sub Use_Item (Id As Object)
	page.UseTemplate(Id)
End Sub

Private Sub Edit_Item (Id As Object)
	page.EditTemplate(Id)
End Sub

Private Sub Open_Item (Id As Object)
	page.OpenTemplate(Id)
End Sub

Private Sub Duplicate_Item (Id As Object)
	TemplateLibrary.DuplicateTemplate(Database.GetTemplate(Id))
	page.Redraw
	page.ShowToast(Lang.T("Copy added to the library."))
End Sub

Private Sub Favourite_Item (Id As Object)
	Database.ToggleFavourite(Id)
	page.Redraw
End Sub

Private Sub Ask_Restore (Id As Object)
	page.AskConfirm(Lang.T("Restore the original?"), Lang.T("Your changes to this template are lost."), Lang.T("Restore"), Me, "Restore_Item", Id)
End Sub

Private Sub Ask_Delete (Id As Object)
	page.AskConfirm(Lang.T("Delete this template?"), Lang.F("{1} leaves the library. Documents already generated do not change.", TemplateLibrary.DisplayName(Database.GetTemplate(Id))), Lang.T("Delete"), Me, "Delete_Item", Id)
End Sub

Private Sub Restore_Item (Id As Object)
	Dim message As String = Lang.T("Original template restored.")
	Try
		TemplateLibrary.RestoreOriginal(Database.GetTemplate(Id))
	Catch
		Log(LastException)
		message = Lang.T("The file is in use. Close it in the other program and try again.")
	End Try
	page.Redraw
	page.ShowToast(message)
End Sub

Private Sub Delete_Item (Id As Object)
	Database.DeleteTemplate(Id)
	page.TemplateDeleted(Id)
	page.ShowToast(Lang.T("Template moved to the recycle bin."))
End Sub
#End Region
