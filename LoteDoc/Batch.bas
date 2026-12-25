B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'The batch being prepared: template, participants, where each field comes from, and the documents.
Sub Class_Globals
	Private mEngine As Engine
	Public Template As Map
	Public ExcelFile As String
	Public ExcelFolder As String
	Public Headings As List
	Public People As List
	Public Placeholders As List
	Public ErrorText As String
	'Draft this batch was saved in, or 0
	Public DraftId As Int
	Private DraftName As String
	Private DraftAutoName As String
	Private SavedState As String
	Private Titles As Map
	Private Sources As Map
	Private Chosen As List
	Private Results As List
	Private UsedNames As Map
	Private WorkFolder As String
	Private ResultPaths As List
	Private CurrentOutput As String
	Private CurrentNumber As Int
	Private mFormat As String
End Sub

Public Sub Initialize
	mEngine.Initialize
	Headings.Initialize
	People.Initialize
	Placeholders.Initialize
	Titles.Initialize
	Sources.Initialize
	Chosen.Initialize
	Results.Initialize
	ResultPaths.Initialize
End Sub

#Region Template and Excel
Public Sub Clear
	RemoveTemplate
	ErrorText = ""
	ForgetResults
	ExcelFile = ""
	Headings.Clear
	Titles.Clear
	People.Clear
	ForgetDraft
End Sub

Public Sub HasTemplate As Boolean
	Return Template.IsInitialized
End Sub

Public Sub TemplateFormat As String
	If HasTemplate = False Then Return ""
	Return Template.Get("format")
End Sub

Public Sub SetTemplate (NewTemplate As Map)
	ForgetResults
	Template = NewTemplate
	Sources.Clear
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
	FindSources
End Sub

Public Sub RemoveTemplate
	Dim none As Map
	Template = none
	Placeholders.Clear
	Sources.Clear
End Sub

Public Sub TemplatePath As String
	Return File.Combine(TemplateLibrary.TemplatesFolder, Template.Get("file_name"))
End Sub

Public Sub SetExcel (Folder As String, FileName As String)
	ErrorText = ""
	ForgetResults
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
	ExcelFolder = Folder
	Headings.Clear
	Titles.Clear
	People.Clear
	Sources.Clear
	Dim header() As String = rows.Get(0)
	Dim columnNames As List
	columnNames.Initialize
	For c = 0 To header.Length - 1
		Dim heading As String = mEngine.Normalize(header(c))
		If heading <> "" And Headings.IndexOf(heading) = -1 Then
			Headings.Add(heading)
			Titles.Put(heading, header(c))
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
		AddPerson(data)
	Next
	FindSources
	SelectComplete
End Sub

'Heading as written in the Excel file.
Public Sub TitleOf (Heading As String) As String
	Return Titles.GetDefault(Heading, Heading)
End Sub
#End Region

#Region Where each field comes from
'Fills in the source of the fields that do not have one yet.
Private Sub FindSources
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		If Sources.ContainsKey(name) = False Then Sources.Put(name, GuessSource(name))
	Next
End Sub

Private Sub GuessSource (Placeholder As String) As String
	If Headings.IndexOf(Placeholder) >= 0 Then Return "excel:" & Placeholder
	If Placeholder = "numero" Or Placeholder = "data_emissao" Then Return "auto"
	'"Nome completo" is good for {{nome}}
	For i = 0 To Headings.Size - 1
		Dim heading As String = Headings.Get(i)
		If heading.StartsWith(Placeholder & "_") And Placeholders.IndexOf(heading) = -1 Then Return "excel:" & heading
	Next
	Return "common"
End Sub

'Source: excel:heading, common (same value for everyone) or auto.
Public Sub SetSource (Placeholder As String, Source As String)
	Sources.Put(Placeholder, Source)
	SelectComplete
End Sub

