B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'The batch being prepared: template, participants, placeholders and document generation.
Sub Class_Globals
	Private mEngine As Engine
	Public Template As Map
	Public ExcelFile As String
	Public Headings As List
	Public People As List
	Public Placeholders As List
	Public ErrorText As String
	Private Chosen As List
	Private Finished As List
	Private UsedNames As Map
	Private CurrentFolder As String
	Private CurrentNumber As Int
End Sub

Public Sub Initialize
	mEngine.Initialize
	Headings.Initialize
	People.Initialize
	Placeholders.Initialize
	Chosen.Initialize
End Sub

#Region Template and Excel
Public Sub Clear
	RemoveTemplate
	ErrorText = ""
	ExcelFile = ""
	Headings.Clear
	People.Clear
End Sub

Public Sub HasTemplate As Boolean
	Return Template.IsInitialized
End Sub

Public Sub SetTemplate (NewTemplate As Map)
	Template = NewTemplate
	ReloadTemplate
	SelectComplete
End Sub

'Reads the placeholders again; the template may have been edited in the meantime.
Public Sub ReloadTemplate
	ErrorText = ""
	If HasTemplate = False Then Return
	Placeholders.Clear
	Try
		Placeholders.AddAll(mEngine.ReadPlaceholders(TemplatePath, Template.Get("format")))
	Catch
		Log(LastException)
		RemoveTemplate
		ErrorText = Lang.T("The template could not be read. Open it in its own program and save it again.")
	End Try
End Sub

Public Sub RemoveTemplate
	Dim none As Map
	Template = none
	Placeholders.Clear
End Sub

Private Sub TemplatePath As String
	Return File.Combine(TemplateLibrary.TemplatesFolder, Template.Get("file_name"))
End Sub

Public Sub SetExcel (Folder As String, FileName As String)
	ErrorText = ""
	Dim rows As List
	rows.Initialize
	Try
		rows.AddAll(mEngine.ReadExcel(File.Combine(Folder, FileName)))
	Catch
		Log(LastException)
		ErrorText = Lang.T("The Excel file could not be read. Close it in Excel and check that it is an .xlsx without a password.")
		Return
	End Try
	If rows.Size < 2 Then
		ErrorText = Lang.T("The Excel file has no participants. The first row is for headings and the next ones for people.")
		Return
	End If
	ExcelFile = FileName
	Headings.Clear
	People.Clear
	Dim header() As String = rows.Get(0)
	Dim columnNames As List
	columnNames.Initialize
	For c = 0 To header.Length - 1
		Dim heading As String = mEngine.Normalize(header(c))
		If heading <> "" And Headings.IndexOf(heading) = -1 Then
			Headings.Add(heading)
			columnNames.Add(heading)
		Else
			columnNames.Add("")
		End If
	Next
	For i = 1 To rows.Size - 1
		Dim row() As String = rows.Get(i)
		Dim data As Map
		data.Initialize
		For c = 0 To row.Length - 1
			Dim name As String = columnNames.Get(c)
			If name <> "" Then data.Put(name, row(c))
		Next
		Dim person As Map
		person.Initialize
		person.Put("data", data)
		person.Put("selected", True)
		People.Add(person)
	Next
	SelectComplete
End Sub
#End Region

#Region Checks
'Where a placeholder comes from: excel, auto, or common (same value for everyone, typed in the batch).
Public Sub SourceOf (Placeholder As String) As String
	If Headings.IndexOf(Placeholder) >= 0 Then Return "excel"
	If Placeholder = "numero" Or Placeholder = "data_emissao" Then Return "auto"
	Return "common"
End Sub

'Common values are remembered for the next batch.
Public Sub CommonValue (Placeholder As String) As String
	Return Database.GetSetting("common_" & Placeholder, "")
End Sub

Public Sub SaveCommonValue (Placeholder As String, Value As String)
	Database.SaveSetting("common_" & Placeholder, Value.Trim)
End Sub

Private Sub SelectComplete
	For i = 0 To People.Size - 1
		Dim p As Map = People.Get(i)
		p.Put("selected", ProblemOf(i) = "")
	Next
End Sub

'Empty text if everything the template needs from Excel is filled in.
Public Sub ProblemOf (Index As Int) As String
	Dim p As Map = People.Get(Index)
	Dim data As Map = p.Get("data")
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		If SourceOf(name) = "excel" Then
			Dim value As String = data.GetDefault(name, "")
			If value = "" Then Return Lang.F("Missing: {1}", TemplateLibrary.PlaceholderLabel(name))
		End If
	Next
	Return ""
End Sub

Public Sub IsSelected (Index As Int) As Boolean
	Dim p As Map = People.Get(Index)
	Return p.Get("selected")
End Sub

