B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'About section: the app and its author.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)

	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	content.AddView(c, margin, 0, usable, 84dip + 4 * 64dip)
	c.AddView(kit.CreateImage("lotedoc.png", 44dip), 22dip, 20dip, 44dip, 44dip)
	c.AddView(kit.CreateLabel("LoteDoc", 22, Theme.TextMain, False, "CENTER", "LEFT"), 82dip, 0, usable - 100dip, 84dip)

	DrawLine(c, 84dip, usable)
	c.AddView(kit.CreateIcon(Theme.IC_OK, Theme.RowAccent, 22dip), 33dip, 105dip, 22dip, 22dip)
	c.AddView(kit.CreateLabel(Lang.F("Version {1}", Theme.APP_VERSION), 14, Theme.TextMain, False, "BOTTOM", "LEFT"), 82dip, 90dip, usable - 100dip, 25dip)
	c.AddView(kit.CreateLabel(Lang.T("Works without internet. Everything stays on this computer."), 13, Theme.TextMuted, False, "TOP", "LEFT"), 82dip, 117dip, usable - 100dip, 24dip)

	DrawLink(c, 148dip, usable, Lang.T("Developer's portfolio"), Theme.AUTHOR_SITE, Theme.IC_EXTERNAL, False)
	DrawLink(c, 212dip, usable, "LinkedIn", Theme.AUTHOR_LINKEDIN, Theme.IC_EXTERNAL, False)
	DrawLink(c, 276dip, usable, Lang.T("Report a problem"), "mailto:" & Theme.AUTHOR_EMAIL & "?subject=LoteDoc%20" & Theme.APP_VERSION, Theme.IC_MAIL, True)

	Dim n As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	content.AddView(n, margin, 356dip, usable, 124dip)
	n.AddView(kit.CreateLabel("LoteDoc", 14, Theme.TextMain, False, "CENTER", "LEFT"), 22dip, 14dip, usable - 44dip, 24dip)
	n.AddView(kit.CreateLabel(Lang.F("Developed by {1}, 2026.", Theme.AUTHOR_NAME) & " " & Theme.AUTHOR_EMAIL, 14, Theme.TextMuted, False, "CENTER", "LEFT"), 22dip, 38dip, usable - 44dip, 24dip)
	Dim icons As B4XView = kit.CreateClickable(Me, "Open_Link", "https://lucide.dev", Theme.CLEAR, Theme.SurfaceHover, Theme.CLEAR, 6dip)
	n.AddView(icons, 14dip, 78dip, 220dip, 30dip)
	icons.AddView(kit.CreateLabel(Lang.T("Icons: Lucide (ISC)"), 14, Theme.Accent, False, "CENTER", "LEFT"), 8dip, 0, 204dip, 30dip)
	Host.AddView(kit.CreateScroll(content, Width, 492dip), 0, 0, Width, Height)
End Sub

Private Sub DrawLine (Parent As B4XView, Top As Int, Width As Int)
	Parent.AddView(kit.CreatePanel(Theme.Line), 1dip, Top, Width - 2dip, 1dip)
End Sub

'The whole line is clickable. Last: follows the round corners of the card.
Private Sub DrawLink (Parent As B4XView, Top As Int, Width As Int, Text As String, Url As String, Icon As Int, Last As Boolean)
	DrawLine(Parent, Top, Width)
	Dim radius As Int = 0
	If Last Then radius = 13dip
	Dim p As B4XView = kit.CreateClickable(Me, "Open_Link", Url, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, radius)
	Parent.AddView(p, 1dip, Top + 1dip, Width - 2dip, 62dip)
	p.AddView(kit.CreateLabel(Text, 14, Theme.TextMain, False, "CENTER", "LEFT"), 21dip, 0, Width - 90dip, 62dip)
	p.AddView(kit.CreateIcon(Icon, Theme.ROW_GREY, 20dip), Width - 44dip, 21dip, 20dip, 20dip)
End Sub

Private Sub Open_Link (Url As Object)
	kit.OpenLink(Url)
End Sub
