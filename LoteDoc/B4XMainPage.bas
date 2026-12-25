B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
#Region Shared Files
#CustomBuildAction: folders ready, %WINDIR%\System32\Robocopy.exe,"..\..\Shared Files" "..\Files"
'Ctrl + click to sync files: ide://run?file=%WINDIR%\System32\Robocopy.exe&args=..\..\Shared+Files&args=..\Files&FilesSync=True
#End Region

#Macro: Title, Export B4XPages, ide://run?File=%B4X%\Zipper.jar&Args=%PROJECT_NAME%.zip

'App frame: title bar, side menu and the current section.
'On narrow screens (phones) the menu is hidden and opens with the button in the title bar.
Sub Class_Globals
	Private Root As B4XView
	Private xui As XUI
	Private kit As UIKit
	#If B4J
	Private Window As DesktopWindow
	Private pnlWindowButtons As B4XView
	#End If
	Private cards As TemplateCards
	Private SectionHome As SecHome
	Private SectionBatch As SecBatch
	Private SectionTemplates As SecTemplates
	Private SectionEditor As SecEditor
	Private SectionHistory As SecHistory
	Private SectionSettings As SecSettings
	Private SectionAbout As SecAbout
	Private SectionDocuments As SecDocuments
	Private SectionTrash As SecTrash
	Private SectionDrafts As SecDrafts
	Private Printer As PrintJob
	Private Lists As DeliveryList
	Private Pin As PinLock
	Private Locked As Boolean
	Private pnlLock As B4XView
	Private ThumbPlaces As Map
	Private ThumbAsked As Map
	Private pdf As PdfTools
	#If B4J
	Private Backup As BackupTool
	#Else
	Private Phone1 As PhoneTools
	Private PickKind As String
	#End If
	Private mEngine As Engine
	Private mBatch As Batch
	Private pnlContent As B4XView
	Private pnlTitle As B4XView
	Private pnlTitleLine As B4XView
	Private pnlMenuButton As B4XView
	Private pnlShade As B4XView
	Private pnlSide As B4XView
	Private pnlToast As B4XView
	Private pnlDrop As B4XView
	Private pnlDialogShade As B4XView
	Private pnlDialog As B4XView
	Private lblToast As B4XView
	Private Sections As List
	Private CurrentSection As String = "home"
	Private Compact As Boolean
	Private MenuOpen As Boolean
	Private ToastNumber As Int
	Private Const SIDE_WIDTH As Int = 224dip
	Private Const TITLE_HEIGHT As Int = 48dip
	Private Const CONTENT_TOP As Int = 20dip
End Sub

Public Sub Initialize
'	B4XPages.GetManager.LogEvents = True
End Sub

'This event will be called once, before the page becomes visible.
Private Sub B4XPage_Created (Root1 As B4XView)
	Root = Root1
	B4XPages.SetTitle(Me, "LoteDoc")
	DateTime.DateFormat = "dd/MM/yyyy"
	DateTime.TimeFormat = "HH:mm"
	Database.Open
	Lang.SetLanguage(Database.GetSetting("language", "pt"))
	Theme.Apply(Database.GetSetting("theme", "light") = "dark")
	TemplateLibrary.InstallIncluded
	mEngine.Initialize
	mEngine.EmptyTemp(TemplateLibrary.TempFolder)
	kit.Initialize
	mBatch.Initialize
	cards.Initialize(kit, Me)
	SectionHistory.Initialize(kit, Me)
	SectionHome.Initialize(kit, Me, cards)
	SectionTrash.Initialize(kit, Me)
	SectionDrafts.Initialize(kit, Me)
	Printer.Initialize(kit, Me)
	Lists.Initialize(kit, Me)
	Pin.Initialize(kit, Me)
	Locked = Pin.IsSet
	ThumbPlaces.Initialize
	ThumbAsked.Initialize
	pdf.Initialize(Me)
	#If B4J
	Backup.Initialize(Me)
	#Else
	Phone1.Initialize(Me)
	kit.SetOwner(Me)
	#End If
	SectionDocuments.Initialize(kit, Me)
	SectionTemplates.Initialize(kit, Me, cards)
	SectionBatch.Initialize(kit, Me, mBatch, SectionDocuments, SectionTemplates, cards)
	SectionEditor.Initialize(kit, Me, cards)
	SectionSettings.Initialize(kit, Me)
	SectionAbout.Initialize(kit, Me)
	#If B4J
	Window.Initialize(B4XPages.GetNativeParent(Me), Me)
	#End If
	CreateFrame
End Sub

Private Sub B4XPage_Resize (Width As Int, Height As Int)
	If pnlSide.IsInitialized = False Then Return
	Arrange(Width, Height)
End Sub

#Region Frame
'Also used after changing the theme or the language, to redo everything.
Private Sub CreateFrame
	Root.RemoveAllViews
	Root.Color = Theme.Background
	#If B4A
	Phone1.SetBars(Theme.SideBack, Theme.Dark)
	#End If
	kit.SetRoot(Root)
	pnlContent = kit.CreatePanel(Theme.CLEAR)
	Root.AddView(pnlContent, 0, 0, 100dip, 100dip)
	#If B4A
	'So it can take the focus; otherwise Android gives it to the first field of the screen
	Dim native As JavaObject = pnlContent
	native.RunMethod("setFocusableInTouchMode", Array(True))
	native.RunMethod("setDefaultFocusHighlightEnabled", Array(False))
	#End If

	pnlToast = kit.CreateCard(Theme.TOAST, Theme.TOAST, 12dip)
	lblToast = kit.CreateLabel("", 14, Theme.WHITE, False, "CENTER", "LEFT")
	pnlToast.AddView(lblToast, 18dip, 0, 200dip, 50dip)
	Root.AddView(pnlToast, 0, 0, 100dip, 50dip)
	pnlToast.Visible = False

	pnlShade = kit.CreateClickable(Me, "Close_Side", "", Theme.SHADE, Theme.SHADE, Theme.CLEAR, 0)
	Root.AddView(pnlShade, 0, 0, 100dip, 100dip)
	CreateSide
	CreateTitle
	#If B4J
	Window.MakeDraggable(pnlTitle)
	#End If
	CloseDialog

	pnlDrop = kit.CreatePanel(0xF2DE3A1F)
	Root.AddView(pnlDrop, 0, 0, 100dip, 100dip)
	pnlDrop.Visible = False
	pnlLock = kit.CreatePanel(Theme.Background)
	Root.AddView(pnlLock, 0, TITLE_HEIGHT, 100dip, 100dip)
	pnlLock.Visible = False
	Arrange(Root.Width, Root.Height)
