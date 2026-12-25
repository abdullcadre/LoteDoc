B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'SQLite access. No other module talks to the database.
Sub Process_Globals
	Private db As SQL
	Private IsOpen As Boolean
	Private Folder As String
	Private StoreFamily As String
	Private Const DB_NAME As String = "lotedoc.db"
	Private Const SCHEMA_VERSION As Int = 3
End Sub

Public Sub Open
	If IsOpen Then Return
	Folder = ChooseFolder
	#If B4J
	db.InitializeSQLite(Folder, DB_NAME, True)
	#Else
	db.Initialize(Folder, DB_NAME, True)
	#End If
	IsOpen = True
	UpdateSchema
End Sub

'On the PC, data stays beside the program (portable version).
'If that folder is read-only, the user's data folder is used.
'The Microsoft Store version uses the folder that Windows gives to the app: other programs, such as Edge, do not see what it writes in the rest of AppData.
Private Sub ChooseFolder As String
	Dim p As String
	#If B4J
	If File.Exists(File.DirApp, "store.txt") Then
		StoreFamily = File.ReadString(File.DirApp, "store.txt").Trim
		p = File.Combine(GetEnvironmentVariable("LOCALAPPDATA", ""), "Packages")
		p = File.Combine(File.Combine(p, StoreFamily), "LocalState")
		If File.Exists(p, "") = False Then File.MakeDir(p, "")
		Return p
	End If
	Try
		File.MakeDir(File.DirApp, "Data")
		p = File.Combine(File.DirApp, "Data")
		File.WriteString(p, "write_test.tmp", "ok")
		File.Delete(p, "write_test.tmp")
	Catch
		Log(LastException)
		p = File.DirData("LoteDoc")
	End Try
	#Else
	p = File.DirInternal
	#End If
	Return p
End Sub

'One block per schema version. Never change a published block: add another.
Private Sub UpdateSchema
	Dim current As Int = Count("PRAGMA user_version")
	If current >= SCHEMA_VERSION Then Return
	If current < 1 Then CreateSchema1
	If current < 2 Then CreateSchema2
	If current < 3 Then CreateSchema3
	db.ExecNonQuery("PRAGMA user_version = " & SCHEMA_VERSION)
End Sub

Private Sub CreateSchema1
	'original_size: file size when installed, to know whether an included template was edited
	db.ExecNonQuery($"CREATE TABLE IF NOT EXISTS templates (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		name TEXT NOT NULL,
		format TEXT NOT NULL,
		category TEXT NOT NULL,
		file_name TEXT NOT NULL,
		included INTEGER NOT NULL DEFAULT 0,
		original_size INTEGER NOT NULL DEFAULT 0,
		favourite INTEGER NOT NULL DEFAULT 0,
		created_at INTEGER NOT NULL,
		deleted_at INTEGER)"$)
	'status: draft or generated
	db.ExecNonQuery($"CREATE TABLE IF NOT EXISTS batches (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		name TEXT NOT NULL,
		status TEXT NOT NULL DEFAULT 'draft',
		template_id INTEGER,
		template_file TEXT,
		folder TEXT,
		total INTEGER NOT NULL DEFAULT 0,
		options TEXT,
		created_at INTEGER NOT NULL,
		updated_at INTEGER NOT NULL,
		deleted_at INTEGER)"$)
	'data: the values used in the document, as JSON
	db.ExecNonQuery($"CREATE TABLE IF NOT EXISTS participants (
		id INTEGER PRIMARY KEY AUTOINCREMENT,
		batch_id INTEGER NOT NULL,
		position INTEGER NOT NULL,
		selected INTEGER NOT NULL DEFAULT 1,
		number TEXT,
		data TEXT NOT NULL)"$)
	db.ExecNonQuery("CREATE INDEX IF NOT EXISTS ix_participants_batch ON participants (batch_id, position)")
	db.ExecNonQuery("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)")
End Sub

