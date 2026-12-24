B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'List of generated documents: open one, print them all or open the folder.
'Used in the last step of a batch and from the history.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private mEngine As Engine
	#If B4J
	Private pdf As PdfTools
	#End If
	Private Title As String
	Private Location As String
	Private FilesFolder As String
	Private Names As List
	Private Busy As Boolean
	Private WorkFolder As String
	Private Prepared As List
	Private lblTitle As B4XView
	Private Const MAX_ROWS As Int = 500
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	mEngine.Initialize
	Names.Initialize
	Prepared.Initialize
	#If B4J
	pdf.Initialize(Me)
	#End If
End Sub

'SavedAt: folder or ZIP file. Folder: where the files can be opened.
Public Sub SetDocuments (Name As String, SavedAt As String, Folder As String, FileNames As List)
	Title = Name
	Location = SavedAt
	FilesFolder = Folder
	Names = FileNames
End Sub

'Loads a batch of the history. Returns False if the files are not there any more.
Public Sub LoadBatch (Id As Int, Name As String, SavedAt As String) As Boolean
	If File.Exists(SavedAt, "") = False Then Return False
	Dim folder As String = SavedAt
	Try
		If SavedAt.ToLowerCase.EndsWith(".zip") Then
			folder = TemplateLibrary.NewWorkFolder
			mEngine.Unzip(SavedAt, folder)
		End If
	Catch
		Log(LastException)
		Return False
	End Try
	Dim files As List = Database.ListFiles(Id)
	If files.Size = 0 Then files = File.ListFiles(folder)
	SetDocuments(Name, SavedAt, folder, files)
	Return True
End Sub

'Section opened from the history.
Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Host.AddView(kit.CreateButton(page, "Go_Section", "history", Lang.T("Back"), Theme.IC_BACK, "outline", 104dip, 40dip), margin, 0, 104dip, 40dip)
	Draw(Host, margin, 52dip, Width - 2 * margin, Height - 72dip)
End Sub

Public Sub Draw (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, Width, Height)
	Dim buttons As Int = 326dip
	lblTitle = kit.CreateLabel("", 16, Theme.TextMain, True, "BOTTOM", "LEFT")
	c.AddView(lblTitle, 18dip, 8dip, Width - buttons - 30dip, 28dip)
	c.AddView(kit.CreateLabel(Location, 12, Theme.TextMuted, False, "TOP", "LEFT"), 18dip, 38dip, Width - buttons - 30dip, 32dip)
	ShowTitle(Lang.F2("{1}: {2}", Title, Lang.Documents(Names.Size)))
	#If B4J
	Dim openText As String = Lang.T("Open folder")
	If Location.ToLowerCase.EndsWith(".zip") Then openText = Lang.T("Open ZIP")
	c.AddView(kit.CreateButton(Me, "Open_Location", "", openText, Theme.IC_FOLDER, "outline", 148dip, 42dip), Width - buttons, 15dip, 148dip, 42dip)
	c.AddView(kit.CreateButton(Me, "Print_All", "", Lang.T("Print all"), Theme.IC_PRINT, "primary", 156dip, 42dip), Width - 170dip, 15dip, 156dip, 42dip)
	#End If

	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim visible As Int = Min(MAX_ROWS, Names.Size)
	For i = 0 To visible - 1
		Dim name As String = Names.Get(i)
		Dim row As B4XView = kit.CreateClickable(Me, "Open_Document", name, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, 8dip)
		content.AddView(row, 8dip, i * 48dip, Width - 24dip, 46dip)
		row.AddView(kit.CreateFormatIcon(TemplateLibrary.FormatOf(name), 28dip), 10dip, 9dip, 28dip, 28dip)
		row.AddView(kit.CreateLabel(name, 14, Theme.TextMain, False, "CENTER", "LEFT"), 50dip, 0, Width - 190dip, 46dip)
		row.AddView(kit.CreateIcon(Theme.IC_VIEW, Theme.RowAccent, 18dip), Width - 120dip, 14dip, 18dip, 18dip)
		row.AddView(kit.CreateLabel(Lang.T("Open"), 13, Theme.Accent, True, "CENTER", "LEFT"), Width - 94dip, 0, 60dip, 46dip)
	Next
	Dim total As Int = visible * 48dip
	If Names.Size > visible Then
		content.AddView(kit.CreateLabel(Lang.F("and {1} more in the folder.", Names.Size - visible), 13, Theme.TextMuted, False, "CENTER", "LEFT"), 18dip, total, Width - 60dip, 36dip)
		total = total + 40dip
	End If
	c.AddView(kit.CreateScroll(content, Width - 4dip, total + 4dip), 2dip, 76dip, Width - 4dip, Height - 84dip)