End Sub

Private Sub CreateTitle
	pnlTitle = kit.CreatePanel(Theme.SideBack)
	Root.AddView(pnlTitle, 0, 0, 100dip, TITLE_HEIGHT)
	pnlTitleLine = kit.CreatePanel(Theme.Line)
	pnlTitle.AddView(pnlTitleLine, 0, TITLE_HEIGHT - 1dip, 100dip, 1dip)
	pnlMenuButton = kit.CreateIconButton(Me, "Open_Side", "", Theme.IC_MENU, Theme.RowText, Theme.SurfaceHover, 40dip, 36dip)
	pnlTitle.AddView(pnlMenuButton, 8dip, 6dip, 40dip, 36dip)
	pnlTitle.AddView(kit.CreateImage("lotedoc.png", 26dip), 54dip, 11dip, 26dip, 26dip)
	pnlTitle.AddView(kit.CreateLabel("LoteDoc", 15, Theme.TextMain, True, "CENTER", "LEFT"), 90dip, 0, 120dip, TITLE_HEIGHT)
	#If B4J
	pnlWindowButtons = kit.CreatePanel(Theme.CLEAR)
	Root.AddView(pnlWindowButtons, 0, 0, 132dip, 36dip)
	pnlWindowButtons.AddView(kit.Tip(kit.CreateIconButton(Me, "Window_Button", "minimize", Theme.IC_MINIMIZE, Theme.RowText, Theme.SurfaceHover, 40dip, 36dip), Lang.T("Minimize")), 0, 0, 40dip, 36dip)
	pnlWindowButtons.AddView(kit.Tip(kit.CreateIconButton(Me, "Window_Button", "maximize", Theme.IC_SQUARE, Theme.RowText, Theme.SurfaceHover, 40dip, 36dip), Lang.T("Maximize")), 44dip, 0, 40dip, 36dip)
	pnlWindowButtons.AddView(kit.Tip(kit.CreateIconButton(Me, "Window_Button", "close", Theme.IC_CLOSE, Theme.RowText, Theme.AccentSoftHover, 40dip, 36dip), Lang.T("Close")), 88dip, 0, 40dip, 36dip)
	#End If
End Sub

Private Sub CreateSide
	pnlSide = xui.CreatePanel("Side")
	pnlSide.Color = Theme.SideBack
	Root.AddView(pnlSide, 0, 0, SIDE_WIDTH, 100dip)
	pnlSide.AddView(kit.CreateButton(Me, "New_Batch", "", Lang.T("New batch"), Theme.IC_PLUS, "primary", SIDE_WIDTH - 24dip, 46dip), 12dip, 20dip, SIDE_WIDTH - 24dip, 46dip)

	Sections.Initialize
	AddSection("home", Lang.T("Home"), Theme.IC_HOME)
	AddSection("batch", Lang.T("Current batch"), Theme.IC_BATCH)
	AddSection("templates", Lang.T("Templates"), Theme.IC_TEMPLATES)
	AddSection("drafts", Lang.T("Drafts"), Theme.IC_DRAFTS)
	AddSection("history", Lang.T("History"), Theme.IC_HISTORY)
	AddSection("trash", Lang.T("Recycle bin"), Theme.IC_TRASH)
	AddSection("settings", Lang.T("Settings"), Theme.IC_SETTINGS)
	AddSection("about", Lang.T("About"), Theme.IC_ABOUT)
End Sub

Private Sub AddSection (Key As String, Title As String, Icon As Int)
	Dim width As Int = SIDE_WIDTH - 24dip
	Dim p As B4XView = kit.CreateClickable(Me, "Go_Section", Key, Theme.SideBack, Theme.SurfaceHover, Theme.CLEAR, 8dip)
	pnlSide.AddView(p, 12dip, 86dip + Sections.Size * 48dip, width, 44dip)
	Dim normal As B4XView = kit.CreateIcon(Icon, Theme.RowText, 20dip)
	Dim active As B4XView = kit.CreateIcon(Icon, Theme.RowAccent, 20dip)
	Dim caption As B4XView = kit.CreateLabel(Title, 14, Theme.TextMain, False, "CENTER", "LEFT")
	Dim total As B4XView = kit.CreateLabel("", 12, Theme.TextMuted, True, "CENTER", "RIGHT")
	Dim mark As B4XView = kit.CreateCard(Theme.PRIMARY, Theme.PRIMARY, 2dip)
	p.AddView(normal, 14dip, 12dip, 20dip, 20dip)
	p.AddView(active, 14dip, 12dip, 20dip, 20dip)
	p.AddView(caption, 46dip, 0, width - 96dip, 44dip)
	p.AddView(total, width - 54dip, 0, 38dip, 44dip)
	p.AddView(mark, width - 4dip, 10dip, 4dip, 24dip)
	Dim m As Map
	m.Initialize
	m.Put("key", Key)
	m.Put("panel", p)
	m.Put("normal", normal)
	m.Put("active", active)
	m.Put("label", caption)
	m.Put("total", total)
	m.Put("mark", mark)
	Sections.Add(m)
End Sub

