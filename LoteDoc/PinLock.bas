B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'PIN asked when LoteDoc opens. Only a secret made from it is kept, never the PIN itself.
'It keeps other people out of the app; the files in the Data folder are not encrypted.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private mEngine As Engine
	Private fldPin As B4XView
	Private fldNew As B4XView
	Private fldRepeat As B4XView
	Private fldOld As B4XView
	Private Mode As String
	Private Wrong As Int
	Private NewCode As String
	Private Const MIN_LENGTH As Int = 4
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	mEngine.Initialize
End Sub

Public Sub IsSet As Boolean
	Return Database.GetSetting("pin_hash", "") <> ""
End Sub

Private Sub IsPin (Text As String) As Boolean
	If Text = "" Then Return False
	Return mEngine.HashSecret(Text, Database.GetSetting("pin_salt", "")) = Database.GetSetting("pin_hash", "")
End Sub

Private Sub IsCode (Text As String) As Boolean
	Dim plain As String = Text.ToUpperCase.Replace("-", "").Replace(" ", "")
	If plain.Length <> 8 Then Return False
	Return mEngine.HashSecret(plain, Database.GetSetting("pin_salt", "")) = Database.GetSetting("pin_code", "")
End Sub

Private Sub Forget
	Database.SaveSetting("pin_hash", "")
	Database.SaveSetting("pin_code", "")
	Database.SaveSetting("pin_salt", "")
End Sub

#Region Opening LoteDoc
'Fills in the area that covers everything while the app is locked.
Public Sub DrawLock (Host As B4XView)
	Host.RemoveAllViews
	Host.Color = Theme.Background
	Dim w As Int = Min(380dip, Host.Width - 32dip)
	Dim box As B4XView = kit.CreateCard(Theme.Surface, Theme.Line, 16dip)
	Host.AddView(box, (Host.Width - w) / 2, Max(8dip, (Host.Height - 306dip) / 2), w, 306dip)
	Dim circle As B4XView = kit.CreateCard(Theme.AccentSoft, Theme.AccentSoft, 28dip)
	box.AddView(circle, (w - 56dip) / 2, 26dip, 56dip, 56dip)
	circle.AddView(kit.CreateIcon(Theme.IC_LOCK, Theme.RowAccent, 26dip), 15dip, 15dip, 26dip, 26dip)
	box.AddView(kit.CreateLabel(Lang.T("Enter your PIN"), 18, Theme.TextMain, True, "CENTER", "CENTER"), 20dip, 92dip, w - 40dip, 32dip)
	fldPin = page.CreateSecretField
	Mode = "open"
	box.AddView(fldPin, 40dip, 138dip, w - 80dip, 44dip)
	box.AddView(kit.CreateButton(Me, "Try_Open", "", Lang.T("Open"), -1, "primary", w - 80dip, 44dip), 40dip, 194dip, w - 80dip, 44dip)
	box.AddView(kit.CreateLabel(Lang.T("If you forgot it, type the recovery code here."), 12, Theme.TextMuted, False, "CENTER", "CENTER"), 20dip, 250dip, w - 40dip, 36dip)
	'The window may still be opening
	Sleep(300)
	fldPin.RequestFocus
End Sub

'Also with the Enter key.
Public Sub Enter_Pressed
	If Mode = "open" Then
		Try_Open("")
	Else
		Save_Pin("")
	End If
End Sub

Private Sub Try_Open (Value As Object)
	Dim waitUntil As Long = Database.GetSetting("pin_wait", "0")
	If DateTime.Now < waitUntil And waitUntil - DateTime.Now < 60000 Then
		page.ShowToast(Lang.F("Too many attempts. Wait {1} seconds.", Ceil((waitUntil - DateTime.Now) / 1000)))
		Return
	End If
	Dim text As String = fldPin.Text
	If IsPin(text) Then
		Wrong = 0
		page.Unlock
		Return
	End If
	If IsCode(text) Then
		Wrong = 0
		Forget
		page.Unlock
		page.ShowToast(Lang.T("The PIN was removed. You can set another one in Settings."))
		Return
	End If
	fldPin.Text = ""
	fldPin.RequestFocus
	Wrong = Wrong + 1
	If Wrong >= 5 Then
		Wrong = 0
		Database.SaveSetting("pin_wait", DateTime.Now + 30000)
		page.ShowToast(Lang.F("Too many attempts. Wait {1} seconds.", 30))
	Else
		page.ShowToast(Lang.T("That is not the PIN."))
	End If
End Sub
#End Region

