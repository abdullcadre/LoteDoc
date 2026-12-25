B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'PC only: keeps a copy of the data in one ZIP file, and restores it.
'The copy has the database, the templates and, if the user wants, the generated documents.
Sub Class_Globals
	Private page As B4XMainPage
	Private native As JavaObject
	Private Busy As Boolean
	Private Reason As String
	Private Source As String
	Private WorkFolder As String
	Private SafeCopy As String
End Sub

Public Sub Initialize (mPage As B4XMainPage)
	page = mPage
	native = Me
End Sub

Public Sub IsBusy As Boolean
	Return Busy
End Sub

'Path: the ZIP file to create.
Public Sub Save (Path As String, WithDocuments As Boolean)
	If Busy Then Return
	Reason = "save"
	page.ShowWorking(Lang.T("Saving a copy of your data..."))
	Start(Path, WithDocuments)
End Sub

Private Sub Start (Path As String, WithDocuments As Boolean)
	Busy = True
	Dim folder As String = TemplateLibrary.NewWorkFolder
	Database.CopyTo(folder)
	'id|path of each batch whose documents still exist
	Dim outputs As List
	outputs.Initialize
	If WithDocuments Then
		Dim all As List = Database.ListOutputs
		For i = 0 To all.Size - 1
			Dim b As Map = all.Get(i)
			If DocumentStore.Exists(b.Get("folder")) Then outputs.Add(b.Get("id") & "|" & b.Get("folder"))
		Next
	End If
	native.RunMethod("save", Array(File.Combine(folder, "lotedoc.db"), TemplateLibrary.TemplatesFolder, outputs, Path))
End Sub

'First keeps a copy of what is there now, then puts the other in its place.
Public Sub Restore (Path As String)
	If Busy Then Return
	Reason = "restore"
	Source = Path
	page.ShowWorking(Lang.T("Restoring your data..."))
	Dim oldFormat As String = DateTime.DateFormat
	DateTime.DateFormat = "yyyy-MM-dd HH.mm.ss"
	SafeCopy = File.Combine(Database.DataFolder, "Before restore " & DateTime.Date(DateTime.Now) & ".zip")
	DateTime.DateFormat = oldFormat
	Start(SafeCopy, False)
End Sub

Private Sub Backup_Saved (Ok As Boolean)
	If Reason = "save" Then
		Busy = False
		page.CloseDialog
		If Ok Then
			page.ShowToast(Lang.T("Copy saved. Keep it on another disk or a flash drive."))
		Else
			page.ShowToast(Lang.T("The copy could not be saved. Check the space on the disk or choose another folder."))
		End If
		Return
	End If
	If Ok = False Then
		Finish(Lang.T("Nothing was changed: the current data could not be kept first. Check the space on the disk."))
		Return
	End If
	WorkFolder = TemplateLibrary.NewWorkFolder
	native.RunMethod("open", Array(Source, WorkFolder))
End Sub

Private Sub Backup_Opened (Ok As Boolean)
	Dim state As String = "bad"
	If Ok Then state = Database.CheckCopy(WorkFolder)
	If state <> "ok" Then
		'The copy of the current data is not needed
		File.Delete(SafeCopy, "")
		If state = "newer" Then
			Finish(Lang.T("This copy was made by a newer LoteDoc. Update LoteDoc first."))
		Else
			Finish(Lang.T("This file is not a LoteDoc copy, or it is damaged. Nothing was changed."))
		End If
		Return
	End If
	Database.Replace(WorkFolder, Array As String("pin_hash", "pin_salt", "pin_code", "documents_folder"))
	native.RunMethod("place", Array(WorkFolder, TemplateLibrary.TemplatesFolder, TemplateLibrary.DocumentsFolder))
End Sub

'Moved: id|path of the batches whose documents came in the copy and are in a new place.
Private Sub Backup_Placed (Moved As String, Ok As Boolean)
	If Moved <> "" Then
		Dim rows() As String = Regex.Split(CRLF, Moved)
		For i = 0 To rows.Length - 1
			Dim p As Int = rows(i).IndexOf("|")
			Dim id As Int = rows(i).SubString2(0, p)
			If DocumentStore.Exists(Database.GetBatch(id).Get("folder")) = False Then Database.SetOutput(id, rows(i).SubString(p + 1))
		Next
	End If
	Busy = False
	page.DataReplaced
	If Ok Then
		page.ShowToast(Lang.T("Your data was restored. What was here before is kept in the Data folder."))
	Else
		page.ShowToast(Lang.T("Restored, but some files could not be copied. What was here before is kept in the Data folder."))
	End If
End Sub

Private Sub Finish (Message As String)
	Busy = False
	page.CloseDialog
	page.ShowToast(Message)
End Sub

#If Java
private static final String MARK = "LoteDoc backup 1";

private void run(final Runnable work) {
	Thread t = new Thread(work);
	t.setDaemon(true);
	t.start();
}

