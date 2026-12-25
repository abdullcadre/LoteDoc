B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Joins documents in one PDF and opens it, so the user picks the printer there. On the phone, Android asks for the printer.
'Before that, asks which documents, how many copies and how many pages in each sheet.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private pdf As PdfTools
	Private Busy As Boolean
	Private WorkFolder As String
	Private Prepared As List
	Private Waiting As Map
	Private Finished As Int
	Private Converted As Int
	Private Wanted As List
	Private Copies As Int = 1
	Private FirstText As String
	Private LastText As String
	Private pnlOptions As B4XView
	Private lblCopies As B4XView
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	Prepared.Initialize
	Wanted.Initialize
	Waiting.Initialize
	pdf.Initialize(Me)
End Sub

Public Sub Start (Paths As List)
	If Busy Then Return
	If Paths.Size = 0 Then
		page.ShowToast(Lang.T("The files are no longer in the folder."))
		Return
	End If
	Wanted.Clear
	Wanted.AddAll(Paths)
	Copies = 1
	FirstText = "1"
	LastText = Paths.Size
	Dim width As Int = page.DialogWidth(500dip)
	Dim height As Int = 262dip
	If Paths.Size > 1 Then height = 318dip
	pnlOptions = page.OpenDialog(width, height)
	DrawOptions
End Sub

Private Sub PerSheet As Int
	Return Database.GetSetting("print_per_sheet", "1")
End Sub

