B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Templates section: the library, filtered by format, as cards or as a list.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private cards As TemplateCards
	Private Filter As String
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, mCards As TemplateCards)
	kit = mKit
	page = mPage
	cards = mCards
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim filters As List
	filters.Initialize
	filters.Add(Array As String("", Lang.T("All")))
	filters.Add(Array As String("PPTX", "PowerPoint"))
	filters.Add(Array As String("DOCX", "Word"))
	filters.Add(Array As String("HTML", "HTML"))
	kit.AddPills(Host, Me, "Set_Filter", filters, Filter, margin, 4dip, Min(110dip, (usable - 24dip) / 4))

	Dim view As String = Database.GetSetting("templates_view", "grid")
	Dim views As List
	views.Initialize
	views.Add(Array As String("grid", "", Theme.IC_GRID))
	views.Add(Array As String("list", "", Theme.IC_LIST))
	Dim listTop As Int = 58dip
	Dim barTop As Int = 0
	If usable < 760dip Then
		barTop = 50dip
		listTop = 108dip
	End If
	kit.AddSegments(Host, Me, "Set_View", views, view, margin + usable - 96dip, barTop, 44dip, 44dip)
	Host.AddView(kit.CreateButton(page, "Choose_File", "import", Lang.T("Import template"), Theme.IC_UPLOAD, "primary", 178dip, 44dip), margin + usable - 286dip, barTop, 178dip, 44dip)

	Dim items As List = Database.ListTemplates(Filter, 500)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim total As Int
	If view = "list" Then
		For i = 0 To items.Size - 1
			cards.DrawRow(content, items.Get(i), margin, 4dip + i * cards.ROW_HEIGHT, usable)
		Next
		total = items.Size * cards.ROW_HEIGHT + 16dip
	Else
		Dim columns As Int = Max(1, Floor((usable + 16dip) / 220dip))
		Dim cardWidth As Int = (usable - (columns - 1) * 16dip) / columns
		For i = 0 To items.Size - 1
			cards.DrawCard(content, items.Get(i), margin + (i Mod columns) * (cardWidth + 16dip), 4dip + Floor(i / columns) * (cards.CARD_HEIGHT + 16dip), cardWidth)
		Next
		total = Ceil(items.Size / columns) * (cards.CARD_HEIGHT + 16dip) + 8dip
	End If
	If items.Size = 0 Then content.AddView(kit.CreateLabel(Lang.T("There are no templates of this type yet."), 14, Theme.TextMuted, False, "TOP", "LEFT"), margin, 12dip, usable, 40dip)
	'At least the visible height, so the menu of the last row has room
	Host.AddView(kit.CreateScroll(content, Width, Max(total, Height - listTop - 4dip)), 0, listTop, Width, Height - listTop)
End Sub

Private Sub Set_Filter (Value As Object)
	Filter = Value
	page.Redraw
End Sub

Private Sub Set_View (Value As Object)
	Database.SaveSetting("templates_view", Value)
	page.Redraw
End Sub