'Returns excel, common or auto.
Public Sub SourceOf (Placeholder As String) As String
	Dim s As String = Sources.GetDefault(Placeholder, "common")
	If s.StartsWith("excel:") Then Return "excel"
	Return s
End Sub

'Excel heading used by a field; empty if it does not come from Excel.
Public Sub ColumnOf (Placeholder As String) As String
	Dim s As String = Sources.GetDefault(Placeholder, "common")
	If s.StartsWith("excel:") Then Return s.SubString(6)
	Return ""
End Sub

Public Sub UnusedHeadings As List
	Dim result As List
	result.Initialize
	For i = 0 To Headings.Size - 1
		Dim used As Boolean = False
		For j = 0 To Placeholders.Size - 1
			If ColumnOf(Placeholders.Get(j)) = Headings.Get(i) Then used = True
		Next
		If used = False Then result.Add(Headings.Get(i))
	Next
	Return result
End Sub

'Common values are remembered for the next batch.
Public Sub CommonValue (Placeholder As String) As String
	Return Database.GetSetting("common_" & Placeholder, "")
End Sub

Public Sub SaveCommonValue (Placeholder As String, Value As String)
	Database.SaveSetting("common_" & Placeholder, Value.Trim)
End Sub

'All the values of a person: Excel columns and template fields. Number is only used if the template asks for it.
Private Sub ValuesOf (Data As Map, Number As Int) As Map
	Dim values As Map
	values.Initialize
	For i = 0 To Headings.Size - 1
		values.Put(Headings.Get(i), Data.GetDefault(Headings.Get(i), ""))
	Next
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		Select SourceOf(name)
			Case "excel"
				values.Put(name, Data.GetDefault(ColumnOf(name), ""))
			Case "common"
				values.Put(name, CommonValue(name))
			Case Else
				If name = "numero" Then
					values.Put(name, TemplateLibrary.FormatNumber(Number))
				Else
					values.Put(name, mEngine.LongDate(DateTime.Now))
				End If
		End Select
	Next
	Return values
End Sub

'Value a field will have for the first participant.
Public Sub ExampleOf (Placeholder As String) As String
	If People.Size = 0 Then Return ""
	Return ValuesOf(PersonData(0), TemplateLibrary.NextNumber).GetDefault(Placeholder, "")
End Sub
#End Region

#Region Participants
Public Sub PersonData (Index As Int) As Map
	Dim p As Map = People.Get(Index)
	Return p.Get("data")
End Sub

Public Sub AddPerson (Data As Map)
	Dim person As Map
	person.Initialize
	person.Put("data", Data)
	person.Put("selected", True)
	People.Add(person)
End Sub

Public Sub SavePerson (Index As Int, Data As Map)
	Dim p As Map = People.Get(Index)
	p.Put("data", Data)
	p.Put("selected", ProblemOf(Index) = "")
End Sub

Public Sub RemovePerson (Index As Int)
	People.RemoveAt(Index)
End Sub

'Heading with the names of the people; empty if there is none.
Private Sub NameHeading As String
	Dim column As String = ColumnOf("nome")
	If column = "" And Headings.IndexOf("nome") >= 0 Then column = "nome"
	Return column
End Sub

'People whose name appears more than once, as a Map with their positions. Capitals and accents do not count.
Public Sub RepeatedPeople As Map
	Return FindRepeated(False, False)
End Sub

'Ticked people whose name is already in another ticked person above.
Public Sub RepeatedTicked As Map
	Return FindRepeated(True, True)
End Sub

Private Sub FindRepeated (OnlyTicked As Boolean, WithoutFirst As Boolean) As Map
	Dim result As Map
	result.Initialize
	Dim column As String = NameHeading
	If column = "" Then Return result
	Dim firsts As Map
	firsts.Initialize
	For i = 0 To People.Size - 1
		Dim name As String = mEngine.Normalize(PersonData(i).GetDefault(column, ""))
		If name <> "" And (OnlyTicked = False Or IsSelected(i)) Then
			If firsts.ContainsKey(name) Then
				If WithoutFirst = False Then result.Put(firsts.Get(name), True)
				result.Put("" & i, True)
			Else
				firsts.Put(name, "" & i)
			End If
		End If
	Next
	Return result