Private Sub DrawOptions
	pnlOptions.RemoveAllViews
	Dim width As Int = pnlOptions.Width
	Dim x As Int = 160dip
	Dim fieldWidth As Int = 76dip
	Dim gap As Int = 48dip
	If page.IsCompact Then
		x = 136dip
		fieldWidth = (width - x - 24dip - 40dip) / 2
		gap = 40dip
	End If
	Dim itemWidth As Int = (width - x - 32dip) / 3
	pnlOptions.AddView(kit.CreateLabel(Lang.F("Print {1}", Lang.Documents(Wanted.Size)), 18, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, 16dip, width - 48dip, 32dip)
	Dim y As Int = 66dip
	If Wanted.Size > 1 Then
		pnlOptions.AddView(kit.CreateLabel(Lang.T("From the document"), 14, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, y, x - 28dip, 40dip)
		pnlOptions.AddView(kit.CreateField(Me, "First_Changed", "", FirstText, False), x, y, fieldWidth, 40dip)
		pnlOptions.AddView(kit.CreateLabel(Lang.T("to"), 14, Theme.TextMuted, False, "CENTER", "CENTER"), x + fieldWidth, y, gap, 40dip)
		pnlOptions.AddView(kit.CreateField(Me, "Last_Changed", "", LastText, False), x + fieldWidth + gap, y, fieldWidth, 40dip)
		y = y + 56dip
	End If
	pnlOptions.AddView(kit.CreateLabel(Lang.T("Copies of each"), 14, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, y, x - 28dip, 40dip)
	pnlOptions.AddView(kit.CreateButton(Me, "Change_Copies", -1, "–", -1, "outline", 42dip, 40dip), x, y, 42dip, 40dip)
	lblCopies = kit.CreateLabel(Copies, 16, Theme.TextMain, True, "CENTER", "CENTER")
	pnlOptions.AddView(lblCopies, x + 46dip, y, 46dip, 40dip)
	pnlOptions.AddView(kit.CreateButton(Me, "Change_Copies", 1, "+", -1, "outline", 42dip, 40dip), x + 96dip, y, 42dip, 40dip)
	y = y + 56dip
	pnlOptions.AddView(kit.CreateLabel(Lang.T("Pages in each sheet"), 14, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, y, x - 28dip, 44dip)
	Dim layouts As List
	layouts.Initialize
	layouts.Add(Array As String("1", "1", Theme.IC_SQUARE))
	layouts.Add(Array As String("2", "2", Theme.IC_FILES))
	layouts.Add(Array As String("4", "4", Theme.IC_GRID))
	If page.IsCompact Then
		'No room for the pictures
		layouts.Clear
		For Each n As String In Array As String("1", "2", "4")
			layouts.Add(Array As String(n, n, "-1"))
		Next
	End If
	kit.AddSegments(pnlOptions, Me, "Set_Sheet", layouts, PerSheet, x, y, itemWidth, 44dip)
	Dim bottom As Int = pnlOptions.Height - 60dip
	pnlOptions.AddView(kit.CreateButton(page, "Close_Dialog", "", Lang.T("Cancel"), -1, "outline", 110dip, 42dip), width - 268dip, bottom, 110dip, 42dip)
	pnlOptions.AddView(kit.CreateButton(Me, "Accept", "", Lang.T("Print"), Theme.IC_PRINT, "primary", 126dip, 42dip), width - 150dip, bottom, 126dip, 42dip)
End Sub

Private Sub First_Changed (Value As Object, Text As String)
	FirstText = Text
End Sub

Private Sub Last_Changed (Value As Object, Text As String)
	LastText = Text
End Sub

Private Sub Change_Copies (Value As Object)
	Dim change As Int = Value
	Copies = Max(1, Min(20, Copies + change))
	lblCopies.Text = Copies
End Sub

Private Sub Set_Sheet (Value As Object)
	Database.SaveSetting("print_per_sheet", Value)
	DrawOptions
End Sub

Private Sub Accept (Value As Object)
	Dim first As Int = 0
	Dim last As Int = 0
	If IsNumber(FirstText.Trim) Then first = FirstText.Trim
	If IsNumber(LastText.Trim) Then last = LastText.Trim
	If first < 1 Or last > Wanted.Size Or first > last Then
		page.ShowToast(Lang.F("Choose documents from 1 to {1}.", Wanted.Size))
		Return
	End If
	page.CloseDialog
	Dim chosen As List
	chosen.Initialize
	For i = first - 1 To last - 1
		chosen.Add(Wanted.Get(i))
	Next
	Prepare(chosen)
End Sub

Private Sub Prepare (Paths As List)
	Prepared.Clear
	Waiting.Clear
	Finished = 0
	WorkFolder = TemplateLibrary.NewWorkFolder
	For i = 0 To Paths.Size - 1
		Dim path As String = Paths.Get(i)
		Dim format As String = TemplateLibrary.FormatOf(path)
		Dim plain As String = "f" & (100000 + i)
		If format = "PDF" Then
			File.Copy(path, "", WorkFolder, plain & ".pdf")
			Finished = Finished + 1
		Else
			If pdf.CanConvert(format) = False Then
				page.AskEdge
				Return
			End If
			Dim copyName As String = plain & "." & format.ToLowerCase
			File.Copy(path, "", WorkFolder, copyName)
			If format = "PNG" Then
				'A page with the picture, which is then printed like the others
				copyName = plain & ".html"
				pdf.WrapPicture(File.Combine(WorkFolder, plain & ".png"), File.Combine(WorkFolder, copyName))
				format = "HTML"
			End If
			If Waiting.ContainsKey(format) = False Then
				Dim group As List
				group.Initialize
				Waiting.Put(format, group)
			End If
			Dim files As List = Waiting.Get(format)
			files.Add(File.Combine(WorkFolder, copyName))
		End If
		Prepared.Add(File.Combine(WorkFolder, plain & ".pdf"))
	Next
	Busy = True
	Converted = Finished
	ShowProgress(0)
	NextFormat
End Sub

'Converts one format at a time and, at the end, joins everything.
Private Sub NextFormat
	Dim formats() As String = Array As String("PPTX", "DOCX", "HTML")
	For i = 0 To formats.Length - 1
		If Waiting.ContainsKey(formats(i)) Then
			Dim files As List = Waiting.Get(formats(i))
			Waiting.Remove(formats(i))
			pdf.Convert(files, formats(i), TemplateLibrary.CacheFolder)
			Return
		End If
	Next
	Dim found As List
	found.Initialize
	For i = 0 To Prepared.Size - 1
		If File.Exists(Prepared.Get(i), "") Then found.Add(Prepared.Get(i))
	Next
	Prepared = found
	If Prepared.Size = 0 Then
		Pdf_Joined("")
	Else
		pdf.JoinSheets(Prepared, File.Combine(WorkFolder, "print.pdf"), Copies, PerSheet)
	End If
End Sub

Private Sub ShowProgress (Done As Int)
	page.ShowBusy(Lang.F2("Preparing to print: {1} of {2}", Converted + Done, Prepared.Size))
End Sub

Private Sub Pdf_Progress (Done As Int)
	If Busy Then ShowProgress(Done)
End Sub

Private Sub Pdf_Finished (Done As Int)
	Converted = Converted + Done
	NextFormat
End Sub

Private Sub Pdf_Joined (Path As String)
	Busy = False
	If Path = "" Then
		page.ShowToast(Lang.T("The documents could not be prepared. Open the folder and print them from there."))
	Else
		#If B4J
		kit.OpenExternal(Path, "")
		page.ShowToast(Lang.F("{1} ready. Press Ctrl+P in the window that opened.", Lang.Documents(Prepared.Size)))
		#Else
		page.HideToast
		page.PrintFile(Path)
		#End If
	End If
End Sub

Private Sub Pdf_Thumbnail (Id As Int)
End Sub
