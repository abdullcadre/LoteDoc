B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Interface language. The code uses the English text as the key;
'lang_pt.txt has the Portuguese, one "English=Portuguese" per line.
Sub Process_Globals
	Private Texts As Map
	Private CurrentCode As String = "pt"
End Sub

Public Sub SetLanguage (NewCode As String)
	CurrentCode = NewCode
	Texts.Initialize
	If NewCode = "en" Then Return
	Dim rows As List = File.ReadList(File.DirAssets, "lang_" & NewCode & ".txt")
	For i = 0 To rows.Size - 1
		Dim row As String = rows.Get(i)
		Dim p As Int = row.IndexOf("=")
		If p > 0 Then Texts.Put(row.SubString2(0, p), row.SubString(p + 1))
	Next
End Sub

Public Sub Code As String
	Return CurrentCode
End Sub

Public Sub T (Text As String) As String
	Return Texts.GetDefault(Text, Text)
End Sub

'Replaces {1} with Value.
Public Sub F (Text As String, Value As String) As String
	Return T(Text).Replace("{1}", Value)
End Sub

Public Sub F2 (Text As String, Value1 As String, Value2 As String) As String
	Return F(Text, Value1).Replace("{2}", Value2)
End Sub

Public Sub Batches (Count As Int) As String
	If Count = 1 Then Return T("1 batch")
	Return F("{1} batches", Count)
End Sub

Public Sub Documents (Count As Int) As String
	If Count = 1 Then Return T("1 document")
	Return F("{1} documents", Count)
End Sub