private void raise(final String event, final Object... args) {
	javafx.application.Platform.runLater(() -> ba.raiseEventFromUI(this, event, args));
}

public void save(final String database, final String templates, final java.util.List<?> outputs, final String target) {
	final java.util.List<Object> batches = new java.util.ArrayList<Object>(outputs);
	run(() -> {
		boolean ok = false;
		java.io.File part = new java.io.File(target + ".part");
		try {
			try (java.util.zip.ZipOutputStream z = new java.util.zip.ZipOutputStream(new java.io.BufferedOutputStream(new java.io.FileOutputStream(part)))) {
				z.putNextEntry(new java.util.zip.ZipEntry("lotedoc.txt"));
				z.write(MARK.getBytes("UTF-8"));
				z.closeEntry();
				put(z, new java.io.File(database), "lotedoc.db");
				java.io.File[] files = new java.io.File(templates).listFiles();
				if (files != null) for (java.io.File f : files) if (f.isFile()) put(z, f, "Templates/" + f.getName());
				for (Object o : batches) {
					String s = String.valueOf(o);
					int p = s.indexOf('|');
					java.io.File f = new java.io.File(s.substring(p + 1));
					String place = "Documents/" + s.substring(0, p) + "/" + f.getName();
					if (f.isFile()) put(z, f, place);
					else if (f.isDirectory()) for (java.io.File d : f.listFiles()) if (d.isFile()) put(z, d, place + "/" + d.getName());
				}
			}
			java.nio.file.Files.move(part.toPath(), java.nio.file.Paths.get(target), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
			ok = true;
		} catch (Exception e) {
			e.printStackTrace();
			part.delete();
		}
		raise("backup_saved", ok);
	});
}

private static void put(java.util.zip.ZipOutputStream z, java.io.File f, String name) throws java.io.IOException {
	java.util.zip.ZipEntry e = new java.util.zip.ZipEntry(name);
	e.setTime(f.lastModified());
	z.putNextEntry(e);
	java.nio.file.Files.copy(f.toPath(), z);
	z.closeEntry();
}

public void open(final String path, final String folder) {
	run(() -> {
		boolean ok = false;
		try (java.util.zip.ZipFile z = new java.util.zip.ZipFile(path)) {
			java.util.zip.ZipEntry mark = z.getEntry("lotedoc.txt");
			if (mark != null && z.getEntry("lotedoc.db") != null && new String(z.getInputStream(mark).readAllBytes(), "UTF-8").startsWith("LoteDoc backup")) {
				java.nio.file.Path root = new java.io.File(folder).toPath().toAbsolutePath().normalize();
				java.util.Enumeration<? extends java.util.zip.ZipEntry> all = z.entries();
				while (all.hasMoreElements()) {
					java.util.zip.ZipEntry e = all.nextElement();
					if (e.isDirectory()) continue;
					java.nio.file.Path to = root.resolve(e.getName()).normalize();
					//Nothing is written outside the folder
					if (!to.startsWith(root)) throw new java.io.IOException("Wrong name in the ZIP");
					java.nio.file.Files.createDirectories(to.getParent());
					try (java.io.InputStream in = z.getInputStream(e)) { java.nio.file.Files.copy(in, to); }
					to.toFile().setLastModified(e.getTime());
				}
				ok = true;
			}
		} catch (Exception e) {
			e.printStackTrace();
		}
		raise("backup_opened", ok);
	});
}

//Templates take the place of the ones that are there. Documents never replace others: a folder that exists is left as it is.
public void place(final String from, final String templates, final String documents) {
	run(() -> {
		boolean ok = true;
		StringBuilder moved = new StringBuilder();
		try {
			java.io.File[] files = new java.io.File(from, "Templates").listFiles();
			if (files != null) {
				java.util.Set<String> names = new java.util.HashSet<String>();
				for (java.io.File f : files) {
					names.add(f.getName());
					copy(f, new java.io.File(templates, f.getName()));
				}
				for (java.io.File f : new java.io.File(templates).listFiles()) if (f.isFile() && !names.contains(f.getName())) f.delete();
			}
			java.io.File[] ids = new java.io.File(from, "Documents").listFiles();
			if (ids != null) for (java.io.File id : ids) for (java.io.File f : id.listFiles()) {
				java.io.File to = new java.io.File(documents, f.getName());
				if (!to.exists()) {
					if (f.isDirectory()) {
						to.mkdirs();
						for (java.io.File d : f.listFiles()) copy(d, new java.io.File(to, d.getName()));
					} else copy(f, to);
				}
				if (moved.length() > 0) moved.append("\n");
				moved.append(id.getName()).append("|").append(to.getPath());
			}
		} catch (Exception e) {
			e.printStackTrace();
			ok = false;
		}
		raise("backup_placed", moved.toString(), ok);
	});
}

private static void copy(java.io.File from, java.io.File to) throws java.io.IOException {
	java.nio.file.Files.copy(from.toPath(), to.toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING, java.nio.file.StandardCopyOption.COPY_ATTRIBUTES);
}
#End If
