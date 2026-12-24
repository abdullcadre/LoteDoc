B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Template text editor: one field per paragraph, and buttons to insert placeholders.
'The formatting of the template is kept.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private cards As TemplateCards
	Private mEngine As Engine
	Private Template As Map
	Private OldTexts As List
	Private NewTexts As List
	Private btnSave As B4XView
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, mCards As TemplateCards)
	kit = mKit
	page = mPage
	cards = mCards
	mEngine.Initialize
	OldTexts.Initialize
	NewTexts.Initialize
End Sub

'Returns False if the file could not be read.
Public Sub Load (Id As Int) As Boolean
	OldTexts.Clear
	NewTexts.Clear
	kit.ForgetField
	Try
		Template = Database.GetTemplate(Id)
		OldTexts.AddAll(mEngine.ReadTexts(FilePath, Template.Get("format")))
		NewTexts.AddAll(OldTexts)
	Catch
		Log(LastException)
		Return False
	End Try
	Return True
End Sub

Private Sub FilePath As String
	Return File.Combine(TemplateLibrary.TemplatesFolder, Template.Get("file_name"))
End Sub

Public Sub HasChanges As Boolean
	For i = 0 To NewTexts.Size - 1
		Dim before As String = OldTexts.Get(i)
		Dim after As String = NewTexts.Get(i)
		If before <> after Then Return True
	Next
	Return False
End Sub

Public Sub Show (Host As B4XView, Width As Int, Height As Int)
	Dim margin As Int = page.ContentMargin
	Dim usable As Int = Min(1160dip, Width - 2 * margin)
	Dim wide As Boolean = (usable >= 760dip)
	Dim side As Int = 288dip
	Dim textWidth As Int = usable
	Dim listTop As Int = 0
	If wide Then
		textWidth = usable - side - 20dip
		DrawPlaceholders(Host, margin + textWidth + 20dip, 4dip, side, Min(Height - 96dip, 492dip), 2)
	Else
		DrawPlaceholders(Host, margin, 0, usable, 176dip, Max(2, Floor(usable / 150dip)))
		listTop = 188dip
	End If

	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim top As Int = 0
	content.AddView(kit.CreateFormatIcon(Template.Get("format"), 28dip), margin, 4dip, 28dip, 28dip)
	content.AddView(kit.CreateLabel(TemplateLibrary.DisplayName(Template), 16, Theme.TextMain, True, "CENTER", "LEFT"), margin + 38dip, 0, textWidth - 40dip, 36dip)
	top = 46dip
	For i = 0 To NewTexts.Size - 1
		Dim text As String = NewTexts.Get(i)
		Dim multi As Boolean = (text.Length * 6.8dip > textWidth - 30dip)
		Dim fieldHeight As Int = 44dip
		If multi Then fieldHeight = 26dip + 20dip * Min(8, Ceil(text.Length * 6.8dip / (textWidth - 30dip)))
		content.AddView(kit.CreateField(Me, "Text_Changed", i, text, multi), margin, top, textWidth, fieldHeight)
		top = top + fieldHeight + 10dip
	Next
	If NewTexts.Size = 0 Then content.AddView(kit.CreateLabel(Lang.T("This template has no texts to edit here. Open it in its own program."), 14, Theme.TextMuted, False, "TOP", "LEFT"), margin, top, textWidth, 60dip)
	Dim scrollWidth As Int = Width
	If wide Then scrollWidth = margin + textWidth + 14dip
	Host.AddView(kit.CreateScroll(content, scrollWidth, top + 8dip), 0, listTop, scrollWidth, Height - listTop - 84dip)

	Dim bar As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(bar, margin, Height - 80dip, usable, 66dip)
	bar.AddView(kit.CreateButton(Me, "Cancel_Edit", "", Lang.T("Cancel"), -1, "outline", 104dip, 42dip), 12dip, 12dip, 104dip, 42dip)
	#If B4J
	bar.AddView(kit.CreateButton(Me, "Open_External", "", cards.OpenText(Template.Get("format")), Theme.IC_EXTERNAL, "outline", 214dip, 42dip), 126dip, 12dip, 214dip, 42dip)
	#End If
	btnSave = kit.CreateButton(Me, "Save_Texts", "", Lang.T("Save"), Theme.IC_SAVE, "primary", 124dip, 42dip)
	bar.AddView(btnSave, usable - 136dip, 12dip, 124dip, 42dip)
	btnSave.Visible = HasChanges
End Sub

Private Sub DrawPlaceholders (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, Columns As Int)
	Dim c As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	Host.AddView(c, Left, Top, Width, Height)
	c.AddView(kit.CreateLabel(Lang.T("Insert a field"), 16, Theme.TextMain, True, "CENTER", "LEFT"), 16dip, 12dip, Width - 32dip, 26dip)
	c.AddView(kit.CreateLabel(Lang.T("Click a text, then the field to put there. It will be replaced with each person's data."), 13, Theme.TextMuted, False, "TOP", "LEFT"), 16dip, 40dip, Width - 32dip, 54dip)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim names() As String = Array As String("nome", "curso", "evento", "data", "hora", "local", "carga_horaria", "assunto", "mensagem", "numero", "data_emissao", "instituicao", "departamento", "endereco", "local_emissao", "responsavel", "cargo")
	Dim w As Int = (Width - 32dip - (Columns - 1) * 8dip) / Columns
	For i = 0 To names.Length - 1
		Dim p As B4XView = kit.CreateButton(Me, "Insert_Placeholder", names(i), TemplateLibrary.PlaceholderLabel(names(i)), -1, "soft", w, 34dip)
		content.AddView(p, 16dip + (i Mod Columns) * (w + 8dip), Floor(i / Columns) * 42dip, w, 34dip)
	Next
	c.AddView(kit.CreateScroll(content, Width - 2dip, Ceil(names.Length / Columns) * 42dip), 1dip, 98dip, Width - 2dip, Height - 106dip)
End Sub

Private Sub Text_Changed (Index As Object, Text As String)
	Dim i As Int = Index
	NewTexts.Set(i, Text)
	If btnSave.IsInitialized Then btnSave.Visible = HasChanges
End Sub

Private Sub Insert_Placeholder (Name As Object)
	If kit.InsertInField("{{" & Name & "}}") = False Then page.ShowToast(Lang.T("Click the text where the field should go first."))
End Sub

Private Sub Cancel_Edit (Value As Object)
	If HasChanges Then
		page.AskConfirm(Lang.T("Discard the changes?"), Lang.T("The changes to the template were not saved."), Lang.T("Discard"), Me, "Discard_Edit", "")
	Else
		Close
	End If
End Sub

Private Sub Discard_Edit (Value As Object)
	Close
End Sub

'Forgets the changes and returns to the library.
Private Sub Close
	OldTexts.Clear
	NewTexts.Clear
	kit.ForgetField
	page.OpenSection("templates")
End Sub

Private Sub Open_External (Value As Object)
	If HasChanges Then
		page.ShowToast(Lang.T("Save or cancel your changes first."))
		Return
	End If
	Dim id As Int = Template.Get("id")
	Close
	page.OpenTemplate(id)
End Sub

Private Sub Save_Texts (Value As Object)
	Try
		mEngine.WriteTexts(FilePath, Template.Get("format"), OldTexts, NewTexts)
	Catch
		Log(LastException)
		page.ShowToast(Lang.T("It could not be saved. Close the file in the other program and try again."))
		Return
	End Try
	Close
	page.ShowToast(Lang.T("Template saved."))
End Sub
