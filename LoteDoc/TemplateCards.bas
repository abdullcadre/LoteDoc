B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Template cards, with the menu to use, edit, open, duplicate and delete.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Public Const CARD_HEIGHT As Int = 232dip
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
End Sub

Public Sub DrawCard (Content As B4XView, Template As Map, Left As Int, Top As Int, Width As Int, WithMenu As Boolean)
	Dim format As String = Template.Get("format")
	Dim c As B4XView = kit.CreateClickable(page, "Use_Template", Template.Get("id"), Theme.Surface, Theme.SurfaceSoft, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, CARD_HEIGHT)
	Dim tile As B4XView = kit.CreateCard(Theme.FormatTile(format), Theme.FormatTile(format), 10dip)
	c.AddView(tile, 8dip, 8dip, Width - 16dip, 146dip)
	page.TemplatePicture(tile, Template, Width - 16dip, 146dip)
	c.AddView(kit.CreateFormatIcon(format, 26dip), 12dip, 174dip, 26dip, 26dip)
	c.AddView(kit.CreateLabel(TemplateLibrary.DisplayName(Template), 14, Theme.TextMain, True, "CENTER", "LEFT"), 46dip, 160dip, Width - 58dip, 40dip)
	c.AddView(kit.CreateLabel(Lang.T(Template.Get("category")), 12, Theme.TextMuted, False, "CENTER", "LEFT"), 46dip, 200dip, Width - 58dip, 20dip)
	If WithMenu Then
		kit.SetRightClick(c, "Template_Menu")
		AddCorner(Content, Template, Left + Width - 46dip, Top + 14dip)
	End If
End Sub

'These buttons sit over the card, not inside it, so a click does not reach both.
Private Sub AddCorner (Content As B4XView, Template As Map, Left As Int, Top As Int)
	Dim id As Int = Template.Get("id")
	Dim favourite As Int = Template.Get("favourite")
	Dim column As Int = Theme.IC_STAR
	Dim row As Int = Theme.ROW_GREY
	Dim text As String = Lang.T("Add to favourites")
	If favourite = 1 Then
		column = Theme.COLOR_STAR
		row = Theme.ROW_COLOR
		text = Lang.T("Remove from favourites")
	End If
	Dim star As B4XView = kit.CreateIconButton(Me, "Favourite_Item", id, column, row, Theme.SurfaceHover, 32dip, 32dip)
	kit.SetColors(star, Theme.Surface, Theme.SurfaceHover, Theme.CLEAR)
	Content.AddView(kit.Tip(star, text), Left - 36dip, Top, 32dip, 32dip)
	Dim dots As B4XView = kit.CreateIconButton(Me, "Open_Menu", id, Theme.IC_MORE, Theme.RowText, Theme.SurfaceHover, 32dip, 32dip)
	kit.SetColors(dots, Theme.Surface, Theme.SurfaceHover, Theme.CLEAR)
	Content.AddView(kit.Tip(dots, Lang.T("Options")), Left, Top, 32dip, 32dip)
End Sub

Private Sub Open_Menu (Id As Object)
	OpenMenu(Id)
End Sub

Public Sub OpenMenu (Id As Int)
	Dim template As Map = Database.GetTemplate(Id)
	Dim items As List
	items.Initialize
	items.Add(kit.MenuItem("Use_Item", Id, Lang.T("Use this template"), Theme.IC_PLAY))
	items.Add(kit.MenuItem("Edit_Item", Id, Lang.T("Edit texts"), Theme.IC_EDIT))
	#If B4J
	items.Add(kit.MenuItem("Open_Item", Id, OpenText(template.Get("format")), Theme.IC_EXTERNAL))
	#End If
	items.Add(kit.MenuItem("Duplicate_Item", Id, Lang.T("Duplicate"), Theme.IC_DUPLICATE))
	Dim favourite As Int = template.Get("favourite")
	If favourite = 1 Then
		items.Add(kit.MenuItem("Favourite_Item", Id, Lang.T("Remove from favourites"), Theme.IC_STAR))
	Else
		items.Add(kit.MenuItem("Favourite_Item", Id, Lang.T("Add to favourites"), Theme.IC_STAR))
	End If
	Dim included As Int = template.Get("included")
	If included = 0 Then
		items.Add(kit.DangerItem("Ask_Delete", Id, Lang.T("Delete")))
	Else If TemplateLibrary.WasEdited(template) Then
		items.Add(kit.MenuItem("Ask_Restore", Id, Lang.T("Restore the original"), Theme.IC_RESTORE))
	End If
	kit.ShowMenu(Me, items)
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
	page.AskConfirm(Lang.T("Delete this template?"), Lang.F("{1} moves to the recycle bin. Documents already generated do not change.", TemplateLibrary.DisplayName(Database.GetTemplate(Id))), Lang.T("Delete"), Me, "Delete_Item", Id)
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
	page.ForgetTemplate(Id)
	page.Redraw
	page.ShowToast(Lang.T("Template moved to the recycle bin."))
End Sub
#End Region