Private Sub CreateSchema2
	'Name of the file created for each participant
	db.ExecNonQuery("ALTER TABLE participants ADD COLUMN file_name TEXT")
End Sub

Private Sub CreateSchema3
	'Hidden batches only appear with the Hidden filter of the history
	db.ExecNonQuery("ALTER TABLE batches ADD COLUMN hidden INTEGER NOT NULL DEFAULT 0")
End Sub

Private Sub Count (Query As String) As Int
	Dim r As String = db.ExecQuerySingleResult(Query)
	Return r
End Sub

Public Sub CountTemplates As Int
	Return Count("SELECT COUNT(*) FROM templates WHERE deleted_at IS NULL")
End Sub

Public Sub CountDrafts As Int
	Return Count("SELECT COUNT(*) FROM batches WHERE deleted_at IS NULL AND status = 'draft'")
End Sub

Public Sub CountHistory As Int
	Return Count("SELECT COUNT(*) FROM batches WHERE deleted_at IS NULL AND status <> 'draft' AND hidden = 0")
End Sub

Public Sub CountTrash As Int
	Return Count("SELECT (SELECT COUNT(*) FROM batches WHERE deleted_at IS NOT NULL) + (SELECT COUNT(*) FROM templates WHERE deleted_at IS NOT NULL)")
End Sub

'If this is the version installed by the Microsoft Store, which also updates it. Made by store-msix.ps1.
Public Sub IsStore As Boolean
	Return StoreFamily <> ""
End Sub

Public Sub DataFolder As String
	Return Folder
End Sub

#Region Settings
Public Sub GetSetting (Key As String, DefaultValue As String) As String
	Dim r As String = DefaultValue
	Dim rs As ResultSet = db.ExecQuery2("SELECT value FROM settings WHERE key = ?", Array As String(Key))
	If rs.NextRow Then r = rs.GetString("value")
	rs.Close
	Return r
End Sub

Public Sub SaveSetting (Key As String, Value As String)
	db.ExecNonQuery2("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", Array(Key, Value))
End Sub
#End Region

#Region Templates
Public Sub InsertTemplate (Name As String, Format As String, Category As String, FileName As String, OriginalSize As Long) As Int
	Dim included As Int = 0
	If OriginalSize > 0 Then included = 1
	db.ExecNonQuery2("INSERT INTO templates (name, format, category, file_name, included, original_size, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)", _
		Array(Name, Format, Category, FileName, included, OriginalSize, DateTime.Now))
	Return Count("SELECT MAX(id) FROM templates")
End Sub

Public Sub ListTemplates As List
	Return QueryTemplates("deleted_at IS NULL ORDER BY favourite DESC, included, id DESC")
End Sub

'Returns a Map that is not initialized if the template does not exist or was deleted.
Public Sub GetTemplate (Id As Int) As Map
	Dim m As Map
	Dim found As List = QueryTemplates("deleted_at IS NULL AND id = " & Id)
	If found.Size > 0 Then m = found.Get(0)
	Return m
End Sub

Private Sub QueryTemplates (Condition As String) As List
	Dim result As List
	result.Initialize
	Dim rs As ResultSet = db.ExecQuery("SELECT * FROM templates WHERE " & Condition)
	Do While rs.NextRow
		result.Add(ReadTemplate(rs))
	Loop
	rs.Close
	Return result
End Sub

Private Sub ReadTemplate (rs As ResultSet) As Map
	Dim m As Map
	m.Initialize
	m.Put("id", rs.GetInt("id"))
	m.Put("name", rs.GetString("name"))
	m.Put("format", rs.GetString("format"))
	m.Put("category", rs.GetString("category"))
	m.Put("file_name", rs.GetString("file_name"))
	m.Put("included", rs.GetInt("included"))
	m.Put("original_size", rs.GetLong("original_size"))
	m.Put("favourite", rs.GetInt("favourite"))
	m.Put("deleted_at", rs.GetLong("deleted_at"))
	Return m