Public Sub SelectPerson (Index As Int, Yes As Boolean)
	Dim p As Map = People.Get(Index)
	p.Put("selected", Yes)
End Sub

Public Sub CountSelected As Int
	Dim n As Int = 0
	For i = 0 To People.Size - 1
		If IsSelected(i) Then n = n + 1
	Next
	Return n
End Sub

'Explains why the batch cannot be generated yet. Empty text when it is ready.
Public Sub Obstacle As String
	If HasTemplate = False Then Return Lang.T("Choose a template.")
	If People.Size = 0 Then Return Lang.T("Choose the Excel file with the participants.")
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		If SourceOf(name) = "common" Then
			If CommonValue(name) = "" Then Return Lang.F("Fill in {1} above, or add that column to the Excel file.", TemplateLibrary.PlaceholderLabel(name))
		End If
	Next
	If CountSelected = 0 Then Return Lang.T("Tick at least one participant.")
	For i = 0 To People.Size - 1
		If IsSelected(i) And ProblemOf(i) <> "" Then Return Lang.T("Some ticked participants have missing data. Correct the Excel file or untick them.")
	Next
	Return ""
End Sub
#End Region

#Region Generation
Private Sub BatchName As String
	Dim name As String = ""
	If People.Size > 0 Then
		Dim p As Map = People.Get(0)
		Dim data As Map = p.Get("data")
		name = data.GetDefault("evento", "")
	End If
	If name = "" And Placeholders.IndexOf("evento") >= 0 Then name = CommonValue("evento")
	If name = "" Then name = TemplateLibrary.DisplayName(Template)
	Return name
End Sub

'Prepares the folder and the template. Then call GenerateOne for each position from 0 to TotalToGenerate - 1.
Public Sub StartGeneration
	ErrorText = ""
	Chosen.Clear
	Finished.Initialize
	UsedNames.Initialize
	For i = 0 To People.Size - 1
		If IsSelected(i) Then Chosen.Add(People.Get(i))
	Next
	Dim base As String = TemplateLibrary.DocumentsFolder
	Dim oldFormat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd HH.mm.ss"
	Dim name As String = mEngine.SafeFileName(BatchName).Replace("_", " ") & " " & DateTime.Date(DateTime.Now)
	DateTime.DateFormat = oldFormat
	File.MakeDir(base, name)
	CurrentFolder = File.Combine(base, name)
	CurrentNumber = TemplateLibrary.NextNumber
	mEngine.LoadTemplate(TemplatePath, Template.Get("format"))
End Sub

Public Sub TotalToGenerate As Int
	Return Chosen.Size
End Sub

Public Sub OutputFolder As String
	Return CurrentFolder
End Sub

Public Sub GenerateOne (Index As Int)
	Dim p As Map = Chosen.Get(Index)
	Dim data As Map = p.Get("data")
	Dim values As Map
	values.Initialize
	Dim number As String = ""
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		Select SourceOf(name)
			Case "excel"
				values.Put(name, data.Get(name))
			Case "common"
				values.Put(name, CommonValue(name))
			Case Else
				If name = "numero" Then
					number = TemplateLibrary.FormatNumber(CurrentNumber)
					CurrentNumber = CurrentNumber + 1
					values.Put(name, number)
				Else
					values.Put(name, mEngine.LongDate(DateTime.Now))
				End If
		End Select
	Next
	Dim templateFile As String = Template.Get("file_name")
	Dim extension As String = templateFile.SubString(templateFile.LastIndexOf("."))
	mEngine.Fill(values, File.Combine(CurrentFolder, DocumentName(data, Index) & extension))
	Dim done As Map
	done.Initialize
	done.Put("number", number)
	done.Put("data", mEngine.ToJson(values))
	Finished.Add(done)
End Sub

'Name_Course; if the batch already has one, adds _2, _3...
Private Sub DocumentName (Data As Map, Index As Int) As String
	Dim text As String = Data.GetDefault("nome", "")
	If text = "" Then text = Data.GetDefault(Headings.Get(0), "")
	Dim course As String = Data.GetDefault("curso", "")
	If course <> "" Then text = text & " " & course
	Dim base As String = mEngine.SafeFileName(text)
	If base = "" Then base = "document_" & (Index + 1)
	Dim name As String = base
	Dim n As Int = 2
	Do While UsedNames.ContainsKey(name.ToLowerCase)
		name = base & "_" & n
		n = n + 1
	Loop
	UsedNames.Put(name.ToLowerCase, True)
	Return name
End Sub

Public Sub FinishGeneration
	If Placeholders.IndexOf("numero") >= 0 And SourceOf("numero") = "auto" Then TemplateLibrary.SaveNextNumber(CurrentNumber)
	Database.InsertBatch(BatchName, Template.Get("id"), Template.Get("file_name"), CurrentFolder, Finished)
End Sub
#End Region
