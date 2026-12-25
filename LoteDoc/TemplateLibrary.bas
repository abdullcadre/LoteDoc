B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Template files: the nine included ones and those the user imports.
Sub Process_Globals
	Private Const INCLUDED_VERSION As String = "1"
End Sub

'On the first run, copies the included templates to the data folder.
Public Sub InstallIncluded
	If Database.GetSetting("included_templates", "0") = INCLUDED_VERSION Then Return
	Dim items As List
	items.Initialize
	items.Add(Array As String("cracha_participante.html", "Participant badge", "Badge"))
	items.Add(Array As String("certificado_formacao.html", "Training certificate", "Certificate"))
	items.Add(Array As String("convite_cerimonia.html", "Ceremony invitation", "Invitation"))
	items.Add(Array As String("comunicado.docx", "Notice", "Letter"))
	items.Add(Array As String("declaracao_presenca.docx", "Statement of attendance", "Statement"))
	items.Add(Array As String("carta_convite.docx", "Invitation letter", "Letter"))
	items.Add(Array As String("mencao_honrosa.pptx", "Honourable mention", "Certificate"))
	items.Add(Array As String("certificado_orador.pptx", "Speaker certificate", "Certificate"))
	items.Add(Array As String("certificado_participacao.pptx", "Certificate of participation", "Certificate"))
	For i = 0 To items.Size - 1
		Dim row() As String = items.Get(i)
		File.Copy(File.DirAssets, row(0), TemplatesFolder, row(0))
		Database.InsertTemplate(row(1), FormatOf(row(0)), row(2), row(0), File.Size(TemplatesFolder, row(0)))
	Next
	Database.SaveSetting("included_templates", INCLUDED_VERSION)
End Sub

Public Sub TemplatesFolder As String
	File.MakeDir(Database.DataFolder, "Templates")
	Return File.Combine(Database.DataFolder, "Templates")
End Sub

'Path to show to the user: Windows may give short names, such as ABDUL~1.CAD.
Public Sub FullPath (Path As String) As String
	#If B4J
	Try
		Dim f As JavaObject
		f.InitializeNewInstance("java.io.File", Array(Path))
		Return f.RunMethod("getCanonicalPath", Null)
	Catch
		Log(LastException)
	End Try
	#End If
	Return Path
End Sub

Public Sub DocumentsFolder As String
	Dim path As String = Database.GetSetting("documents_folder", "")
	#If B4J
	If path = "" And Database.IsStore Then
		'Windows deletes the folder of the app when it is uninstalled: the documents stay in the user's own folder
		Dim jo As JavaObject
		jo.InitializeStatic("javax.swing.filechooser.FileSystemView")
		path = jo.RunMethodJO("getFileSystemView", Null).RunMethodJO("getDefaultDirectory", Null).RunMethod("getPath", Null)
		File.MakeDir(path, "LoteDoc")
		path = File.Combine(path, "LoteDoc")
	End If
	#End If
	If path = "" Then
		File.MakeDir(Database.DataFolder, "Documents")
		path = File.Combine(Database.DataFolder, "Documents")
	End If
	Return path
End Sub

'Working files. Emptied every time the app starts.
Public Sub TempFolder As String
	File.MakeDir(Database.DataFolder, "Temp")
	Return File.Combine(Database.DataFolder, "Temp")
End Sub

'Pictures of the templates and converter profiles. Kept between sessions.
Public Sub CacheFolder As String
	File.MakeDir(Database.DataFolder, "Cache")
	Return File.Combine(Database.DataFolder, "Cache")
End Sub

'Picture of the current version of a template: changes name when the file changes.
Public Sub ThumbnailName (Template As Map) As String
	Dim fileName As String = Template.Get("file_name")
	Return "template_" & Template.Get("id") & "_" & File.LastModified(TemplatesFolder, fileName) & ".png"
End Sub

'New empty folder inside TempFolder.
Public Sub NewWorkFolder As String
	Dim name As String = "job_" & DateTime.Now
	Dim n As Int = 1
	Do While File.Exists(TempFolder, name)
		name = "job_" & DateTime.Now & "_" & n
		n = n + 1
	Loop
	File.MakeDir(TempFolder, name)
	Return File.Combine(TempFolder, name)
End Sub