Private Sub Arrange (Width As Int, Height As Int)
	Compact = (Width < 720dip)
	If Compact = False Then MenuOpen = False
	ShowSide(MenuOpen)
	Dim left As Int = SIDE_WIDTH + 1dip
	If Compact Then left = 0
	Dim contentWidth As Int = Width - left
	pnlTitle.SetLayoutAnimated(0, 0, 0, Width, TITLE_HEIGHT)
	pnlTitleLine.SetLayoutAnimated(0, 0, TITLE_HEIGHT - 1dip, Width, 1dip)
	pnlMenuButton.Visible = Compact
	Dim logoLeft As Int = 20dip
	If Compact Then logoLeft = 54dip
	pnlTitle.GetView(2).SetLayoutAnimated(0, logoLeft, 11dip, 26dip, 26dip)
	pnlTitle.GetView(3).SetLayoutAnimated(0, logoLeft + 36dip, 0, 120dip, TITLE_HEIGHT - 1dip)
	pnlShade.SetLayoutAnimated(0, 0, TITLE_HEIGHT, Width, Height - TITLE_HEIGHT)
	pnlSide.SetLayoutAnimated(0, 0, TITLE_HEIGHT, SIDE_WIDTH, Height - TITLE_HEIGHT)
	pnlDrop.SetLayoutAnimated(0, 0, 0, Width, Height)
	PlaceDialog(Width, Height)
	pnlLock.SetLayoutAnimated(0, 0, TITLE_HEIGHT, Width, Height - TITLE_HEIGHT)
	kit.CloseMenu
	pnlContent.SetLayoutAnimated(0, left, TITLE_HEIGHT + CONTENT_TOP, contentWidth, Height - TITLE_HEIGHT - CONTENT_TOP)
	Dim toastWidth As Int = Min(520dip, contentWidth - 40dip)
	pnlToast.SetLayoutAnimated(0, left + (contentWidth - toastWidth) / 2, Height - 148dip, toastWidth, 50dip)
	lblToast.SetLayoutAnimated(0, 18dip, 0, toastWidth - 36dip, 50dip)
	#If B4J
	pnlWindowButtons.SetLayoutAnimated(0, Width - 136dip, 6dip, 132dip, 36dip)
	#End If
	Redraw
End Sub

Private Sub ShowSide (Visible As Boolean)
	MenuOpen = Visible
	pnlShade.Visible = (Compact And Visible)
	pnlSide.Visible = (Not(Compact) Or Visible)
End Sub

Public Sub UpdateSide
	Dim selected As String = CurrentSection
	If selected = "editor" Then selected = "templates"
	If selected = "documents" Then selected = "history"
	For i = 0 To Sections.Size - 1
		Dim m As Map = Sections.Get(i)
		Dim key As String = m.Get("key")
		Dim isActive As Boolean = (key = selected)
		Dim caption As B4XView = m.Get("label")
		If isActive Then
			kit.SetColors(m.Get("panel"), Theme.AccentSoft, Theme.AccentSoft, Theme.CLEAR)
			caption.TextColor = Theme.Accent
		Else
			kit.SetColors(m.Get("panel"), Theme.SideBack, Theme.SurfaceHover, Theme.CLEAR)
			caption.TextColor = Theme.TextMain
		End If
		Dim normal As B4XView = m.Get("normal")
		Dim active As B4XView = m.Get("active")
		Dim mark As B4XView = m.Get("mark")
		normal.Visible = Not(isActive)
		active.Visible = isActive
		mark.Visible = isActive
		Dim total As B4XView = m.Get("total")
		total.Text = TotalOf(key)
	Next
End Sub

Private Sub TotalOf (Key As String) As String
	Dim n As Int = 0
	Select Key
		Case "templates"
			n = Database.CountTemplates
		Case "drafts"
			n = Database.CountDrafts
		Case "history"
			n = Database.CountHistory
		Case "trash"
			n = Database.CountTrash
	End Select
	If n = 0 Then Return ""
	Return n
End Sub

'Narrow screen, such as a phone.
Public Sub IsCompact As Boolean
	Return Compact
End Sub

Public Sub ContentMargin As Int
	If Compact Then Return 16dip
	Return 28dip
End Sub

#Region Dialogs
Public Sub DialogWidth (Wanted As Int) As Int
	Return Min(Wanted, Root.Width - 32dip)
End Sub

Public Sub DialogHeight (Wanted As Int) As Int
	Return Min(Wanted, Root.Height - 64dip)
End Sub

'Opens an empty box over everything and returns it, to be filled in.
Public Sub OpenDialog (Width As Int, Height As Int) As B4XView
	CloseDialog
	pnlDialogShade = kit.CreateClickable(Me, "Ignore_Click", "", Theme.SHADE, Theme.SHADE, Theme.CLEAR, 0)
	Root.AddView(pnlDialogShade, 0, 0, Root.Width, Root.Height)
	pnlDialog = kit.CreateCard(Theme.Surface, Theme.Line, 16dip)
	Root.AddView(pnlDialog, (Root.Width - Width) / 2, (Root.Height - Height) / 2, Width, Height)
	pnlToast.BringToFront
	BlurBehind(True)
	Return pnlDialog
End Sub

'Keeps the dialog in the middle when the window changes size, or closes it if it no longer fits.
Private Sub PlaceDialog (Width As Int, Height As Int)
	If pnlDialog.IsInitialized = False Then Return
	If pnlDialog.Width > Width Or pnlDialog.Height > Height Then
		CloseDialog
		Return
	End If
	pnlDialogShade.SetLayoutAnimated(0, 0, 0, Width, Height)
	pnlDialog.SetLayoutAnimated(0, (Width - pnlDialog.Width) / 2, (Height - pnlDialog.Height) / 2, pnlDialog.Width, pnlDialog.Height)
End Sub