End Sub

Public Sub ToggleFavourite (Id As Int)
	db.ExecNonQuery("UPDATE templates SET favourite = 1 - favourite WHERE id = " & Id)
End Sub

'Goes to the recycle bin; the file is only deleted when the bin is emptied.
Public Sub DeleteTemplate (Id As Int)
	db.ExecNonQuery2("UPDATE templates SET deleted_at = ? WHERE id = ?", Array(DateTime.Now, Id))
End Sub
#End Region

#Region Batches
'OutputPath: folder, ZIP file or single PDF. People: list of Map with number, data (JSON) and file_name.
Public Sub InsertBatch (Name As String, TemplateId As Int, TemplateFile As String, OutputPath As String, People As List)
	db.BeginTransaction
	Try
		db.ExecNonQuery2("INSERT INTO batches (name, status, template_id, template_file, folder, total, created_at, updated_at) VALUES (?, 'generated', ?, ?, ?, ?, ?, ?)", _
			Array(Name, TemplateId, TemplateFile, OutputPath, People.Size, DateTime.Now, DateTime.Now))
		Dim id As Int = Count("SELECT MAX(id) FROM batches")
		For i = 0 To People.Size - 1
			Dim p As Map = People.Get(i)
			db.ExecNonQuery2("INSERT INTO participants (batch_id, position, number, data, file_name) VALUES (?, ?, ?, ?, ?)", Array(id, i, p.Get("number"), p.Get("data"), p.Get("file_name")))
		Next
		db.TransactionSuccessful
	Catch
		Log(LastException)
		#If B4J
		db.Rollback
		#End If
	End Try
	#If B4A
	db.EndTransaction
	#End If
End Sub

'List of Map: id, name, file_name, folder, total, hidden and created_at.
Public Sub ListBatches As List
	Return ReadBatches("deleted_at IS NULL AND status <> 'draft' ORDER BY id DESC")
End Sub

Public Sub GetBatch (Id As Int) As Map
	Return ReadBatches("id = " & Id).Get(0)
End Sub

Private Sub ReadBatches (Condition As String) As List
	Dim result As List
	result.Initialize
	Dim rs As ResultSet = db.ExecQuery("SELECT * FROM batches WHERE " & Condition)
	Do While rs.NextRow
		Dim m As Map
		m.Initialize
		m.Put("id", rs.GetInt("id"))
		m.Put("name", rs.GetString("name"))
		m.Put("file_name", rs.GetString("template_file"))
		m.Put("folder", rs.GetString("folder"))
		m.Put("total", rs.GetInt("total"))
		m.Put("hidden", rs.GetInt("hidden"))
		m.Put("status", rs.GetString("status"))
		m.Put("template_id", rs.GetInt("template_id"))
		m.Put("options", rs.GetString("options"))
		m.Put("updated_at", rs.GetLong("updated_at"))
		m.Put("created_at", rs.GetLong("created_at"))
		m.Put("deleted_at", rs.GetLong("deleted_at"))
		result.Add(m)
	Loop
	rs.Close
	Return result
End Sub

'File names of the documents of a batch, in order.
Public Sub ListFiles (BatchId As Int) As List
	Dim result As List
	result.Initialize
	Dim rs As ResultSet = db.ExecQuery("SELECT file_name FROM participants WHERE file_name IS NOT NULL AND batch_id = " & BatchId & " GROUP BY file_name ORDER BY MIN(position)")
	Do While rs.NextRow
		result.Add(rs.GetString("file_name"))
	Loop
	rs.Close
	Return result
End Sub

'Goes to the recycle bin; the generated documents are not deleted.
Public Sub DeleteBatch (Id As Int)
	db.ExecNonQuery2("UPDATE batches SET deleted_at = ? WHERE id = ?", Array(DateTime.Now, Id))
End Sub
#End Region

