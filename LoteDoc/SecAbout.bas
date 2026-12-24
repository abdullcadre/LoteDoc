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
	Dim usable As Int = Min(760dip, Width - 2 * margin)

	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 16dip)
	Host.AddView(c, margin, 4dip, usable, 124dip)
	c.AddView(kit.CreateImage("lotedoc.png", 76dip), 24dip, 24dip, 76dip, 76dip)
	c.AddView(kit.CreateLabel("LoteDoc", 26, Theme.TextMain, True, "BOTTOM", "LEFT"), 122dip, 16dip, usable - 144dip, 40dip)
	c.AddView(kit.CreateLabel(Lang.F("Version {1}", Theme.APP_VERSION) & ". " & Lang.T("Certificates, letters and invitations for everyone at once, without internet."), 14, Theme.TextMuted, False, "TOP", "LEFT"), 122dip, 61dip, usable - 144dip, 44dip)

	Dim a As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 16dip)
	Host.AddView(a, margin, 144dip, usable, 232dip)
	Dim portrait As B4XView = kit.CreateCard(Theme.PRIMARY, Theme.PRIMARY, 34dip)
	a.AddView(portrait, 24dip, 24dip, 68dip, 68dip)
	portrait.AddView(kit.CreateLabel("AC", 22, Theme.WHITE, True, "CENTER", "CENTER"), 0, 0, 68dip, 68dip)
	a.AddView(kit.CreateLabel(Theme.AUTHOR_NAME, 20, Theme.TextMain, True, "BOTTOM", "LEFT"), 112dip, 20dip, usable - 136dip, 34dip)
	a.AddView(kit.CreateLabel(Lang.T("Front-end and back-end developer, lecturer and ICT trainer. Mozambique."), 14, Theme.TextMuted, False, "TOP", "LEFT"), 112dip, 58dip, usable - 136dip, 44dip)
	a.AddView(kit.CreateLabel(Lang.T("Works with B4X, Android, PHP, Python, JavaScript, MySQL and SQLite."), 14, Theme.TextMuted, False, "TOP", "LEFT"), 24dip, 114dip, usable - 48dip, 40dip)

	Dim w As Int = Min(150dip, (usable - 72dip) / 3)
	a.AddView(kit.CreateButton(Me, "Open_Link", Theme.AUTHOR_SITE, Lang.T("Portfolio"), Theme.IC_EXTERNAL, "primary", w, 44dip), 24dip, 164dip, w, 44dip)
	a.AddView(kit.CreateButton(Me, "Open_Link", Theme.AUTHOR_LINKEDIN, "LinkedIn", Theme.IC_EXTERNAL, "outline", w, 44dip), 36dip + w, 164dip, w, 44dip)
	a.AddView(kit.CreateButton(Me, "Open_Link", "mailto:" & Theme.AUTHOR_EMAIL, "Email", Theme.IC_MAIL, "outline", w, 44dip), 48dip + 2 * w, 164dip, w, 44dip)
End Sub

Private Sub Open_Link (Url As Object)
	kit.OpenLink(Url)
End Sub