Public Sub CloseDialog
	If pnlDialog.IsInitialized = False Then Return
	pnlDialog.RemoveViewFromParent
	pnlDialogShade.RemoveViewFromParent
	Dim none As B4XView
	pnlDialog = none
	BlurBehind(False)
End Sub

Private Sub BlurBehind (Active As Boolean)
	#If B4J
	Dim views As List
	views.Initialize
	views.AddAll(Array(pnlContent, pnlSide, pnlTitle, pnlWindowButtons))
	Window.Blur(views, Active)
	#End If
End Sub

Private Sub Close_Dialog (Value As Object)
	CloseDialog
End Sub

Private Sub Ignore_Click (Value As Object)
End Sub

'Asks before something that cannot be undone. If the user agrees, calls Action of Target with Value.
Public Sub AskConfirm (Title As String, Text As String, YesText As String, Target As Object, Action As String, Value As Object)
	AskConfirmOption(Title, Text, YesText, "", False, Target, Action, Value)
End Sub

'With OptionText there is also a tick box, and Action receives (Value, ticked).
Public Sub AskConfirmOption (Title As String, Text As String, YesText As String, OptionText As String, Ticked As Boolean, Target As Object, Action As String, Value As Object)
	Dim w As Int = DialogWidth(440dip)
	Dim extra As Int = 0
	If OptionText <> "" Then extra = 44dip
	Dim box As B4XView = OpenDialog(w, 206dip + extra)
	box.AddView(kit.CreateIcon(Theme.IC_WARNING, Theme.RowAccent, 26dip), 24dip, 24dip, 26dip, 26dip)
	box.AddView(kit.CreateLabel(Title, 17, Theme.TextMain, True, "CENTER", "LEFT"), 62dip, 14dip, w - 84dip, 46dip)
	box.AddView(kit.CreateLabel(Text, 14, Theme.TextMuted, False, "TOP", "LEFT"), 24dip, 66dip, w - 48dip, 66dip)
	Dim choice As Map
	choice.Initialize
	choice.Put("target", Target)
	choice.Put("action", Action)
	choice.Put("value", Value)
	If OptionText <> "" Then
		choice.Put("ticked", Ticked)
		Dim option As B4XView = kit.CreateClickable(Me, "Toggle_Option", choice, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, 8dip)
		box.AddView(option, 18dip, 132dip, w - 36dip, 40dip)
		Dim mark As B4XView = kit.CreateIcon(Theme.IC_CHECKED, Theme.RowAccent, 20dip)
		option.AddView(mark, 6dip, 10dip, 20dip, 20dip)
		mark.Visible = Ticked
		Dim empty As B4XView = kit.CreateIcon(Theme.IC_SQUARE, Theme.ROW_GREY, 20dip)
		option.AddView(empty, 6dip, 10dip, 20dip, 20dip)
		empty.Visible = Not(Ticked)
		option.AddView(kit.CreateLabel(OptionText, 14, Theme.TextMain, False, "CENTER", "LEFT"), 36dip, 0, w - 80dip, 40dip)
		choice.Put("ticked_icon", mark)
		choice.Put("empty_icon", empty)
	End If
	box.AddView(kit.CreateButton(Me, "Close_Dialog", "", Lang.T("Cancel"), -1, "outline", 110dip, 42dip), w - 312dip, 146dip + extra, 110dip, 42dip)
	box.AddView(kit.CreateButton(Me, "Confirm_Yes", choice, YesText, -1, "primary", 172dip, 42dip), w - 194dip, 146dip + extra, 172dip, 42dip)
End Sub

'Without a browser there is no PDF. Windows brings Edge, so this is rare.
Public Sub AskEdge
	AskConfirm(Lang.T("PDF needs Microsoft Edge"), Lang.T("It is free and usually comes with Windows. Google Chrome also works. Install one of them, then try again."), Lang.T("Download"), Me, "Get_Edge", "")
End Sub

Private Sub Get_Edge (Value As Object)
	kit.OpenLink(Theme.EDGE_PAGE)
End Sub

Private Sub Confirm_Yes (Choice As Object)
	Dim m As Map = Choice
	CloseDialog
	If m.ContainsKey("ticked") Then
		CallSub3(m.Get("target"), m.Get("action"), m.Get("value"), m.Get("ticked"))
	Else
		CallSub2(m.Get("target"), m.Get("action"), m.Get("value"))
	End If
End Sub

Private Sub Toggle_Option (Choice As Object)
	Dim m As Map = Choice
	Dim on As Boolean = m.Get("ticked")
	m.Put("ticked", Not(on))
	Dim ticked As B4XView = m.Get("ticked_icon")
	Dim empty As B4XView = m.Get("empty_icon")
	ticked.Visible = Not(on)
	empty.Visible = on
End Sub
#End Region

'Message that stays until the next one, for work in progress.
Public Sub ShowBusy (Text As String)
	lblToast.Text = Text
	pnlToast.Visible = True
	pnlToast.BringToFront
	ToastNumber = ToastNumber + 1
End Sub

Public Sub HideToast
	pnlToast.Visible = False
End Sub

'Short message at the bottom of the window, which goes away by itself.
Public Sub ShowToast (Text As String)
	lblToast.Text = Text
	pnlToast.Visible = True
	pnlToast.BringToFront
	ToastNumber = ToastNumber + 1
	Dim mine As Int = ToastNumber
	Dim duration As Int = 3500
	If Text.Length > 60 Then duration = 7000
	Sleep(duration)
	If mine = ToastNumber Then pnlToast.Visible = False
End Sub
#End Region

