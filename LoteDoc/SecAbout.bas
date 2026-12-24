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
	Dim usable As Int = Min(860dip, Width - 2 * margin)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)

	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	content.AddView(c, margin, 4dip, usable, 92dip)
	c.AddView(kit.CreateImage("lotedoc.png", 52dip), 20dip, 20dip, 52dip, 52dip)
	c.AddView(kit.CreateLabel("LoteDoc", 18, Theme.TextMain, True, "BOTTOM", "LEFT"), 90dip, 14dip, usable - 220dip, 30dip)
	c.AddView(kit.CreateLabel(Lang.T("Certificates, letters and invitations for everyone at once, without internet."), 13, Theme.TextMuted, False, "TOP", "LEFT"), 90dip, 46dip, usable - 220dip, 38dip)
	c.AddView(kit.CreateLabel(Lang.F("Version {1}", Theme.APP_VERSION), 13, Theme.TextMuted, True, "CENTER", "RIGHT"), usable - 130dip, 0, 110dip, 92dip)

	Dim a As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	content.AddView(a, margin, 112dip, usable, 262dip)
	DrawRow(a, 0, usable, Lang.T("Developer"), Theme.AUTHOR_NAME, "", "", -1)
	DrawRow(a, 1, usable, Lang.T("Portfolio"), "abdullcadre.github.io", Lang.T("Open"), Theme.AUTHOR_SITE, Theme.IC_EXTERNAL)
	DrawRow(a, 2, usable, "LinkedIn", "linkedin.com/in/abdullcadre", Lang.T("Open"), Theme.AUTHOR_LINKEDIN, Theme.IC_EXTERNAL)
	DrawRow(a, 3, usable, "Email", Theme.AUTHOR_EMAIL, Lang.T("Write"), "mailto:" & Theme.AUTHOR_EMAIL, Theme.IC_MAIL)

	Dim n As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	content.AddView(n, margin, 390dip, usable, 134dip)
	DrawRow(n, 0, usable, Lang.T("Icons"), "Lucide (ISC)", Lang.T("Open"), "https://lucide.dev", Theme.IC_EXTERNAL)
	DrawRow(n, 1, usable, Lang.T("Data"), Lang.T("Everything stays on this computer."), "", "", -1)
	Host.AddView(kit.CreateScroll(content, Width, 536dip), 0, 0, Width, Height)
End Sub

Private Sub DrawRow (Parent As B4XView, Index As Int, Width As Int, Title As String, Text As String, Action As String, Url As String, Icon As Int)
	Dim y As Int = 3dip + Index * 64dip
	If Index > 0 Then Parent.AddView(kit.CreatePanel(Theme.Line), 20dip, y, Width - 40dip, 1dip)
	Dim titleWidth As Int = Min(170dip, Width * 0.28)
	Parent.AddView(kit.CreateLabel(Title, 14, Theme.TextMain, True, "CENTER", "LEFT"), 20dip, y, titleWidth, 64dip)
	Parent.AddView(kit.CreateLabel(Text, 14, Theme.TextMuted, False, "CENTER", "LEFT"), 24dip + titleWidth, y, Width - titleWidth - 170dip, 64dip)
	If Url <> "" Then Parent.AddView(kit.CreateButton(Me, "Open_Link", Url, Action, Icon, "outline", 116dip, 38dip), Width - 136dip, y + 13dip, 116dip, 38dip)
End Sub

Private Sub Open_Link (Url As Object)
	kit.OpenLink(Url)
End Sub
