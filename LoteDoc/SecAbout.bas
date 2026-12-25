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
	Private lblState As B4XView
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
	Dim cardHeight As Int = 84dip + 6 * 64dip
	#If B4A
	cardHeight = cardHeight - 64dip
	#End If
	content.AddView(c, margin, 0, usable, cardHeight)
	c.AddView(kit.CreateImage("lotedoc.png", 44dip), 22dip, 20dip, 44dip, 44dip)
	c.AddView(kit.CreateLabel("LoteDoc", 22, Theme.TextMain, False, "CENTER", "LEFT"), 82dip, 0, usable - 100dip, 84dip)

	DrawLine(c, 84dip, usable)
	pnlVersion = kit.CreatePanel(Theme.CLEAR)
	c.AddView(pnlVersion, 1dip, 85dip, usable - 2dip, 62dip)
	#If B4J
	If Database.IsStore = False Then updates.Check
	#End If
	DrawVersion

	#If B4J
	DrawLink(c, 148dip, usable, Lang.T("LibreOffice (optional): for templates with charts and diagrams"), Theme.LIBREOFFICE_PAGE, Theme.IC_EXTERNAL, False)
	Dim top As Int = 212dip
	#Else
	Dim top As Int = 148dip
	#End If
	DrawLink(c, top, usable, Lang.T("Developer's portfolio"), Theme.AUTHOR_SITE, Theme.IC_EXTERNAL, False)
	DrawLink(c, top + 64dip, usable, "LinkedIn", Theme.AUTHOR_LINKEDIN, Theme.IC_EXTERNAL, False)
	Dim privacy As String = Theme.PRIVACY_PAGE
	If Lang.Code = "pt" Then privacy = Theme.PRIVACY_PAGE_PT
	DrawLink(c, top + 128dip, usable, Lang.T("Privacy policy"), privacy, Theme.IC_EXTERNAL, False)
	DrawLink(c, top + 192dip, usable, Lang.T("Report a problem"), "mailto:" & Theme.AUTHOR_EMAIL & "?subject=LoteDoc%20" & Theme.APP_VERSION, Theme.IC_MAIL, True)

	Dim n As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	'On narrow screens the address goes to the next line, and the sentence takes two
	Dim extra As Int = 0
	Dim author As String = Lang.F("Developed by {1}, 2026.", Theme.AUTHOR_NAME) & " " & Theme.AUTHOR_EMAIL
	If page.IsCompact Then
		extra = 22dip
		author = Lang.F("Developed by {1}, 2026.", Theme.AUTHOR_NAME) & CRLF & Theme.AUTHOR_EMAIL
	End If
	content.AddView(n, margin, cardHeight + 16dip, usable, 148dip + 2 * extra)
	n.AddView(kit.CreateLabel("LoteDoc", 14, Theme.TextMain, False, "CENTER", "LEFT"), 22dip, 14dip, usable - 44dip, 24dip)
	n.AddView(kit.CreateLabel(author, 14, Theme.TextMuted, False, "CENTER", "LEFT"), 22dip, 38dip, usable - 44dip, 24dip + extra)
	n.AddView(kit.CreateLabel(Lang.T("Works without internet. Your data stays on this device."), 14, Theme.TextMuted, False, "CENTER", "LEFT"), 22dip, 62dip + extra, usable - 44dip, 24dip + extra)
	Dim icons As B4XView = kit.CreateClickable(Me, "Open_Link", "https://lucide.dev", Theme.CLEAR, Theme.SurfaceHover, Theme.CLEAR, 6dip)
	n.AddView(icons, 14dip, 102dip + 2 * extra, 220dip, 30dip)
	icons.AddView(kit.CreateLabel(Lang.T("Icons: Lucide (ISC)"), 14, Theme.Accent, False, "CENTER", "LEFT"), 8dip, 0, 204dip, 30dip)
	Host.AddView(kit.CreateScroll(content, Width, 644dip + 2 * extra), 0, 0, Width, Height)
End Sub