End Sub

Private Sub SelectComplete
	For i = 0 To People.Size - 1
		SelectPerson(i, ProblemOf(i) = "")
	Next
End Sub

'Empty text if everything the template needs from Excel is filled in.
Public Sub ProblemOf (Index As Int) As String
	Dim data As Map = PersonData(Index)
	For i = 0 To Placeholders.Size - 1
		Dim column As String = ColumnOf(Placeholders.Get(i))
		If column <> "" Then
			Dim value As String = data.GetDefault(column, "")
			If value = "" Then Return Lang.F("Missing: {1}", TitleOf(column))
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
#End Region

#Region Checks
'Explains why it is not possible to leave a step. Empty text when it is complete.
Public Sub ObstacleFiles As String
	If HasTemplate = False Then Return Lang.T("Choose a template.")
	If People.Size = 0 Then Return Lang.T("Choose the Excel file with the participants.")
	Return ""
End Sub

Public Sub ObstacleFields As String
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		If SourceOf(name) = "common" Then
			If CommonValue(name) = "" Then Return Lang.F("Fill in {1}, or choose its Excel column.", TemplateLibrary.PlaceholderLabel(name))
		End If
	Next
	Return ""
End Sub

Public Sub ObstaclePeople As String
	If CountSelected = 0 Then Return Lang.T("Tick at least one participant.")
	For i = 0 To People.Size - 1
		If IsSelected(i) And ProblemOf(i) <> "" Then Return Lang.T("Some ticked participants have missing data. Correct them or untick them.")
	Next
	Return ""
End Sub
#End Region

#Region File names
Public Sub NamePattern As String
	Return Database.GetSetting("name_pattern", "{{nome}}_{{curso}}")
End Sub

Public Sub ExampleName As String
	For i = 0 To People.Size - 1
		If IsSelected(i) Then Return SafeName(ValuesOf(PersonData(i), TemplateLibrary.NextNumber), 0)
	Next
	Return ""
End Sub

Private Sub SafeName (Values As Map, Index As Int) As String
	Dim name As String = mEngine.SafeFileName(mEngine.FillText(NamePattern, Values))
	If name = "" Then name = Lang.T("document") & "_" & (Index + 1)
	Return name
End Sub

'If the batch already has that name, adds _2, _3...
Private Sub UniqueName (Name As String) As String
	Dim result As String = Name
	Dim n As Int = 2
	Do While UsedNames.ContainsKey(result.ToLowerCase)
		result = Name & "_" & n
		n = n + 1
	Loop
	UsedNames.Put(result.ToLowerCase, True)
	Return result
End Sub

Public Sub BatchName As String
	Dim name As String = ""
	If People.Size > 0 Then name = ValuesOf(PersonData(0), 1).GetDefault("evento", "")
	If name = "" And HasTemplate Then name = TemplateLibrary.DisplayName(Template)
	If name = "" Then name = ExcelFile
	Return name
End Sub
#End Region

#Region Drafts
Public Sub HasContent As Boolean
	Return HasTemplate Or People.Size > 0
End Sub

'True if there is something that is in neither the drafts nor the history.
Public Sub HasUnsaved As Boolean
	If HasResults Or HasContent = False Then Return False
	Return CurrentState <> SavedState
End Sub

'The batch goes on, but is no longer connected to a draft.
Public Sub ForgetDraft
	DraftId = 0
	DraftName = ""
	DraftAutoName = ""
	SavedState = ""
End Sub

Public Sub RenameDraft (Name As String)
	DraftName = Name
End Sub

