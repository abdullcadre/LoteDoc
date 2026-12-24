B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Home section: start a batch, recent templates and recent batches.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private cards As TemplateCards
	Private history As SecHistory
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, mCards As TemplateCards, mHistory As SecHistory)
	kit = mKit
	page = mPage
	cards = mCards
	history = mHistory
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Width - 2 * margin
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim top As Int = 4dip + DrawHero(content, margin, 4dip, usable)

	content.AddView(kit.CreateLabel(Lang.T("Recent templates"), 18, Theme.TextMain, True, "CENTER", "LEFT"), margin, top + 20dip, usable - 120dip, 32dip)
	content.AddView(kit.CreateButton(page, "Go_Section", "templates", Lang.T("See all"), -1, "soft", 104dip, 34dip), margin + usable - 104dip, top + 19dip, 104dip, 34dip)
	top = top + 64dip
	Dim columns As Int = Max(1, Floor((usable + 16dip) / 200dip))
	Dim cardWidth As Int = (usable - (columns - 1) * 16dip) / columns
	Dim items As List = Database.ListTemplates("", columns)
	For i = 0 To items.Size - 1
		cards.DrawCard(content, items.Get(i), margin + i * (cardWidth + 16dip), top, cardWidth)
	Next
	top = top + cards.CARD_HEIGHT

	Dim batches As List = Database.ListBatches(3)
	If batches.Size > 0 Then
		content.AddView(kit.CreateLabel(Lang.T("Recent batches"), 18, Theme.TextMain, True, "CENTER", "LEFT"), margin, top + 20dip, usable, 32dip)
		top = top + 64dip
		For i = 0 To batches.Size - 1
			history.DrawBatch(content, batches.Get(i), margin, top, usable)
			top = top + history.ROW_HEIGHT
		Next
	End If
	Host.AddView(kit.CreateScroll(content, Width, Max(top + 24dip, Height - 4dip)), 0, 0, Width, Height)
End Sub

'Returns the height used.
Private Sub DrawHero (Content As B4XView, Left As Int, Top As Int, Width As Int) As Int
	Dim wide As Boolean = (Width >= 700dip)
	Dim total As Int = 292dip
	If wide = False Then total = 480dip
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 16dip)
	Content.AddView(c, Left, Top, Width, total)
	Dim textWidth As Int = Width - 48dip
	If wide Then textWidth = Width * 0.5 - 40dip
	Dim size As Int = 30
	If textWidth < 430dip Then size = 23
	c.AddView(kit.CreateLabel(Lang.T("One template, one list,"), size, Theme.TextMain, True, "CENTER", "LEFT"), 28dip, 24dip, textWidth, 42dip)
	c.AddView(kit.CreateLabel(Lang.T("every document"), size, Theme.Accent, True, "CENTER", "LEFT"), 28dip, 64dip, textWidth, 42dip)
	c.AddView(kit.CreateLabel(Lang.T("Certificates, letters and invitations for everyone at once, without internet."), 14, Theme.TextMuted, False, "TOP", "LEFT"), 28dip, 114dip, textWidth, 44dip)
	Dim steps() As String = Array As String(Lang.T("Choose a template"), Lang.T("Choose the Excel list"), Lang.T("Generate the documents"))
	For i = 0 To steps.Length - 1
		c.AddView(kit.CreateIcon(Theme.IC_OK, Theme.RowAccent, 18dip), 28dip, 172dip + i * 32dip, 18dip, 18dip)
		c.AddView(kit.CreateLabel(steps(i), 14, Theme.TextMain, False, "CENTER", "LEFT"), 56dip, 167dip + i * 32dip, textWidth - 28dip, 28dip)
	Next

	Dim zoneLeft As Int = 24dip
	Dim zoneTop As Int = 280dip
	Dim zoneWidth As Int = Width - 48dip
	Dim zoneHeight As Int = 180dip
	If wide Then
		zoneLeft = Width * 0.5 + 8dip
		zoneTop = 24dip
		zoneWidth = Width * 0.5 - 32dip
		zoneHeight = total - 48dip
	End If
	Dim zone As B4XView = kit.CreateDropZone(page, "Choose_File", "any")
	c.AddView(zone, zoneLeft, zoneTop, zoneWidth, zoneHeight)
	Dim y As Int = (zoneHeight - 164dip) / 2
	Dim formats() As String = Array As String("PPTX", "DOCX", "HTML", "XLSX")
	For i = 0 To 3
		zone.AddView(kit.CreateFormatIcon(formats(i), 38dip), zoneWidth / 2 - 97dip + i * 52dip, y, 38dip, 38dip)
	Next
	Dim title As String = Lang.T("Choose your files")
	#If B4J
	title = Lang.T("Drop your files here")
	#End If
	zone.AddView(kit.CreateLabel(title, 16, Theme.TextMain, True, "CENTER", "CENTER"), 10dip, y + 50dip, zoneWidth - 20dip, 26dip)
	zone.AddView(kit.CreateLabel(Lang.T("PowerPoint, Word or HTML, and the Excel list"), 13, Theme.TextMuted, False, "CENTER", "CENTER"), 10dip, y + 76dip, zoneWidth - 20dip, 24dip)
	'It looks like a button, but the whole area is clickable
	Dim fake As B4XView = kit.CreateCard(Theme.PRIMARY, Theme.PRIMARY, 8dip)
	fake.AddView(kit.CreateLabel(Lang.T("Choose files"), 14, Theme.WHITE, True, "CENTER", "CENTER"), 0, 0, 168dip, 44dip)
	zone.AddView(fake, (zoneWidth - 168dip) / 2, y + 116dip, 168dip, 44dip)
	Return total
End Sub