End Sub

Private Sub ShowTitle (Text As String)
	If lblTitle.IsInitialized Then lblTitle.Text = Text
End Sub

Private Sub Open_Document (Name As Object)
	Dim fileName As String = Name
	If File.Exists(FilesFolder, fileName) Then
		kit.OpenExternal(FilesFolder, fileName)
	Else
		page.ShowToast(Lang.T("The file is no longer in the folder."))
	End If
End Sub

Private Sub Open_Location (Value As Object)
	kit.OpenExternal(Location, "")
End Sub

#If B4J
'Joins everything in one PDF and opens it, so the user picks the printer and the copies there.
Private Sub Print_All (Value As Object)
	If Busy Then Return
	Prepared.Clear
	WorkFolder = TemplateLibrary.NewWorkFolder
	Dim toConvert As List
	toConvert.Initialize
	Dim format As String = ""
	For i = 0 To Names.Size - 1
		Dim name As String = Names.Get(i)
		If File.Exists(FilesFolder, name) Then
			Dim plain As String = "f" & (100000 + i)
			Dim extension As String = name.SubString(name.LastIndexOf("."))
			File.Copy(FilesFolder, name, WorkFolder, plain & extension)
			Prepared.Add(File.Combine(WorkFolder, plain & ".pdf"))
			If extension.ToLowerCase <> ".pdf" Then
				toConvert.Add(File.Combine(WorkFolder, plain & extension))
				format = TemplateLibrary.FormatOf(name)
			End If
		End If
	Next
	If Prepared.Size = 0 Then
		page.ShowToast(Lang.T("The files are no longer in the folder."))
		Return
	End If
	If toConvert.Size > 0 And pdf.CanConvert(format) = False Then
		page.ShowToast(Lang.T("Printing needs LibreOffice or Microsoft Office on this computer."))
		Return
	End If
	Busy = True
	page.ShowToast(Lang.T("Preparing to print..."))
	If toConvert.Size > 0 Then
		pdf.Convert(toConvert, format, TemplateLibrary.TempFolder)
	Else
		Pdf_Finished(0)
	End If
End Sub

Private Sub Pdf_Progress (Done As Int)
	ShowTitle(Lang.F2("Preparing {1} of {2}", Done, Prepared.Size))
End Sub

Private Sub Pdf_Finished (Done As Int)
	Dim found As List
	found.Initialize
	For i = 0 To Prepared.Size - 1
		If File.Exists(Prepared.Get(i), "") Then found.Add(Prepared.Get(i))
	Next
	Prepared = found
	If Prepared.Size = 0 Then
		Pdf_Joined("")
	Else
		pdf.Join(Prepared, File.Combine(WorkFolder, "print.pdf"))
	End If
End Sub

Private Sub Pdf_Joined (Path As String)
	Busy = False
	ShowTitle(Lang.F2("{1}: {2}", Title, Lang.Documents(Names.Size)))
	If Path = "" Then
		page.ShowToast(Lang.T("The documents could not be prepared. Open the folder and print them from there."))
	Else
		kit.OpenExternal(Path, "")
		page.ShowToast(Lang.F("{1} ready. Press Ctrl+P in the window that opened.", Lang.Documents(Prepared.Size)))
	End If
End Sub
#End If