'Everything besides the people, as texts.
Private Sub DraftOptions As Map
	Dim m As Map
	m.Initialize
	m.Put("excel_file", ExcelFile)
	m.Put("excel_folder", ExcelFolder)
	Dim names As StringBuilder
	names.Initialize
	For i = 0 To Headings.Size - 1
		If i > 0 Then names.Append("|")
		names.Append(Headings.Get(i))
		m.Put("title:" & Headings.Get(i), TitleOf(Headings.Get(i)))
	Next
	m.Put("headings", names.ToString)
	For i = 0 To Placeholders.Size - 1
		Dim name As String = Placeholders.Get(i)
		m.Put("source:" & name, Sources.GetDefault(name, "common"))
		If SourceOf(name) = "common" Then m.Put("common:" & name, CommonValue(name))
	Next
	Dim keys() As String = Array As String("output_format", "output_mode", "name_pattern")
	For i = 0 To keys.Length - 1
		Dim value As String = Database.GetSetting(keys(i), "")
		If value <> "" Then m.Put("setting:" & keys(i), value)
	Next
	Return m
End Sub

Private Sub DraftPeople As List
	Dim result As List
	result.Initialize
	For i = 0 To People.Size - 1
		Dim p As Map
		p.Initialize
		p.Put("selected", 0)
		If IsSelected(i) Then p.Put("selected", 1)
		p.Put("data", mEngine.ToJson(PersonData(i)))
		result.Add(p)
	Next
	Return result
End Sub

'Text that changes when anything worth saving changes.
Private Sub CurrentState As String
	Dim sb As StringBuilder
	sb.Initialize
	If HasTemplate Then sb.Append(Template.Get("id"))
	sb.Append(mEngine.ToJson(DraftOptions))
	Dim all As List = DraftPeople
	For i = 0 To all.Size - 1
		Dim p As Map = all.Get(i)
		sb.Append(p.Get("selected")).Append(p.Get("data"))
	Next
	Return sb.ToString
End Sub

'Creates the draft or updates the one that is open. StepNumber: where to continue.
Public Sub SaveDraft (StepNumber As Int) As Boolean
	Dim automatic As String = BatchName
	'A name given by the user stays
	If DraftName = "" Or DraftName = DraftAutoName Then DraftName = automatic
	DraftAutoName = automatic
	Dim options As Map = DraftOptions
	options.Put("step", StepNumber)
	options.Put("auto_name", automatic)
	Dim templateId As Int = 0
	Dim templateFile As String = ""
	If HasTemplate Then
		templateId = Template.Get("id")
		templateFile = Template.Get("file_name")
	End If
	Dim saved As Int = Database.SaveDraft(DraftId, DraftName, templateId, templateFile, mEngine.ToJson(options), DraftPeople)
	If saved = 0 Then Return False
	DraftId = saved
	SavedState = CurrentState
	Return True
End Sub

'Opens a draft in place of the current batch and returns the step where it was.
'ErrorText says if its template no longer exists.
Public Sub LoadDraft (Id As Int) As Int
	Clear
	Dim draft As Map = Database.GetBatch(Id)
	Dim options As Map = mEngine.FromJson(draft.Get("options"))
	ExcelFile = options.GetDefault("excel_file", "")
	ExcelFolder = options.GetDefault("excel_folder", "")
	Dim columns As String = options.GetDefault("headings", "")
	If columns <> "" Then
		Dim names() As String = Regex.Split("\|", columns)
		For i = 0 To names.Length - 1
			Headings.Add(names(i))
			Titles.Put(names(i), options.GetDefault("title:" & names(i), names(i)))
		Next
	End If
	For i = 0 To options.Size - 1
		Dim key As String = options.GetKeyAt(i)
		Dim value As String = options.GetValueAt(i)
		If key.StartsWith("source:") Then Sources.Put(key.SubString(7), value)
		If key.StartsWith("common:") And value <> "" Then SaveCommonValue(key.SubString(7), value)
		If key.StartsWith("setting:") Then Database.SaveSetting(key.SubString(8), value)
	Next
	Dim saved As List = Database.ListDraftPeople(Id)
	For i = 0 To saved.Size - 1
		Dim p As Map = saved.Get(i)
		AddPerson(mEngine.FromJson(p.Get("data")))
		Dim ticked As Int = p.Get("selected")
		SelectPerson(i, ticked = 1)
	Next
	Dim templateId As Int = draft.Get("template_id")
	If templateId > 0 Then
		Template = Database.GetTemplate(templateId)
		ReloadTemplate
		If HasTemplate = False And ErrorText = "" Then ErrorText = Lang.T("The template of this draft was deleted. Choose another one.")
	End If
	DraftId = Id
	DraftName = draft.Get("name")
	DraftAutoName = options.GetDefault("auto_name", "")
	SavedState = CurrentState
	Return options.GetDefault("step", 1)
