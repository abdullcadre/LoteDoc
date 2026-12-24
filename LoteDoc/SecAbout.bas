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
	Private pnlVersion As B4XView
	#If B4J
	Private updates As UpdateCheck
	#End If
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	#If B4J
	updates.Initialize(Me)
	#End If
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
	pnlVersion = kit.CreatePanel(Theme.CLEAR)
	c.AddView(pnlVersion, 1dip, 85dip, usable - 2dip, 62dip)
	#If B4J
	updates.Check
	#End If
	DrawVersion

	DrawLink(c, 148dip, usable, Lang.T("Developer's portfolio"), Theme.AUTHOR_SITE, Theme.IC_EXTERNAL, False)
	DrawLink(c, 212dip, usable, "LinkedIn", Theme.AUTHOR_LINKEDIN, Theme.IC_EXTERNAL, False)
	DrawLink(c, 276dip, usable, Lang.T("Report a problem"), "mailto:" & Theme.AUTHOR_EMAIL & "?subject=LoteDoc%20" & Theme.APP_VERSION, Theme.IC_MAIL, True)

	Dim n As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	content.AddView(n, margin, 356dip, usable, 148dip)
	n.AddView(kit.CreateLabel("LoteDoc", 14, Theme.TextMain, False, "CENTER", "LEFT"), 22dip, 14dip, usable - 44dip, 24dip)
	n.AddView(kit.CreateLabel(Lang.F("Developed by {1}, 2026.", Theme.AUTHOR_NAME) & " " & Theme.AUTHOR_EMAIL, 14, Theme.TextMuted, False, "CENTER", "LEFT"), 22dip, 38dip, usable - 44dip, 24dip)
	n.AddView(kit.CreateLabel(Lang.T("Works without internet. Your data stays on this computer."), 14, Theme.TextMuted, False, "CENTER", "LEFT"), 22dip, 62dip, usable - 44dip, 24dip)
	Dim icons As B4XView = kit.CreateClickable(Me, "Open_Link", "https://lucide.dev", Theme.CLEAR, Theme.SurfaceHover, Theme.CLEAR, 6dip)
	n.AddView(icons, 14dip, 102dip, 220dip, 30dip)
	icons.AddView(kit.CreateLabel(Lang.T("Icons: Lucide (ISC)"), 14, Theme.Accent, False, "CENTER", "LEFT"), 8dip, 0, 204dip, 30dip)
	Host.AddView(kit.CreateScroll(content, Width, 516dip), 0, 0, Width, Height)
End Sub

'The version, and whether there is a newer one.
Private Sub DrawVersion
	pnlVersion.RemoveAllViews
	Dim width As Int = pnlVersion.Width
	Dim icon As Int = Theme.IC_OK
	Dim row As Int = Theme.RowAccent
	Dim text As String = ""
	#If B4J
	Select updates.State
		Case "checking"
			text = Lang.T("Checking for updates...")
			icon = Theme.IC_REFRESH
			row = Theme.ROW_GREY
		Case "current"
			text = Lang.T("LoteDoc is up to date.")
		Case "new"
			text = Lang.F("There is a new version: {1}", updates.Latest)
			icon = Theme.IC_WARNING
			Dim download As B4XView = kit.CreateButton(Me, "Open_Link", Theme.RELEASES_PAGE, Lang.T("Download"), Theme.IC_EXTERNAL, "primary", 136dip, 40dip)
			pnlVersion.AddView(download, width - 156dip, 11dip, 136dip, 40dip)
		Case "none"
			text = Lang.T("No version has been published yet.")
		Case Else
			text = Lang.T("Could not check for updates. You can go on working without internet.")
			icon = Theme.IC_WARNING
			row = Theme.ROW_GREY
			Dim again As B4XView = kit.CreateIconButton(Me, "Check_Again", "", Theme.IC_REFRESH, Theme.RowText, Theme.SurfaceHover, 38dip, 38dip)
			pnlVersion.AddView(kit.Tip(again, Lang.T("Check again")), width - 53dip, 12dip, 38dip, 38dip)
	End Select
	#End If
	pnlVersion.AddView(kit.CreateIcon(icon, row, 22dip), 32dip, 20dip, 22dip, 22dip)
	pnlVersion.AddView(kit.CreateLabel(Lang.F("Version {1}", Theme.APP_VERSION), 14, Theme.TextMain, False, "BOTTOM", "LEFT"), 81dip, 5dip, width - 250dip, 25dip)
	pnlVersion.AddView(kit.CreateLabel(text, 13, Theme.TextMuted, False, "TOP", "LEFT"), 81dip, 32dip, width - 250dip, 24dip)
End Sub

#If B4J
Private Sub Update_Changed (Value As Object)
	If page.IsShowing("about") Then DrawVersion
End Sub

Private Sub Check_Again (Value As Object)
	updates.Check
	DrawVersion
End Sub
#End If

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
