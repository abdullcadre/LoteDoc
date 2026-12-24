B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Joins documents in one PDF and opens it, so the user picks the printer and the copies there.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	#If B4J
	Private pdf As PdfTools
	#End If
	Private Busy As Boolean
	Private WorkFolder As String
	Private Prepared As List
	Private Waiting As Map
	Private Finished As Int
	Private Converted As Int
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	Prepared.Initialize
	Waiting.Initialize
	#If B4J
	pdf.Initialize(Me)
	#End If
End Sub

#If B4J
Public Sub Start (Paths As List)
	If Busy Then Return
	If Paths.Size = 0 Then
		page.ShowToast(Lang.T("The files are no longer in the folder."))
		Return
	End If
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
				page.ShowToast(Lang.T("Printing needs LibreOffice or Microsoft Office on this computer."))
				Return
			End If
			Dim copyName As String = plain & "." & format.ToLowerCase
			File.Copy(path, "", WorkFolder, copyName)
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
		pdf.Join(Prepared, File.Combine(WorkFolder, "print.pdf"))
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
		kit.OpenExternal(Path, "")
		page.ShowToast(Lang.F("{1} ready. Press Ctrl+P in the window that opened.", Lang.Documents(Prepared.Size)))
	End If
End Sub

Private Sub Pdf_Thumbnail (Id As Int)
End Sub
#End If