End Sub
#End Region

#Region Generation
'1. StartGeneration. 2. GenerateOne for each position up to TotalToGenerate - 1.
'3. If the format needs PDF, convert WorkFiles. 4. For a single PDF, join WorkPdfs in SinglePdf. 5. FinishGeneration.
'Format: pdf, original, both or png.
Public Sub StartGeneration (Format As String)
	mFormat = Format
	Chosen.Clear
	Results.Clear
	ResultPaths.Clear
	CurrentOutput = ""
	UsedNames.Initialize
	For i = 0 To People.Size - 1
		If IsSelected(i) Then Chosen.Add(People.Get(i))
	Next
	WorkFolder = TemplateLibrary.NewWorkFolder
	CurrentNumber = TemplateLibrary.NextNumber
	mEngine.LoadTemplate(TemplatePath, Template.Get("format"))
End Sub

Public Sub TotalToGenerate As Int
	Return Chosen.Size
End Sub

'The documents are first created with plain names, which every converter accepts.
Public Sub GenerateOne (Index As Int)
	Dim p As Map = Chosen.Get(Index)
	Dim values As Map = ValuesOf(p.Get("data"), CurrentNumber)
	Dim number As String = ""
	If UsesNumber Then
		number = values.Get("numero")
		CurrentNumber = CurrentNumber + 1
	End If
	Dim plain As String = Index + 1
	Do While plain.Length < 5
		plain = "0" & plain
	Loop
	mEngine.Fill(values, File.Combine(WorkFolder, plain & Extension))
	Dim r As Map
	r.Initialize
	r.Put("plain", plain)
	r.Put("name", UniqueName(SafeName(values, Index)))
	r.Put("number", number)
	r.Put("data", mEngine.ToJson(values))
	Results.Add(r)
End Sub

Private Sub UsesNumber As Boolean
	Return Placeholders.IndexOf("numero") >= 0 And SourceOf("numero") = "auto"
End Sub

Private Sub Extension As String
	Dim fileName As String = Template.Get("file_name")
	Return fileName.SubString(fileName.LastIndexOf("."))
End Sub

Public Sub WorkFiles As List
	Dim paths As List
	paths.Initialize
	For i = 0 To Results.Size - 1
		Dim r As Map = Results.Get(i)
		paths.Add(File.Combine(WorkFolder, r.Get("plain") & Extension))
	Next
	Return paths
End Sub

'PDF files that were created, in order.
Public Sub WorkPdfs As List
	Dim paths As List
	paths.Initialize
	For i = 0 To Results.Size - 1
		Dim r As Map = Results.Get(i)
		If File.Exists(WorkFolder, r.Get("plain") & ".pdf") Then paths.Add(File.Combine(WorkFolder, r.Get("plain") & ".pdf"))
	Next
	Return paths
End Sub

Public Sub SinglePdf As String
	Return File.Combine(WorkFolder, "single.pdf")
End Sub