'The version, and whether there is a newer one. A click on the line opens the page of the version on GitHub.
Private Sub DrawVersion
	pnlVersion.RemoveAllViews
	Dim width As Int = pnlVersion.Width
	Dim icon As Int = Theme.IC_OK
	Dim row As Int = Theme.RowAccent
	Dim text As String = ""
	'Where the text ends and the buttons start
	Dim right As Int = width - 53dip
	Dim address As String = Theme.RELEASES_PAGE
	If Database.IsStore Then address = Theme.STORE_PAGE
	#If B4A
	address = Theme.PLAY_PAGE
	#End If
	Dim line As B4XView = kit.CreateClickable(Me, "Open_Link", address, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, 0)
	pnlVersion.AddView(line, 0, 0, width, 62dip)
	#If B4J
	If Database.IsStore Then
		kit.Tip(line, Lang.T("Open in the Microsoft Store"))
	Else
		kit.Tip(line, Lang.T("Open the version on GitHub"))
	End If
	Dim state As String = updates.State
	If Database.IsStore Then state = "store"
	Select state
		Case "store"
			text = Lang.T("The Microsoft Store keeps LoteDoc up to date.")
		Case "checking"
			text = Lang.T("Checking for updates...")
			icon = Theme.IC_REFRESH
			row = Theme.ROW_GREY
		Case "current"
			text = Lang.T("LoteDoc is up to date.")
		Case "new", "ready"
			text = Lang.F("There is a new version: {1}", updates.Latest)
			icon = Theme.IC_WARNING
			right = width - 20dip
			If updates.State = "ready" Then
				text = Lang.F("Version {1} is ready to install.", updates.Latest)
				right = AddButton(right, "Install_Update", Lang.T("Install"), Theme.IC_OK, "primary", 124dip)
			Else If updates.CanInstall Then
				right = AddButton(right, "Start_Update", Lang.T("Update"), Theme.IC_REFRESH, "primary", 132dip)
			End If
			right = AddButton(right, "Open_Link", Lang.T("See version"), Theme.IC_EXTERNAL, "outline", 136dip)
		Case "downloading"
			text = Lang.F("Downloading: {1}%", updates.Percent)
			icon = Theme.IC_REFRESH
			row = Theme.ROW_GREY
			right = AddButton(right, "Cancel_Update", Lang.T("Cancel"), -1, "outline", 100dip)
		Case "none"
			text = Lang.T("No version has been published yet.")
		Case Else
			text = Lang.T("Could not check for updates. You can go on working without internet.")
			icon = Theme.IC_WARNING
			row = Theme.ROW_GREY
			Dim again As B4XView = kit.CreateIconButton(Me, "Check_Again", "", Theme.IC_REFRESH, Theme.RowText, Theme.SurfaceHover, 38dip, 38dip)
			right = right - 46dip
			pnlVersion.AddView(kit.Tip(again, Lang.T("Check again")), right, 12dip, 38dip, 38dip)
	End Select
	If updates.State <> "new" And updates.State <> "ready" Then line.AddView(kit.CreateIcon(Theme.IC_EXTERNAL, Theme.ROW_GREY, 20dip), width - 42dip, 21dip, 20dip, 20dip)
	#End If
	'Alone in the middle when there is nothing to say about updates
	Dim versionAlign As String = "BOTTOM"
	Dim versionTop As Int = 5dip
	Dim versionHeight As Int = 25dip
	If text = "" Then
		versionAlign = "CENTER"
		versionTop = 0
		versionHeight = 62dip
	End If
	line.AddView(kit.CreateIcon(icon, row, 22dip), 32dip, 20dip, 22dip, 22dip)
	line.AddView(kit.CreateLabel(Lang.F("Version {1}", Theme.APP_VERSION), 14, Theme.TextMain, False, versionAlign, "LEFT"), 81dip, versionTop, right - 89dip, versionHeight)
	lblState = kit.CreateLabel(text, 13, Theme.TextMuted, False, "TOP", "LEFT")
	line.AddView(lblState, 81dip, 32dip, right - 89dip, 24dip)
End Sub

#If B4J
'Puts a button to the left of Right, and returns where the next one ends.
Private Sub AddButton (Right As Int, Action As String, Text As String, Icon As Int, Style As String, Width As Int) As Int
	pnlVersion.AddView(kit.CreateButton(Me, Action, Theme.RELEASES_PAGE, Text, Icon, Style, Width, 40dip), Right - Width, 11dip, Width, 40dip)
	Return Right - Width - 10dip
End Sub

Private Sub Update_Changed (Value As Object)
	If page.IsShowing("about") Then DrawVersion
End Sub

Private Sub Check_Again (Value As Object)
	If Database.IsStore = False Then updates.Check
	DrawVersion
End Sub

Private Sub Start_Update (Value As Object)
	updates.Download
	DrawVersion
End Sub

Private Sub Cancel_Update (Value As Object)
	updates.Cancel
End Sub

'Only the text changes, so that Cancel can be clicked at any time.
Private Sub Update_Progress (Value As Object)
	If page.IsShowing("about") Then lblState.Text = Lang.F("Downloading: {1}%", Value)
End Sub

Private Sub Update_Downloaded (Result As Object)
	Dim visible As Boolean = page.IsShowing("about")
	If visible Then DrawVersion
	Select Result
		Case "ok"
			If visible Then
				Install_Update("")
			Else
				page.ShowToast(Lang.F("Version {1} is ready. Install it in About.", updates.Latest))
			End If
		Case "missing"
			page.ShowToast(Lang.T("This version has no LoteDoc.exe yet. Try again later."))
		Case "failed"
			page.ShowToast(Lang.T("The download failed. Check the internet and try again."))
	End Select
End Sub

Private Sub Install_Update (Value As Object)
	page.AskInstall(updates.Latest)
End Sub

'Called by the page, once the user agreed and the work is safe. True: the new version is waiting for this one to close.
Public Sub InstallNow As Boolean
	Return updates.Install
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