#Region Sections
Public Sub Redraw
	UpdateSide
	kit.CloseMenu
	ThumbPlaces.Clear
	pnlContent.RemoveAllViews
	If Locked Then
		'Nothing is drawn behind, so nothing can be reached with the keyboard
		pnlSide.Visible = False
		pnlLock.Visible = True
		Pin.DrawLock(pnlLock)
		Return
	End If
	Dim w As Int = pnlContent.Width
	Dim h As Int = pnlContent.Height
	Select CurrentSection
		Case "home"
			SectionHome.Show(pnlContent, w, h)
		Case "batch"
			SectionBatch.Show(pnlContent, w, h)
		Case "templates"
			pdf.Warm(TemplateLibrary.CacheFolder)
			SectionTemplates.Show(pnlContent, w, h)
		Case "editor"
			SectionEditor.Show(pnlContent, w, h)
		Case "history"
			SectionHistory.Show(pnlContent, w, h)
		Case "settings"
			SectionSettings.Show(pnlContent, w, h)
		Case "about"
			SectionAbout.Show(pnlContent, w, h)
		Case "trash"
			SectionTrash.Show(pnlContent, w, h)
		Case "drafts"
			SectionDrafts.Show(pnlContent, w, h)
		Case "documents"
			SectionDocuments.Show(pnlContent, w, h)
	End Select
	'So no field starts selected
	pnlContent.RequestFocus
End Sub

'Called by PinLock after the right PIN.
Public Sub Unlock
	Locked = False
	pnlLock.RemoveAllViews
	pnlLock.Visible = False
	CurrentSection = "home"
	Arrange(Root.Width, Root.Height)
End Sub

Public Sub CreateSecretField As B4XView
	Dim x As B4XView
	#If B4J
	x = Window.CreateSecretField
	#Else
	Dim field As EditText
	field.Initialize("Secret")
	field.SingleLine = True
	field.PasswordMode = True
	x = field
	#End If
	x.Font = xui.CreateDefaultFont(16)
	x.TextColor = Theme.TextMain
	x.SetColorAndBorder(Theme.SurfaceSoft, 1dip, Theme.Line, 8dip)
	#If B4A
	kit.PadField(x, 12dip)
	#End If
	Return x
End Sub

Private Sub Secret_Enter (Value As Object)
	Pin.Enter_Pressed
End Sub

#If B4A
Private Sub Secret_EnterPressed
	Pin.Enter_Pressed
End Sub
#End If

Public Sub HasPin As Boolean
	Return Pin.IsSet
End Sub

Private Sub Ask_Pin (Mode As Object)
	Pin.Ask(Mode)
End Sub

Public Sub IsShowing (Key As String) As Boolean
	Return CurrentSection = Key
End Sub

'Documents of a batch in the history.
Public Sub OpenDocuments (Id As Int)
	Dim savedAt As String = Database.GetBatch(Id).Get("folder")
	Dim paths As List = DocumentStore.PathsOf(Id, savedAt)
	If paths.Size > 0 Then
		SectionDocuments.SetDocuments(savedAt, paths)
		OpenSection("documents")
	Else
		ShowToast(Lang.T("The files are no longer in the folder."))
	End If
End Sub

Public Sub MakeDeliveryList (BatchId As Int, SavedAt As String)
	If BatchId = 0 Then
		ShowToast(Lang.T("This batch has no list of people."))
	Else
		Lists.Create(BatchId, SavedAt)
	End If
End Sub

Public Sub SharePaths (Paths As List)
	#If B4A
	If Paths.Size = 0 Then
		ShowToast(Lang.T("The files are no longer in the folder."))
		Return
	End If
	Phone1.Share(Paths)
	#End If
End Sub

Public Sub DownloadPaths (Paths As List)
	#If B4A
	Phone1.Download(Paths)
	#End If
End Sub

Public Sub PrintPaths (Paths As List)
	Printer.Start(Paths)
End Sub

'Adds the picture of a template. If it does not exist yet, shows the icon while it is made.
Public Sub TemplatePicture (Parent As B4XView, Template As Map, Width As Int, Height As Int)
	Dim gap As Int = Min(14dip, Height / 10)
	Dim included As Int = Template.Get("included")
	Dim picture As String = TemplateLibrary.ThumbnailName(Template)
	If included = 1 And TemplateLibrary.WasEdited(Template) = False Then
		Dim fileName As String = Template.Get("file_name")
		kit.AddPicture(Parent, "thumb_" & fileName.SubString2(0, fileName.LastIndexOf(".")) & ".png", File.DirAssets, gap, gap, Width - 2 * gap, Height - 2 * gap)
	Else If File.Exists(TemplateLibrary.CacheFolder, picture) Then
		kit.AddPicture(Parent, picture, TemplateLibrary.CacheFolder, gap, gap, Width - 2 * gap, Height - 2 * gap)
	Else
		Dim side As Int = Min(64dip, Height - 2 * gap)
		Parent.AddView(kit.CreateFormatIcon(Template.Get("format"), side), (Width - side) / 2, (Height - side) / 2, side, side)
		RequestPicture(Parent, Template, Width, Height)
	End If
End Sub

Private Sub RequestPicture (Parent As B4XView, Template As Map, Width As Int, Height As Int)
	Dim id As Int = Template.Get("id")
	Dim place As Map
	place.Initialize
	place.Put("parent", Parent)
	place.Put("width", Width)
	place.Put("height", Height)
	ThumbPlaces.Put(id, place)
	Dim picture As String = TemplateLibrary.ThumbnailName(Template)
	If ThumbAsked.ContainsKey(picture) Then Return
	ThumbAsked.Put(picture, True)
	pdf.Thumbnail(id, File.Combine(TemplateLibrary.TemplatesFolder, Template.Get("file_name")), Template.Get("format"), File.Combine(TemplateLibrary.CacheFolder, TemplateLibrary.ThumbnailName(Template)), TemplateLibrary.CacheFolder)
End Sub