#Region Settings
'Window to set, change or remove the PIN. NewMode: set or remove.
Public Sub Ask (NewMode As String)
	Mode = NewMode
	Dim hasOld As Boolean = IsSet
	Dim rows As Int = 0
	If hasOld Then rows = rows + 1
	If Mode = "set" Then rows = rows + 2
	Dim w As Int = page.DialogWidth(420dip)
	Dim h As Int = 142dip + rows * 70dip
	Dim title As String = Lang.T("Set a PIN")
	If hasOld Then title = Lang.T("Change the PIN")
	If Mode = "remove" Then title = Lang.T("Remove the PIN")
	Dim box As B4XView = page.OpenDialog(w, h)
	box.AddView(kit.CreateLabel(title, 18, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, 16dip, w - 48dip, 32dip)
	Dim y As Int = 60dip
	If hasOld Then
		fldOld = AddRow(box, Lang.T("Current PIN"), y, w)
		y = y + 70dip
	End If
	If Mode = "set" Then
		fldNew = AddRow(box, Lang.T("New PIN, with at least 4 characters"), y, w)
		fldRepeat = AddRow(box, Lang.T("Repeat the new PIN"), y + 70dip, w)
	End If
	Dim yes As String = Lang.T("Save")
	If Mode = "remove" Then yes = Lang.T("Remove")
	box.AddView(kit.CreateButton(page, "Close_Dialog", "", Lang.T("Cancel"), -1, "outline", 110dip, 42dip), w - 260dip, h - 62dip, 110dip, 42dip)
	box.AddView(kit.CreateButton(Me, "Save_Pin", "", yes, -1, "primary", 118dip, 42dip), w - 142dip, h - 62dip, 118dip, 42dip)
	If hasOld Then
		fldOld.RequestFocus
	Else
		fldNew.RequestFocus
	End If
End Sub

Private Sub AddRow (Box As B4XView, Title As String, Top As Int, Width As Int) As B4XView
	Box.AddView(kit.CreateLabel(Title, 13, Theme.TextMuted, True, "CENTER", "LEFT"), 24dip, Top, Width - 48dip, 22dip)
	Dim x As B4XView = page.CreateSecretField
	Box.AddView(x, 24dip, Top + 24dip, Width - 48dip, 40dip)
	Return x
End Sub

Private Sub Save_Pin (Value As Object)
	If IsSet Then
		If IsPin(fldOld.Text) = False Then
			page.ShowToast(Lang.T("The current PIN is not right."))
			Return
		End If
	End If
	If Mode = "remove" Then
		Forget
		page.CloseDialog
		page.Redraw
		page.ShowToast(Lang.T("LoteDoc no longer asks for a PIN."))
		Return
	End If
	Dim text As String = fldNew.Text
	If text.Length < MIN_LENGTH Then
		page.ShowToast(Lang.T("The PIN needs at least 4 characters."))
		Return
	End If
	If text <> fldRepeat.Text Then
		page.ShowToast(Lang.T("The two PINs are not the same."))
		Return
	End If
	NewCode = mEngine.RandomText(8)
	Dim salt As String = mEngine.RandomText(16)
	Database.SaveSetting("pin_salt", salt)
	Database.SaveSetting("pin_code", mEngine.HashSecret(NewCode, salt))
	Database.SaveSetting("pin_hash", mEngine.HashSecret(text, salt))
	page.CloseDialog
	page.Redraw
	ShowCode
End Sub

'The only time the recovery code can be seen.
Private Sub ShowCode
	Dim w As Int = page.DialogWidth(440dip)
	Dim box As B4XView = page.OpenDialog(w, 262dip)
	Mode = "code"
	box.AddView(kit.CreateLabel(Lang.T("Keep this recovery code"), 18, Theme.TextMain, True, "CENTER", "LEFT"), 24dip, 16dip, w - 48dip, 32dip)
	box.AddView(kit.CreateLabel(Lang.T("If you forget the PIN, only this code opens LoteDoc. Write it down somewhere else: it is not shown again."), 14, Theme.TextMuted, False, "TOP", "LEFT"), 24dip, 54dip, w - 48dip, 62dip)
	Dim card As B4XView = kit.CreateCard(Theme.SurfaceSoft, Theme.Line, 10dip)
	box.AddView(card, 24dip, 124dip, w - 48dip, 54dip)
	card.AddView(kit.CreateLabel(CodeText, 22, Theme.TextMain, True, "CENTER", "CENTER"), 0, 0, w - 48dip, 54dip)
	box.AddView(kit.CreateButton(Me, "Copy_Code", "", Lang.T("Copy"), Theme.IC_COPY, "outline", 118dip, 42dip), w - 292dip, 200dip, 118dip, 42dip)
	box.AddView(kit.CreateButton(page, "Close_Dialog", "", Lang.T("I wrote it down"), -1, "primary", 142dip, 42dip), w - 166dip, 200dip, 142dip, 42dip)
End Sub

Private Sub CodeText As String
	Return NewCode.SubString2(0, 4) & "-" & NewCode.SubString(4)
End Sub

Private Sub Copy_Code (Value As Object)
	kit.CopyText(CodeText)
	page.ShowToast(Lang.T("Code copied. Paste it somewhere safe."))
End Sub
#End Region