#Region Delivery list and backup
'Id of the batch saved in that folder, ZIP or PDF; 0 if there is none.
Public Sub FindBatch (OutputPath As String) As Int
	Dim result As Int = 0
	Dim rs As ResultSet = db.ExecQuery2("SELECT id FROM batches WHERE status <> 'draft' AND folder = ? ORDER BY id DESC", Array As String(OutputPath))
	If rs.NextRow Then result = rs.GetInt("id")
	rs.Close
	Return result
End Sub

'List of Map with number and data (JSON), in the order of the documents.
Public Sub ListPeople (BatchId As Int) As List
	Dim result As List
	result.Initialize
	Dim rs As ResultSet = db.ExecQuery("SELECT IFNULL(number, '') AS number, data FROM participants WHERE batch_id = " & BatchId & " ORDER BY position")
	Do While rs.NextRow
		Dim m As Map
		m.Initialize
		m.Put("number", rs.GetString("number"))
		m.Put("data", rs.GetString("data"))
		result.Add(m)
	Loop
	rs.Close
	Return result
End Sub

'All the generated batches, also hidden and deleted ones: list of Map with id and folder.
Public Sub ListOutputs As List
	Return ReadBatches("status <> 'draft' ORDER BY id")
End Sub

Public Sub SetOutput (Id As Int, OutputPath As String)
	db.ExecNonQuery2("UPDATE batches SET folder = ? WHERE id = ?", Array(OutputPath, Id))
End Sub

#If B4J
'Copy of the database file. It is closed for a moment, so the copy is always complete.
Public Sub CopyTo (TargetFolder As String)
	db.Close
	Try
		File.Copy(Folder, DB_NAME, TargetFolder, DB_NAME)
	Catch
		Log(LastException)
	End Try
	db.InitializeSQLite(Folder, DB_NAME, True)
End Sub

'Whether a database can be used by this version: "ok", "newer" or "bad".
Public Sub CheckCopy (SourceFolder As String) As String
	Dim result As String = "bad"
	Dim other As SQL
	Try
		other.InitializeSQLite(SourceFolder, DB_NAME, False)
		Dim version As Int = other.ExecQuerySingleResult("PRAGMA user_version")
		Dim templates As Int = other.ExecQuerySingleResult("SELECT COUNT(*) FROM templates")
		If version > SCHEMA_VERSION Then
			result = "newer"
		Else If version > 0 And templates >= 0 Then
			result = "ok"
		End If
		other.Close
	Catch
		Log(LastException)
	End Try
	Return result
End Sub

'Puts another database in place of this one. The settings of this computer in Kept stay.
Public Sub Replace (SourceFolder As String, Kept() As String)
	Dim values As Map
	values.Initialize
	For i = 0 To Kept.Length - 1
		values.Put(Kept(i), GetSetting(Kept(i), ""))
	Next
	db.Close
	Try
		File.Copy(SourceFolder, DB_NAME, Folder, DB_NAME)
	Catch
		Log(LastException)
	End Try
	db.InitializeSQLite(Folder, DB_NAME, True)
	UpdateSchema
	For i = 0 To Kept.Length - 1
		Dim value As String = values.Get(Kept(i))
		If value = "" Then
			db.ExecNonQuery2("DELETE FROM settings WHERE key = ?", Array(Kept(i)))
		Else
			SaveSetting(Kept(i), value)
		End If
	Next
End Sub
#End If
#End Region

Public Sub SetHidden (Id As Int, Hidden As Boolean)
	Dim value As Int = 0
	If Hidden Then value = 1
	db.ExecNonQuery2("UPDATE batches SET hidden = ? WHERE id = ?", Array(value, Id))
End Sub