'Puts the picture where the icon was, without redrawing the page.
Private Sub Pdf_Thumbnail (Id As Int)
	If ThumbPlaces.ContainsKey(Id) = False Then Return
	Dim place As Map = ThumbPlaces.Get(Id)
	ThumbPlaces.Remove(Id)
	Dim template As Map = Database.GetTemplate(Id)
	If template.IsInitialized = False Then Return
	If File.Exists(TemplateLibrary.CacheFolder, TemplateLibrary.ThumbnailName(template)) = False Then Return
	Dim parent As B4XView = place.Get("parent")
	parent.RemoveAllViews
	TemplatePicture(parent, template, place.Get("width"), place.Get("height"))
End Sub

Private Sub Pdf_Progress (Done As Int)
End Sub

Private Sub Pdf_Finished (Done As Int)
End Sub

Private Sub Pdf_Joined (Path As String)
End Sub

Public Sub OpenSection (Key As String)
	If CurrentSection = "editor" And SectionEditor.HasChanges Then
		ShowSide(False)
		ShowToast(Lang.T("Save or cancel your changes first."))
		Return
	End If
	'The template may have been edited here or in another program
	If Key = "batch" And SectionBatch.IsGenerating = False Then mBatch.ReloadTemplate
	CurrentSection = Key
	ShowSide(False)
	Redraw
	If Key = "batch" And mBatch.ErrorText <> "" Then ShowToast(mBatch.ErrorText)
End Sub

Public Sub UseTemplate (Id As Int)
	If SectionBatch.IsGenerating Then Return
	CloseDialog
	SectionBatch.Restart
	mBatch.SetTemplate(Database.GetTemplate(Id))
	OpenSection("batch")
End Sub

Public Sub EditTemplate (Id As Int)
	If SectionEditor.Load(Id) Then
		OpenSection("editor")
	Else
		ShowToast(Lang.T("The template could not be read. Open it in its own program and save it again."))
	End If
End Sub

'Opens the template in PowerPoint, Word or the browser.
Public Sub OpenTemplate (Id As Int)
	Dim m As Map = Database.GetTemplate(Id)
	kit.OpenExternal(TemplateLibrary.TemplatesFolder, m.Get("file_name"))
	ShowToast(Lang.T("Opening. When you finish, save the file and LoteDoc uses the new version."))
End Sub

'Removes a deleted template from the current batch.
Public Sub ForgetTemplate (Id As Int)
	If mBatch.HasTemplate Then
		Dim current As Int = mBatch.Template.Get("id")
		If current = Id Then mBatch.RemoveTemplate
	End If
End Sub
#End Region

#Region Files
'Accepts any chosen or dropped file and decides what to do with it.
Private Sub ReceiveFile (Folder As String, FileName As String) As Boolean
	Dim format As String = TemplateLibrary.FormatOf(FileName)
	If format = "" Or format = "PDF" Or format = "ZIP" Or format = "PNG" Then Return False
	SectionBatch.Restart
	If format = "XLSX" Then
		mBatch.SetExcel(Folder, FileName)
	Else
		mBatch.SetTemplate(Database.GetTemplate(TemplateLibrary.ImportTemplate(Folder, FileName)))
	End If
	Return True
End Sub

#If B4J
Private Sub Drag_State (Inside As Boolean)
	If Locked Then Return
	pnlDrop.Visible = Inside
	If Inside = False Then Return
	pnlDrop.RemoveAllViews
	Dim top As Int = pnlDrop.Height / 2 - 70dip
	pnlDrop.AddView(kit.CreateIcon(Theme.IC_UPLOAD, Theme.ROW_WHITE, 48dip), pnlDrop.Width / 2 - 24dip, top, 48dip, 48dip)
	pnlDrop.AddView(kit.CreateLabel(Lang.T("Drop your files here"), 24, Theme.WHITE, True, "CENTER", "CENTER"), 0, top + 64dip, pnlDrop.Width, 40dip)
	pnlDrop.AddView(kit.CreateLabel(Lang.T("PowerPoint, Word or HTML, and the Excel list"), 15, Theme.WHITE, False, "CENTER", "CENTER"), 0, top + 106dip, pnlDrop.Width, 30dip)
End Sub

Private Sub Drag_Files (Paths As String)
	pnlDrop.Visible = False
	If Locked Or Backup.IsBusy Or SectionBatch.IsGenerating Then Return
	If CurrentSection = "editor" And SectionEditor.HasChanges Then
		ShowToast(Lang.T("Save or cancel your changes first."))
		Return
	End If
	Dim accepted As Int = 0
	Dim items() As String = Regex.Split(CRLF, Paths)
	For i = 0 To items.Length - 1
		If ReceiveFile(File.GetFileParent(items(i)), File.GetName(items(i))) Then
			accepted = accepted + 1
			If mBatch.ErrorText <> "" Then Exit
		End If
	Next
	Dim problem As String = mBatch.ErrorText
	If accepted > 0 Then CurrentSection = "batch"
	Redraw
	If problem <> "" Then
		ShowToast(problem)
	Else If accepted < items.Length Then
		ShowToast(Lang.T("Only PPTX, DOCX, HTML and XLSX files are accepted."))
	End If
End Sub

Private Sub Window_Button (Value As Object)
	Select Value
		Case "minimize"
			Window.Minimize
		Case "maximize"
			Window.ToggleMaximize
		Case "close"
			Ask_Close("")
	End Select
End Sub
#End If

#If B4J
'Always asks, and says what would be lost.
Private Sub Ask_Close (Value As Object)
	If Backup.IsBusy Then Return
	If Locked Then
		Window.CloseWindow
		Return
	End If
	AskToLeave(Lang.T("Close LoteDoc?"), Lang.T("Everything is saved."), Lang.T("Close"), "close")
End Sub

'The new version replaces this one, so LoteDoc has to close.
Public Sub AskInstall (Version As String)
	AskToLeave(Lang.F("Install version {1}?", Version), Lang.T("LoteDoc closes and opens again. Your batches and templates are kept."), Lang.T("Install"), "install")
End Sub