'Last part of a path.
Public Sub NameOf (Path As String) As String
	Dim p As Int = Max(Path.LastIndexOf("/"), Path.LastIndexOf("\"))
	Return Path.SubString(p + 1)
End Sub

Public Sub ParentOf (Path As String) As String
	Dim p As Int = Max(0, Max(Path.LastIndexOf("/"), Path.LastIndexOf("\")))
	Return Path.SubString2(0, p)
End Sub

'PowerPoint, Word or HTML.
Public Sub ProgramName (Format As String) As String
	Dim result As String = "HTML"
	If Format = "PPTX" Then result = "PowerPoint"
	If Format = "DOCX" Then result = "Word"
	Return result
End Sub

'PPTX, DOCX, HTML, XLSX, or empty if the type is not supported.
Public Sub FormatOf (FileName As String) As String
	Dim result As String = ""
	Dim lower As String = FileName.ToLowerCase
	If lower.EndsWith(".pptx") Then
		result = "PPTX"
	Else If lower.EndsWith(".docx") Then
		result = "DOCX"
	Else If lower.EndsWith(".html") Or lower.EndsWith(".htm") Then
		result = "HTML"
	Else If lower.EndsWith(".xlsx") Then
		result = "XLSX"
	Else If lower.EndsWith(".pdf") Then
		result = "PDF"
	Else If lower.EndsWith(".zip") Then
		result = "ZIP"
	Else If lower.EndsWith(".png") Then
		result = "PNG"
	End If
	Return result
End Sub

'Included templates have a translated name; the others keep the user's.
Public Sub DisplayName (Template As Map) As String
	Dim included As Int = Template.Get("included")
	Dim name As String = Template.Get("name")
	If included = 1 Then name = Lang.T(name)
	Return name
End Sub

'An included template whose file no longer has its original size was edited.
Public Sub WasEdited (Template As Map) As Boolean
	Dim original As Long = Template.Get("original_size")
	If original = 0 Then Return False
	Dim fileName As String = Template.Get("file_name")
	Return File.Size(TemplatesFolder, fileName) <> original
End Sub

Public Sub RestoreOriginal (Template As Map)
	Dim fileName As String = Template.Get("file_name")
	File.Copy(File.DirAssets, fileName, TemplatesFolder, fileName)
End Sub

'Deletes the file of a template for good. Included templates are never deleted.
Public Sub DeleteFile (Template As Map)
	Dim included As Int = Template.Get("included")
	Dim fileName As String = Template.Get("file_name")
	If included = 0 And File.Exists(TemplatesFolder, fileName) Then File.Delete(TemplatesFolder, fileName)
End Sub

'Copies the file to the library and returns the id of the new template.
Public Sub ImportTemplate (Folder As String, FileName As String) As Int
	Dim target As String = CopyWithFreeName(Folder, FileName)
	Dim name As String = target.SubString2(0, target.LastIndexOf(".")).Replace("_", " ")
	Return Database.InsertTemplate(name, FormatOf(target), "My template", target, 0)
End Sub

Public Sub DuplicateTemplate (Template As Map) As Int
	Dim target As String = CopyWithFreeName(TemplatesFolder, Template.Get("file_name"))
	Return Database.InsertTemplate(Lang.F("{1} (copy)", DisplayName(Template)), Template.Get("format"), "My template", target, 0)
End Sub

Private Sub CopyWithFreeName (Folder As String, FileName As String) As String
	Dim dot As Int = FileName.LastIndexOf(".")
	Dim target As String = FileName
	Dim n As Int = 2
	Do While File.Exists(TemplatesFolder, target)
		target = FileName.SubString2(0, dot) & " (" & n & ")" & FileName.SubString(dot)
		n = n + 1
	Loop
	File.Copy(Folder, FileName, TemplatesFolder, target)
	Return target
End Sub

'Readable name of a placeholder. Unknown ones only lose the underscores.
Public Sub PlaceholderLabel (Name As String) As String
	Dim result As String = Name.Replace("_", " ")
	Select Name
		Case "nome"
			result = Lang.T("Name")
		Case "curso"
			result = Lang.T("Course")
		Case "evento"
			result = Lang.T("Event")
		Case "data"
			result = Lang.T("Date")
		Case "hora"
			result = Lang.T("Time")
		Case "local"
			result = Lang.T("Place")
		Case "carga_horaria"
			result = Lang.T("Hours")
		Case "assunto"
			result = Lang.T("Subject")
		Case "mensagem"
			result = Lang.T("Message")
		Case "numero"
			result = Lang.T("Number")
		Case "data_emissao"
			result = Lang.T("Issue date")
		Case "instituicao"
			result = Lang.T("Institution")
		Case "departamento"
			result = Lang.T("Department")
		Case "endereco"
			result = Lang.T("Address")
		Case "local_emissao"
			result = Lang.T("City")
		Case "responsavel"
			result = Lang.T("Signed by")
		Case "cargo"
			result = Lang.T("Position")
	End Select
	Return result
End Sub

'Registration numbers restart every year: 2026-001, 2026-002...
Private Sub NumberKey As String
	Return "next_number_" & DateTime.GetYear(DateTime.Now)
End Sub

Public Sub NextNumber As Int
	Return Database.GetSetting(NumberKey, "1")
End Sub

Public Sub SaveNextNumber (Number As Int)
	Database.SaveSetting(NumberKey, Number)
End Sub

Public Sub FormatNumber (Number As Int) As String
	Dim text As String = Number
	Do While text.Length < 3
		text = "0" & text
	Loop
	Return DateTime.GetYear(DateTime.Now) & "-" & text
End Sub
