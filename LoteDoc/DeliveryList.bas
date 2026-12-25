B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'List of the people of a batch with space for signatures, to hand out the documents.
'It is saved as PDF with the documents and opened. Like the documents, it is always in Portuguese.
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private mEngine As Engine
	Private pdf As PdfTools
	Private Busy As Boolean
	Private WorkFolder As String
	Private Target As String
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage)
	kit = mKit
	page = mPage
	mEngine.Initialize
	pdf.Initialize(Me)
End Sub

'SavedAt: folder, ZIP or single PDF of the batch.
Public Sub Create (BatchId As Int, SavedAt As String)
	If Busy Then Return
	Dim people As List = Database.ListPeople(BatchId)
	If people.Size = 0 Then
		page.ShowToast(Lang.T("This batch has no list of people."))
		Return
	End If
	If pdf.CanConvert("HTML") = False Then
		page.AskEdge
		Return
	End If
	Target = DocumentStore.ListPath(SavedAt)
	WorkFolder = TemplateLibrary.NewWorkFolder
	File.WriteString(WorkFolder, "list.html", PageOf(Database.GetBatch(BatchId).Get("name"), people))
	Busy = True
	page.ShowBusy(Lang.T("Preparing the delivery list..."))
	Dim files As List
	files.Initialize
	files.Add(File.Combine(WorkFolder, "list.html"))
	pdf.Convert(files, "HTML", TemplateLibrary.CacheFolder)
End Sub

Private Sub PageOf (Title As String, People As List) As String
	Dim values As List
	values.Initialize
	Dim hasCourse, hasNumber As Boolean
	For i = 0 To People.Size - 1
		Dim person As Map = People.Get(i)
		Dim data As Map = mEngine.FromJson(person.Get("data"))
		values.Add(data)
		If data.GetDefault("curso", "") <> "" Then hasCourse = True
		If "" <> person.Get("number") Then hasNumber = True
	Next
	Dim first As Map = values.Get(0)
	Dim sb As StringBuilder
	sb.Initialize
	'The pages are made here, so that the PC and the phone give the same
	sb.Append($"<!DOCTYPE html><html lang="pt"><head><meta charset="utf-8"><title>Lista de entrega</title><style>"$)
	sb.Append("@page{size:A4;margin:0}body{font:14px Calibri,Arial,sans-serif;color:#1c1c20;margin:0}h1{font-size:23px;margin:0 0 4px}p{margin:0 0 4px}.muted{color:#555}")
	sb.Append(".page{position:relative;box-sizing:border-box;width:794px;height:1123px;padding:60px 53px 70px;overflow:hidden;break-after:page}.page:last-of-type{break-after:auto}.foot{position:absolute;right:53px;bottom:36px;color:#555;font-size:12px}")
	sb.Append("table{width:100%;border-collapse:collapse;margin-top:22px}.next table{margin-top:0}th,td{border:1px solid #9a9aa5;padding:5px 8px;text-align:left;vertical-align:middle}")
	sb.Append("th{background:#efeff4;font-size:13px}tr{height:38px}thead tr{height:30px}.n{width:24px;text-align:right}.m{width:190px}.r{white-space:nowrap}.s{width:170px}.d{width:76px}")
	sb.Append($".end{margin-top:52px;display:flex;gap:45px}.end div{flex:1;border-top:1px solid #1c1c20;padding-top:5px}</style></head><body data-pages="1"><div class="page">"$)
	Dim institution As String = first.GetDefault("instituicao", "")
	If institution <> "" Then sb.Append($"<p class="muted">"$).Append(Clean(institution)).Append("</p>")
	sb.Append("<h1>Lista de entrega</h1><p>").Append(Clean(Title)).Append($"</p><p class="muted">"$).Append(mEngine.LongDate(DateTime.Now)).Append(" · Total: ").Append(People.Size).Append("</p>")
	sb.Append($"<table><thead><tr><th class="n">#</th><th class="m">Nome</th>"$)
	If hasCourse Then sb.Append("<th>Curso</th>")
	If hasNumber Then sb.Append("<th>Registo</th>")
	sb.Append($"<th class="s">Assinatura</th><th class="d">Data</th></tr></thead><tbody>"$)
	For i = 0 To People.Size - 1
		Dim person As Map = People.Get(i)
		Dim data As Map = values.Get(i)
		Dim name As String = data.GetDefault("nome", "")
		If name = "" And data.Size > 0 Then name = data.GetValueAt(0)
		sb.Append($"<tr><td class="n">"$).Append(i + 1).Append("</td><td>").Append(Clean(name)).Append("</td>")
		If hasCourse Then sb.Append("<td>").Append(Clean(data.GetDefault("curso", ""))).Append("</td>")
		If hasNumber Then sb.Append($"<td class="r">"$).Append(Clean(person.Get("number"))).Append("</td>")
		sb.Append("<td></td><td></td></tr>")
	Next
	sb.Append($"</tbody></table><div class="end"><div>Responsável pela entrega</div><div>Data</div></div><div class="foot"></div></div>"$)
	'What does not fit goes to another page, with the headings
	sb.Append("<script>(function(){var p=document.querySelector('.page'),end=p.querySelector('.end'),max=1123-70;function low(e){return e.getBoundingClientRect().bottom-p.getBoundingClientRect().top}")
	sb.Append("function more(){var n=p.cloneNode(true);n.classList.add('next');Array.from(n.children).forEach(function(c){if(c.className!='foot'&&c.tagName!='TABLE')c.remove()});n.querySelector('tbody').textContent='';p.after(n);return n}")
	sb.Append("var rows=Array.from(p.querySelectorAll('tbody tr'));rows.forEach(function(r){r.remove()});rows.forEach(function(r){var b=p.querySelector('tbody');b.append(r);if(low(r)>max&&b.children.length>1){r.remove();p=more();p.querySelector('tbody').append(r)}});")
	sb.Append("p.querySelector('table').after(end);if(low(end)>max){var n=more();n.querySelector('table').remove();n.prepend(end);p=n}")
	sb.Append("var all=document.querySelectorAll('.page');all.forEach(function(x,i){x.querySelector('.foot').textContent=(i+1)+' / '+all.length})})()</script></body></html>")
	Return sb.ToString
End Sub

Private Sub Clean (Text As String) As String
	Return Text.Replace("&", "&amp;").Replace("<", "&lt;").Replace(">", "&gt;")
End Sub

Private Sub Pdf_Finished (Done As Int)
	Busy = False
	If Done = 0 Then
		page.ShowToast(Lang.T("The delivery list could not be created."))
		Return
	End If
	Dim path As String = Target
	Try
		File.Copy(WorkFolder, "list.pdf", Target, "")
	Catch
		'The last one may still be open, or the folder may not allow writing
		Log(LastException)
		path = File.Combine(WorkFolder, "list.pdf")
	End Try
	kit.OpenExternal(path, "")
	If path = Target Then
		page.ShowToast(Lang.T("Delivery list saved with the documents."))
	Else
		page.ShowToast(Lang.T("Delivery list opened. Save it where you want."))
	End If
End Sub

Private Sub Pdf_Progress (Done As Int)
End Sub

Private Sub Pdf_Joined (Path As String)
End Sub

Private Sub Pdf_Thumbnail (Id As Int)
End Sub