'Reason: close or install. Safe: text for when there is nothing to lose.
Private Sub AskToLeave (Title As String, Safe As String, YesText As String, Reason As String)
	If SectionBatch.IsGenerating Then
		AskConfirm(Title, Lang.T("The documents are still being generated and will be lost."), YesText, Me, "Close_Window", Reason)
	Else If CurrentSection = "editor" And SectionEditor.HasChanges Then
		AskConfirm(Title, Lang.T("The changes to the template were not saved."), YesText, Me, "Close_Window", Reason)
	Else If SectionBatch.HasWork Then
		AskConfirmOption(Title, Lang.T("The current batch is not finished."), YesText, Lang.T("Keep the current one in Drafts"), True, Me, "Leave_Batch", Reason)
	Else
		AskConfirm(Title, Safe, YesText, Me, "Close_Window", Reason)
	End If
End Sub

Private Sub Close_Window (Reason As Object)
	Dim wanted As String = Reason
	If wanted = "install" Then
		If SectionAbout.InstallNow = False Then
			ShowToast(Lang.T("The new version could not be opened. Download it from its page."))
			Return
		End If
	End If
	Window.CloseWindow
End Sub
#End If

Private Sub Choose_File (Kind As Object)
	ChooseFile(Kind)
End Sub

'Kind: any, template, excel or import (only adds the template to the library).
Public Sub ChooseFile (Kind As String)
	#If B4J
	If SectionBatch.IsGenerating Then Return
	Dim wanted As String = Kind
	Dim chooser As FileChooser
	chooser.Initialize
	Dim types As List
	types.Initialize
	Dim description As String = Lang.T("Templates (PowerPoint, Word and HTML)")
	If wanted = "excel" Then
		description = Lang.T("List of participants (Excel)")
	Else
		types.AddAll(Array As String("*.pptx", "*.docx", "*.html", "*.htm"))
	End If
	If wanted = "any" Then description = Lang.T("Templates and Excel list")
	If wanted = "any" Or wanted = "excel" Then types.Add("*.xlsx")
	chooser.Title = description
	chooser.SetExtensionFilter(description, types)
	Dim path As String = chooser.ShowOpen(B4XPages.GetNativeParent(Me))
	If path <> "" Then UseChosen(wanted, File.GetFileParent(path), File.GetName(path))
	#Else
	If SectionBatch.IsGenerating Then Return
	PickKind = Kind
	Phone1.Pick(TemplateLibrary.NewWorkFolder, PickKind)
	#End If
End Sub

Private Sub UseChosen (Wanted As String, Folder As String, FileName As String)
	If Wanted = "import" Then
		TemplateLibrary.ImportTemplate(Folder, FileName)
		Redraw
		ShowToast(Lang.T("Template added to the library."))
		Return
	End If
	ReceiveFile(Folder, FileName)
	Dim problem As String = mBatch.ErrorText
	CurrentSection = "batch"
	Redraw
	If problem <> "" Then ShowToast(problem)
End Sub

#If B4A
#Region Phone
Private Sub File_Picked (Folder As String, FileName As String)
	If FileName = "" Then Return
	Dim format As String = TemplateLibrary.FormatOf(FileName)
	Dim isTemplate As Boolean = (format = "PPTX" Or format = "DOCX" Or format = "HTML")
	Dim good As Boolean = (isTemplate Or format = "XLSX")
	If PickKind = "excel" Then good = (format = "XLSX")
	If PickKind = "import" Or PickKind = "template" Then good = isTemplate
	If good Then
		UseChosen(PickKind, Folder, FileName)
	Else If PickKind = "excel" Then
		ShowToast(Lang.T("Choose an Excel file (.xlsx)."))
	Else
		ShowToast(Lang.T("Only PPTX, DOCX, HTML and XLSX files are accepted."))
	End If
End Sub

Private Sub Files_Saved (Count As Int)
	If Count > 0 Then
		ShowToast(Lang.F("Saved in Downloads, in the LoteDoc folder: {1}.", Lang.Documents(Count)))
	Else
		ShowToast(Lang.T("The files could not be saved. Use Share instead."))
	End If
End Sub

Private Sub Open_File (Path As Object)
	If Phone1.Open(Path) = False Then ShowToast(Lang.T("There is no app on this phone for this kind of file."))
End Sub

Private Sub Copy_Text (Text As Object)
	Phone1.CopyText(Text)
End Sub

Public Sub PrintFile (Path As String)
	Phone1.PrintPdf(Path, "LoteDoc")
End Sub

'The Back button of the phone: closes what is open, then goes to Home, and only then leaves.
Private Sub B4XPage_CloseRequest As ResumableSub
	If kit.CloseMenu Then Return False
	If pnlDialog.IsInitialized Then
		CloseDialog
		Return False
	End If
	If MenuOpen Then
		ShowSide(False)
		Return False
	End If
	If Locked Or CurrentSection = "home" Then Return True
	If CurrentSection = "documents" Then
		OpenSection("history")
	Else
		OpenSection("home")
	End If
	Return False
End Sub
#End Region
#End If

#If B4J
Private Sub Choose_Folder (Value As Object)
	Dim chooser As DirectoryChooser
	chooser.Initialize
	chooser.Title = Lang.T("Folder")
	Dim path As String = chooser.Show(B4XPages.GetNativeParent(Me))
	If path = "" Then Return
	Database.SaveSetting("documents_folder", path)
	Redraw
End Sub

#Region Backup
Private Sub Ask_Backup (Value As Object)
	AskConfirmOption(Lang.T("Save a copy of your data"), Lang.T("One file with the templates, drafts, history and settings. Keep it on another disk or a flash drive."), Lang.T("Choose where"), Lang.T("Include the generated documents"), True, Me, "Save_Backup", "")
End Sub