'Gives the files their names, saves them and adds the batch to the history.
'Mode: files (a folder), zip, or single (one PDF with everything).
'Returns how many could not be converted; those stay in the format of the template.
Public Sub FinishGeneration (Mode As String) As Int
	Dim base As String = TemplateLibrary.DocumentsFolder
	Dim oldFormat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd HH.mm.ss"
	Dim name As String = mEngine.SafeFileName(BatchName).Replace("_", " ") & " " & DateTime.Date(DateTime.Now)
	DateTime.DateFormat = oldFormat
	Dim target As String
	Select Mode
		Case "zip"
			File.MakeDir(WorkFolder, "named")
			target = File.Combine(WorkFolder, "named")
		Case "single"
			target = base
		Case Else
			File.MakeDir(base, name)
			target = File.Combine(base, name)
	End Select

	Dim single As String = name & ".pdf"
	If Mode = "single" Then
		File.Copy(SinglePdf, "", base, single)
		ResultPaths.Add(File.Combine(base, single))
	End If
	Dim failed As Int = 0
	For i = 0 To Results.Size - 1
		Dim r As Map = Results.Get(i)
		Dim plain As String = r.Get("plain")
		Dim fileName As String = r.Get("name") & Extension
		Dim hasPdf As Boolean = ((mFormat = "pdf" Or mFormat = "both") And File.Exists(WorkFolder, plain & ".pdf"))
		Dim hasPicture As Boolean = (mFormat = "png" And File.Exists(WorkFolder, plain & ".png"))
		Dim converted As Boolean = (hasPdf Or hasPicture)
		If mFormat <> "original" And converted = False Then failed = failed + 1
		If mFormat = "original" Or mFormat = "both" Or converted = False Then File.Copy(WorkFolder, plain & Extension, target, fileName)
		If hasPdf And Mode = "single" Then
			fileName = single
		Else If hasPdf Then
			fileName = r.Get("name") & ".pdf"
			File.Copy(WorkFolder, plain & ".pdf", target, fileName)
		End If
		If hasPicture Then
			fileName = r.Get("name") & ".png"
			File.Copy(WorkFolder, plain & ".png", target, fileName)
		End If
		r.Put("file_name", fileName)
		If fileName <> single Then ResultPaths.Add(File.Combine(target, fileName))
		If hasPicture Then
			'The other pages of the same document
			Dim n As Int = 2
			Do While File.Exists(WorkFolder, plain & "_p" & n & ".png")
				Dim more As String = r.Get("name") & "_p" & n & ".png"
				File.Copy(WorkFolder, plain & "_p" & n & ".png", target, more)
				ResultPaths.Add(File.Combine(target, more))
				n = n + 1
			Loop
		End If
	Next
	CurrentOutput = target
	If Mode = "single" Then CurrentOutput = File.Combine(base, single)
	If Mode = "zip" Then
		CurrentOutput = File.Combine(base, name & ".zip")
		mEngine.ZipFolder(target, CurrentOutput)
	End If
	If UsesNumber Then TemplateLibrary.SaveNextNumber(CurrentNumber)
	Database.InsertBatch(BatchName, Template.Get("id"), Template.Get("file_name"), CurrentOutput, Results)
	If DraftId > 0 Then Database.RemoveDraft(DraftId)
	ForgetDraft
	Return failed
End Sub

'Folder, ZIP file or single PDF of the last generation; empty if there is none.
Public Sub OutputPath As String
	Return CurrentOutput
End Sub

Public Sub HasResults As Boolean
	Return CurrentOutput <> ""
End Sub

Public Sub ForgetResults
	CurrentOutput = ""
	ResultPaths.Clear
End Sub

'Where each finished document can be opened, also when they were saved in a ZIP.
Public Sub OutputFiles As List
	Return ResultPaths
End Sub

Public Sub TotalCreated As Int
	Return Results.Size
End Sub
#End Region