#Region Drafts
'Unfinished batches. Id 0 creates a new one. People: list of Map with selected and data (JSON). Returns the id, or 0 if it failed.
Public Sub SaveDraft (Id As Int, Name As String, TemplateId As Int, TemplateFile As String, Options As String, People As List) As Int
	Dim result As Int = Id
	db.BeginTransaction
	Try
		If result = 0 Then
			db.ExecNonQuery2("INSERT INTO batches (name, status, folder, created_at, updated_at) VALUES (?, 'draft', '', ?, ?)", Array(Name, DateTime.Now, DateTime.Now))
			result = Count("SELECT MAX(id) FROM batches")
		End If
		db.ExecNonQuery2("UPDATE batches SET name = ?, template_id = ?, template_file = ?, options = ?, total = ?, updated_at = ? WHERE id = ?", _
			Array(Name, TemplateId, TemplateFile, Options, People.Size, DateTime.Now, result))
		db.ExecNonQuery("DELETE FROM participants WHERE batch_id = " & result)
		For i = 0 To People.Size - 1
			Dim p As Map = People.Get(i)
			db.ExecNonQuery2("INSERT INTO participants (batch_id, position, selected, data) VALUES (?, ?, ?, ?)", Array(result, i, p.Get("selected"), p.Get("data")))
		Next
		db.TransactionSuccessful
	Catch
		Log(LastException)
		result = 0
		#If B4J
		db.Rollback
		#End If
	End Try
	#If B4A
	db.EndTransaction
	#End If
	Return result
End Sub

Public Sub ListDrafts As List
	Return ReadBatches("deleted_at IS NULL AND status = 'draft' ORDER BY updated_at DESC")
End Sub

'List of Map with selected (0 or 1) and data (JSON), in order.
Public Sub ListDraftPeople (Id As Int) As List
	Dim result As List
	result.Initialize
	Dim rs As ResultSet = db.ExecQuery("SELECT selected, data FROM participants WHERE batch_id = " & Id & " ORDER BY position")
	Do While rs.NextRow
		Dim m As Map
		m.Initialize
		m.Put("selected", rs.GetInt("selected"))
		m.Put("data", rs.GetString("data"))
		result.Add(m)
	Loop
	rs.Close
	Return result
End Sub

Public Sub RenameDraft (Id As Int, Name As String)
	db.ExecNonQuery2("UPDATE batches SET name = ? WHERE status = 'draft' AND id = ?", Array(Name, Id))
End Sub

'Used when the documents of the draft were generated: the batch is in the history from then on.
Public Sub RemoveDraft (Id As Int)
	db.ExecNonQuery("DELETE FROM participants WHERE batch_id IN (SELECT id FROM batches WHERE status = 'draft' AND id = " & Id & ")")
	db.ExecNonQuery("DELETE FROM batches WHERE status = 'draft' AND id = " & Id)
End Sub
#End Region

#Region Recycle bin
Public Sub ListDeletedTemplates As List
	Return QueryTemplates("deleted_at IS NOT NULL ORDER BY deleted_at DESC")
End Sub

Public Sub ListDeletedBatches As List
	Return ReadBatches("deleted_at IS NOT NULL ORDER BY deleted_at DESC")
End Sub

Public Sub RestoreTemplate (Id As Int)
	db.ExecNonQuery("UPDATE templates SET deleted_at = NULL WHERE id = " & Id)
End Sub

Public Sub RestoreBatch (Id As Int)
	db.ExecNonQuery("UPDATE batches SET deleted_at = NULL, hidden = 0 WHERE id = " & Id)
End Sub

'Cannot be undone. Only acts on what is already in the recycle bin.
Public Sub PurgeTemplate (Id As Int)
	db.ExecNonQuery("DELETE FROM templates WHERE deleted_at IS NOT NULL AND id = " & Id)
End Sub

'Cannot be undone. Only acts on what is already in the recycle bin.
Public Sub PurgeBatch (Id As Int)
	db.ExecNonQuery("DELETE FROM participants WHERE batch_id IN (SELECT id FROM batches WHERE deleted_at IS NOT NULL AND id = " & Id & ")")
	db.ExecNonQuery("DELETE FROM batches WHERE deleted_at IS NOT NULL AND id = " & Id)
End Sub
#End Region
