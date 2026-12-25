B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Files of the batches already generated. A batch is saved in a folder, in a ZIP or in a single PDF.
Sub Process_Globals
	Private mEngine As Engine
	Private Unzipped As Map
End Sub

'Folder that contains the documents; for a ZIP or a PDF, the folder where that file is.
Public Sub FolderOf (SavedAt As String) As String
	If IsFile(SavedAt) Then Return TemplateLibrary.ParentOf(SavedAt)
	Return SavedAt
End Sub

Public Sub IsFile (SavedAt As String) As Boolean
	Dim lower As String = SavedAt.ToLowerCase
	Return lower.EndsWith(".zip") Or lower.EndsWith(".pdf")
End Sub

Public Sub Exists (SavedAt As String) As Boolean
	Return File.Exists(SavedAt, "")
End Sub

'Icon of a batch: how it was saved, or the format of its template.
Public Sub KindOf (SavedAt As String, TemplateFile As String) As String
	If IsFile(SavedAt) Then Return TemplateLibrary.FormatOf(SavedAt)
	Return TemplateLibrary.FormatOf(TemplateFile)
End Sub

'Full paths of the documents of a batch that still exist. A ZIP is unpacked in the Temp folder first.
Public Sub PathsOf (Id As Int, SavedAt As String) As List
	Dim result As List
	result.Initialize
	If Exists(SavedAt) = False Then Return result
	Dim folder As String = FolderOf(SavedAt)
	If SavedAt.ToLowerCase.EndsWith(".zip") Then
		If Unzipped.IsInitialized = False Then
			Unzipped.Initialize
			mEngine.Initialize
		End If
		If Unzipped.ContainsKey(SavedAt) = False Then
			Dim target As String = TemplateLibrary.NewWorkFolder
			mEngine.Unzip(SavedAt, target)
			Unzipped.Put(SavedAt, target)
		End If
		folder = Unzipped.Get(SavedAt)
	End If
	Dim names As List = Database.ListFiles(Id)
	'Batches made before 0.5.0 have no names in the database
	If names.Size = 0 And IsFile(SavedAt) = False Then names = File.ListFiles(folder)
	For i = 0 To names.Size - 1
		Dim name As String = names.Get(i)
		If File.Exists(folder, name) Then result.Add(File.Combine(folder, name))
		If name.EndsWith(".png") Then
			'Pictures have one file for each page
			Dim n As Int = 2
			Do While File.Exists(folder, PageName(name, n))
				result.Add(File.Combine(folder, PageName(name, n)))
				n = n + 1
			Loop
		End If
	Next
	Return result
End Sub

Private Sub PageName (Name As String, Number As Int) As String
	Return Name.SubString2(0, Name.LastIndexOf(".")) & "_p" & Number & ".png"
End Sub

'Where the delivery list of a batch is saved: with the documents, or beside the ZIP or the single PDF.
Public Sub ListPath (SavedAt As String) As String
	If IsFile(SavedAt) Then Return SavedAt.SubString2(0, SavedAt.LastIndexOf(".")) & " - Lista de entrega.pdf"
	Return File.Combine(SavedAt, "Lista de entrega.pdf")
End Sub

'Deletes the documents of a batch for good: only the files LoteDoc created, and the folder if it ends up empty.
Public Sub DeleteDocuments (Id As Int, SavedAt As String)
	If Exists(SavedAt) = False Then Return
	If File.Exists(ListPath(SavedAt), "") Then File.Delete(ListPath(SavedAt), "")
	If IsFile(SavedAt) Then
		File.Delete(SavedAt, "")
		Return
	End If
	Dim names As List = Database.ListFiles(Id)
	For i = 0 To names.Size - 1
		Dim name As String = names.Get(i)
		Dim base As String = name.SubString2(0, name.LastIndexOf("."))
		'With "PDF and PowerPoint" there are two files with the same name
		Dim endings() As String = Array As String(".pdf", ".pptx", ".docx", ".html", ".htm", ".png")
		For e = 0 To endings.Length - 1
			If File.Exists(SavedAt, base & endings(e)) Then File.Delete(SavedAt, base & endings(e))
		Next
		Dim n As Int = 2
		Do While File.Exists(SavedAt, base & "_p" & n & ".png")
			File.Delete(SavedAt, base & "_p" & n & ".png")
			n = n + 1
		Loop
	Next
	If names.Size > 0 Then
		Dim rest As List = File.ListFiles(SavedAt)
		If rest.Size = 0 Then File.Delete(SavedAt, "")
	End If
End Sub
