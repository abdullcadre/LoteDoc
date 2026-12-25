B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Settings section: language, theme, documents folder, who makes the PDF, PIN and copies of the data.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim total As Int = DrawCards(content, Width)
	Host.AddView(kit.CreateScroll(content, Width, total), 0, 0, Width, Height)
End Sub

'Returns the height.
Private Sub DrawCards (Host As B4XView, Width As Int) As Int
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim narrow As Boolean = (usable < 620dip)
	Dim cardHeight As Int = 92dip
	If narrow Then cardHeight = 140dip
	Dim itemWidth As Int = Min(136dip, (usable - 48dip) / 2)

	Dim languages As List
	languages.Initialize
	languages.Add(Array As String("pt", "Português", Theme.IC_LANGUAGE))
	languages.Add(Array As String("en", "English", Theme.IC_LANGUAGE))
	Dim c As B4XView = DrawCard(Host, Lang.T("Language"), Lang.T("Language of the app. The documents do not change."), margin, 0, usable, cardHeight, 2 * itemWidth)
	Dim x As Int = usable - 2 * itemWidth - 28dip
	Dim y As Int = 24dip
	If narrow Then
		x = 20dip
		y = 80dip
	End If
	kit.AddSegments(c, page, "Set_Language", languages, Lang.Code, x, y, itemWidth, 44dip)

	Dim themes As List
	themes.Initialize
	themes.Add(Array As String("light", Lang.T("Light"), Theme.IC_SUN))
	themes.Add(Array As String("dark", Lang.T("Dark"), Theme.IC_MOON))
	Dim current As String = "light"
	If Theme.Dark Then current = "dark"
	c = DrawCard(Host, Lang.T("Theme"), Lang.T("Colours of the app."), margin, 16dip + cardHeight, usable, cardHeight, 2 * itemWidth)
	kit.AddSegments(c, page, "Set_Theme", themes, current, x, y, itemWidth, 44dip)

	Dim top As Int = 32dip + 2 * cardHeight
	#If B4J
	c = DrawCard(Host, Lang.T("Folder"), TemplateLibrary.FullPath(TemplateLibrary.DocumentsFolder), margin, top, usable, cardHeight, 170dip)
	Dim left As Int = usable - 170dip
	If narrow Then left = 20dip
	c.AddView(kit.CreateButton(page, "Choose_Folder", "", Lang.T("Change folder"), Theme.IC_FOLDER, "soft", 150dip, 44dip), left, y, 150dip, 44dip)

	Dim engines As List
	engines.Initialize
	engines.Add(Array As String("own", "LoteDoc", Theme.IC_OK))
	engines.Add(Array As String("auto", Lang.T("Automatic"), Theme.IC_OK))
	c = DrawCard(Host, "PDF", Lang.T("LoteDoc needs no other program. Automatic uses LibreOffice or Office, if installed."), margin, top + cardHeight + 16dip, usable, cardHeight, 2 * itemWidth)
	kit.AddSegments(c, page, "Set_Engine", engines, Database.GetSetting("pdf_engine", "own"), x, y, itemWidth, 44dip)
	top = top + 2 * cardHeight + 32dip
	#End If

	Dim pinText As String = Lang.T("Ask for a PIN when LoteDoc opens.")
	If page.HasPin Then pinText = Lang.T("LoteDoc asks for the PIN when it opens.")
	c = DrawCard(Host, "PIN", pinText, margin, top, usable, cardHeight, 2 * itemWidth)
	If page.HasPin Then
		c.AddView(kit.CreateButton(page, "Ask_Pin", "remove", Lang.T("Remove"), -1, "outline", itemWidth, 44dip), x, y, itemWidth, 44dip)
		c.AddView(kit.CreateButton(page, "Ask_Pin", "set", Lang.T("Change"), Theme.IC_LOCK, "soft", itemWidth, 44dip), x + itemWidth + 8dip, y, itemWidth, 44dip)
	Else
		Dim pinLeft As Int = x + itemWidth + 8dip
		If narrow Then pinLeft = 20dip
		c.AddView(kit.CreateButton(page, "Ask_Pin", "set", Lang.T("Set a PIN"), Theme.IC_LOCK, "soft", itemWidth, 44dip), pinLeft, y, itemWidth, 44dip)
	End If
	top = top + cardHeight + 16dip
	#If B4J
	c = DrawCard(Host, Lang.T("Copy of your data"), Lang.T("Save everything in one file, or restore it on this or another computer."), margin, top, usable, cardHeight, 2 * itemWidth)
	c.AddView(kit.CreateButton(page, "Choose_Backup", "", Lang.T("Restore"), Theme.IC_RESTORE, "outline", itemWidth, 44dip), x, y, itemWidth, 44dip)
	c.AddView(kit.CreateButton(page, "Ask_Backup", "", Lang.T("Save copy"), Theme.IC_BACKUP, "soft", itemWidth, 44dip), x + itemWidth + 8dip, y, itemWidth, 44dip)
	top = top + cardHeight + 16dip
	#End If
	Return top
End Sub

Private Sub DrawCard (Host As B4XView, Title As String, Text As String, Left As Int, Top As Int, Width As Int, Height As Int, Reserved As Int) As B4XView
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, Width, Height)
	Dim textWidth As Int = Width - 40dip
	If Height < 100dip Then textWidth = Width - Reserved - 64dip
	c.AddView(kit.CreateLabel(Title, 16, Theme.TextMain, True, "CENTER", "LEFT"), 20dip, 12dip, textWidth, 26dip)
	c.AddView(kit.CreateLabel(Text, 13, Theme.TextMuted, False, "TOP", "LEFT"), 20dip, 41dip, textWidth, 40dip)
	Return c
End Sub