Private Sub Save_Backup (Value As Object, WithDocuments As Boolean)
	Dim oldFormat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd"
	Dim name As String = "LoteDoc " & DateTime.Date(DateTime.Now) & ".zip"
	DateTime.DateFormat = oldFormat
	Dim chooser As FileChooser
	chooser.Initialize
	chooser.Title = Lang.T("Save a copy of your data")
	chooser.InitialFileName = name
	chooser.SetExtensionFilter("ZIP", Array As String("*.zip"))
	Dim path As String = chooser.ShowSave(B4XPages.GetNativeParent(Me))
	If path = "" Then Return
	If path.ToLowerCase.EndsWith(".zip") = False Then path = path & ".zip"
	Backup.Save(path, WithDocuments)
End Sub

Private Sub Choose_Backup (Value As Object)
	If SectionBatch.IsGenerating Then
		ShowToast(Lang.T("Wait until the documents are generated."))
		Return
	End If
	Dim chooser As FileChooser
	chooser.Initialize
	chooser.Title = Lang.T("Choose the copy to restore")
	chooser.SetExtensionFilter("ZIP", Array As String("*.zip"))
	Dim path As String = chooser.ShowOpen(B4XPages.GetNativeParent(Me))
	If path = "" Then Return
	AskConfirm(Lang.T("Restore this copy?"), Lang.F("{1} takes the place of the templates, drafts, history and settings that are here. What is here now is kept in the Data folder.", File.GetName(path)), Lang.T("Restore"), Me, "Restore_Backup", path)
End Sub

Private Sub Restore_Backup (Path As Object)
	Backup.Restore(Path)
End Sub

'Box without buttons, for work that cannot be interrupted.
Public Sub ShowWorking (Text As String)
	Dim w As Int = DialogWidth(380dip)
	Dim box As B4XView = OpenDialog(w, 110dip)
	box.AddView(kit.CreateIcon(Theme.IC_BACKUP, Theme.RowAccent, 26dip), 26dip, 42dip, 26dip, 26dip)
	box.AddView(kit.CreateLabel(Text, 15, Theme.TextMain, True, "CENTER", "LEFT"), 68dip, 0, w - 88dip, 110dip)
End Sub

'After restoring: everything starts again with the new data.
Public Sub DataReplaced
	CloseDialog
	Lang.SetLanguage(Database.GetSetting("language", "pt"))
	Theme.Apply(Database.GetSetting("theme", "light") = "dark")
	TemplateLibrary.InstallIncluded
	pdf.Initialize(Me)
	ThumbAsked.Initialize
	SectionBatch.Restart
	mBatch.Clear
	CurrentSection = "home"
	CreateFrame
End Sub
#End Region
#End If
#End Region

#Region Clicks
Private Sub Go_Section (Key As Object)
	OpenSection(Key)
End Sub

Private Sub Template_Menu (Id As Object)
	cards.OpenMenu(Id)
End Sub

Private Sub Use_Template (Id As Object)
	UseTemplate(Id)
End Sub

Private Sub New_Batch (Value As Object)
	If SectionBatch.IsGenerating Then
		OpenSection("batch")
	Else If SectionBatch.HasWork Then
		AskConfirmOption(Lang.T("Start a new batch?"), Lang.T("The current batch is not finished."), Lang.T("Start again"), Lang.T("Keep the current one in Drafts"), True, Me, "Leave_Batch", "new")
	Else
		Clear_Batch("")
	End If
End Sub

Public Sub IsGenerating As Boolean
	Return SectionBatch.IsGenerating
End Sub

'Opens a draft, asking first what to do with the current batch.
Public Sub OpenDraft (Id As Int)
	If SectionBatch.IsGenerating Or mBatch.DraftId = Id Then
		OpenSection("batch")
	Else If SectionBatch.HasWork Then
		AskConfirmOption(Lang.T("Open this draft?"), Lang.T("The current batch is not finished."), Lang.T("Open"), Lang.T("Keep the current one in Drafts"), True, Me, "Leave_Batch", Id)
	Else
		ShowDraft(Id)
	End If
End Sub

Private Sub ShowDraft (Id As Int)
	SectionBatch.OpenDraft(Id)
	Dim problem As String = mBatch.ErrorText
	OpenSection("batch")
	If problem <> "" Then ShowToast(problem)
End Sub

'Value: new, close, install, or the id of the draft to open.
Private Sub Leave_Batch (Value As Object, Save As Boolean)
	If Save Then
		If SectionBatch.SaveDraft = False Then
			ShowToast(Lang.T("The draft could not be saved."))
			Return
		End If
	End If
	Dim wanted As String = Value
	Select wanted
		Case "new"
			Clear_Batch("")
		Case "close", "install"
			#If B4J
			Close_Window(wanted)
			#End If
		Case Else
			ShowDraft(wanted)
	End Select
End Sub

'After deleting or renaming a draft that is open.
Public Sub DraftDeleted (Id As Int)
	If mBatch.DraftId = Id Then mBatch.ForgetDraft
End Sub

Public Sub DraftRenamed (Id As Int, Name As String)
	If mBatch.DraftId = Id Then mBatch.RenameDraft(Name)
End Sub

Private Sub Clear_Batch (Value As Object)
	SectionBatch.Restart
	mBatch.Clear
	OpenSection("batch")
End Sub

Private Sub Set_Language (Code As Object)
	Database.SaveSetting("language", Code)
	Lang.SetLanguage(Code)
	CreateFrame
End Sub

Private Sub Set_Theme (Name As Object)
	Database.SaveSetting("theme", Name)
	Theme.Apply("dark" = Name)
	CreateFrame
End Sub

Private Sub Set_Engine (Name As Object)
	Database.SaveSetting("pdf_engine", Name)
	pdf.Initialize(Me)
	Redraw
End Sub

Private Sub Open_Side (Value As Object)
	ShowSide(True)
End Sub

Private Sub Close_Side (Value As Object)
	ShowSide(False)
End Sub

'Stops a touch on the menu from reaching what is behind it.
#If B4A
Private Sub Side_Click
End Sub
#End If
#End Region
