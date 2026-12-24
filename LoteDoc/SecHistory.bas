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
	Public Const ROW_HEIGHT As Int = 82dip
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim items As List = Database.ListBatches(200)
	If items.Size = 0 Then
		Host.AddView(kit.CreateLabel(Lang.T("No documents generated yet. Start with New batch."), 14, Theme.TextMuted, False, "TOP", "LEFT"), margin, 4dip, usable, 40dip)
		Return
	End If
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	For i = 0 To items.Size - 1
		DrawBatch(content, items.Get(i), margin, 4dip + i * ROW_HEIGHT, usable)
	Next
	Host.AddView(kit.CreateScroll(content, Width, items.Size * ROW_HEIGHT + 12dip), 0, 0, Width, Height)
End Sub

Public Sub DrawBatch (Content As B4XView, m As Map, Left As Int, Top As Int, Width As Int)
	Dim c As B4XView = kit.CreateClickable(Me, "Open_Batch", m, Theme.Surface, Theme.SurfaceHover, Theme.Line, 14dip)
	Content.AddView(c, Left, Top, Width, ROW_HEIGHT - 12dip)
	Dim format As String = TemplateLibrary.FormatOf(m.Get("file_name"))
	Dim created As Long = m.Get("created_at")
	Dim savedAt As String = m.Get("folder")
	If savedAt.ToLowerCase.EndsWith(".zip") Then format = "ZIP"
	Dim tile As B4XView = kit.CreateCard(Theme.FormatTile(format), Theme.FormatTile(format), 10dip)
	c.AddView(tile, 11dip, 11dip, 48dip, 48dip)
	tile.AddView(kit.CreateFormatIcon(format, 32dip), 8dip, 8dip, 32dip, 32dip)
	c.AddView(kit.CreateLabel(m.Get("name"), 15, Theme.TextMain, True, "BOTTOM", "LEFT"), 74dip, 8dip, Width - 230dip, 26dip)
	c.AddView(kit.CreateLabel(Lang.F2("{1}, {2}", Lang.Documents(m.Get("total")), DateTime.Date(created) & " " & DateTime.Time(created)), 13, Theme.TextMuted, False, "TOP", "LEFT"), 74dip, 37dip, Width - 230dip, 24dip)
	If File.Exists(savedAt, "") Then
		c.AddView(kit.CreateIcon(Theme.IC_VIEW, Theme.RowAccent, 18dip), Width - 128dip, 26dip, 18dip, 18dip)
		c.AddView(kit.CreateLabel(Lang.T("View"), 14, Theme.Accent, True, "CENTER", "LEFT"), Width - 102dip, 15dip, 44dip, 40dip)
	Else
		c.AddView(kit.CreateLabel(Lang.T("Files not found"), 13, Theme.Warning, False, "CENTER", "RIGHT"), Width - 226dip, 15dip, 160dip, 40dip)
	End If
	'Over the card, not inside it, so a click does not reach both
	Content.AddView(kit.CreateIconButton(Me, "Ask_Delete", m.Get("id"), Theme.COLOR_TRASH, Theme.ROW_COLOR, Theme.DangerSoft, 40dip, 40dip), Left + Width - 52dip, Top + 15dip, 40dip, 40dip)
End Sub

Private Sub Open_Batch (Data As Object)
	Dim m As Map = Data
	page.OpenDocuments(m.Get("id"), m.Get("name"), m.Get("folder"))
End Sub

Private Sub Ask_Delete (Id As Object)
	page.AskConfirm(Lang.T("Remove this batch?"), Lang.T("It leaves the history. The documents stay in the folder."), Lang.T("Remove"), Me, "Delete_Batch", Id)
End Sub

Private Sub Delete_Batch (Id As Object)
	Database.DeleteBatch(Id)
	page.Redraw
	page.ShowToast(Lang.T("Batch moved to the recycle bin."))
End Sub
