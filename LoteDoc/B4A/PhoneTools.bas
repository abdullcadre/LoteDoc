B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Android only: choosing files, and opening, sharing, saving and printing the documents.
Sub Class_Globals
	Private native As JavaObject
	Private mTarget As Object
End Sub

'Target receives File_Picked(folder, name), with name empty if nothing was chosen, and Files_Saved(count), -1 if it failed.
Public Sub Initialize (Target As Object)
	mTarget = Target
	native = Me
End Sub

'Opens the file chooser of Android, in Downloads and only with the files of this kind. The chosen file is copied to Folder with its own name.
'Kind: any, template, excel or import (template too).
Public Sub Pick (Folder As String, Kind As String)
	native.RunMethod("pick", Array(Folder, Kind))
End Sub

'Returns False if there is no app for this kind of file.
Public Sub Open (Path As String) As Boolean
	Return native.RunMethod("open", Array(Path))
End Sub

Public Sub Share (Paths As List)
	native.RunMethod("share", Array(Paths))
End Sub

'Copies to the Downloads folder of the phone, inside LoteDoc.
Public Sub Download (Paths As List)
	native.RunMethod("download", Array(Paths))
End Sub

'Android asks for the printer.
Public Sub PrintPdf (Path As String, Title As String)
	native.RunMethod("print", Array(Path, Title))
End Sub

Public Sub CopyText (Text As String)
	native.RunMethod("copyText", Array(Text))
End Sub

'Colours behind the app, at the top and bottom of the screen.
Public Sub SetBars (Color As Int, Dark As Boolean)
	native.RunMethod("setBars", Array(Color, Dark))
End Sub

Private Sub File_Picked (Folder As String, Name As String)
	CallSub3(mTarget, "File_Picked", Folder, Name)
End Sub

Private Sub Files_Saved (Count As Int)
	CallSub2(mTarget, "Files_Saved", Count)
End Sub

#If Java
private anywheresoftware.b4a.IOnActivityResult waiting;

private void raise(final String event, final Object... args) {
	new android.os.Handler(android.os.Looper.getMainLooper()).post(new Runnable() { public void run() { ba.raiseEventFromUI(phonetools.this, event, args); } });
}

private android.app.Activity activity() { return getActivityBA().activity; }

public void pick(final String folder, String kind) {
	android.content.Intent i = new android.content.Intent(android.content.Intent.ACTION_OPEN_DOCUMENT);
	i.addCategory(android.content.Intent.CATEGORY_OPENABLE);
	java.util.List<String> types = new java.util.ArrayList<String>();
	if (!kind.equals("excel")) for (String n : new String[] { ".pptx", ".docx", ".html" }) types.add(typeOf(n));
	if (kind.equals("any") || kind.equals("excel")) {
		types.add(typeOf(".xlsx"));
		//Some apps give this type to every Excel file
		types.add("application/vnd.ms-excel");
	}
	i.setType("*/*");
	i.putExtra(android.content.Intent.EXTRA_MIME_TYPES, types.toArray(new String[0]));
	//Otherwise it opens in the recent files, which are mostly pictures
	i.putExtra(android.provider.DocumentsContract.EXTRA_INITIAL_URI, android.provider.DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:Download"));
	waiting = new anywheresoftware.b4a.IOnActivityResult() {
		public void ResultArrived(int result, android.content.Intent answer) {
			final android.net.Uri uri = result == android.app.Activity.RESULT_OK && answer != null ? answer.getData() : null;
			if (uri == null) { raise("file_picked", folder, ""); return; }
			new Thread(new Runnable() {
				public void run() {
					String name = "";
					android.content.ContentResolver r = anywheresoftware.b4a.BA.applicationContext.getContentResolver();
					try (android.database.Cursor c = r.query(uri, new String[] { android.provider.OpenableColumns.DISPLAY_NAME }, null, null, null)) {
						if (c != null && c.moveToFirst() && c.getString(0) != null) name = c.getString(0);
					} catch (Exception e) {
						e.printStackTrace();
					}
					if (name.length() == 0) name = String.valueOf(uri.getLastPathSegment());
					name = name.replaceAll("[\\\\/:*?\"<>|]", "_");
					try (java.io.InputStream in = r.openInputStream(uri)) {
						java.nio.file.Files.copy(in, new java.io.File(folder, name).toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
					} catch (Exception e) {
						e.printStackTrace();
						name = "";
					}
					raise("file_picked", folder, name);
				}
			}).start();
		}
	};
	getActivityBA().startActivityForResult(waiting, i);
}

private static String typeOf(String name) {
	String n = name.toLowerCase();
	if (n.endsWith(".pdf")) return "application/pdf";
	if (n.endsWith(".png")) return "image/png";
	if (n.endsWith(".zip")) return "application/zip";
	if (n.endsWith(".html") || n.endsWith(".htm")) return "text/html";
	if (n.endsWith(".docx")) return "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
	if (n.endsWith(".pptx")) return "application/vnd.openxmlformats-officedocument.presentationml.presentation";
	if (n.endsWith(".xlsx")) return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
	return "application/octet-stream";
}

private static android.net.Uri uriOf(String path) {
	return new android.net.Uri.Builder().scheme("content").authority(anywheresoftware.b4a.BA.applicationContext.getPackageName() + ".files").appendPath(path).build();
}

public boolean open(String path) {
	android.content.Intent i = new android.content.Intent(android.content.Intent.ACTION_VIEW);
	i.setDataAndType(uriOf(path), typeOf(path));
	i.addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION);
	try {
		activity().startActivity(i);
		return true;
	} catch (android.content.ActivityNotFoundException e) {
		return false;
	}
}

public void share(java.util.List<?> paths) {
	java.util.ArrayList<android.net.Uri> all = new java.util.ArrayList<android.net.Uri>();
	String type = null;
	android.content.ClipData clip = null;
	for (Object p : paths) {
		android.net.Uri u = uriOf(String.valueOf(p));
		all.add(u);
		String t = typeOf(String.valueOf(p));
		type = type == null || type.equals(t) ? t : "*/*";
		//The other app may only read the files that are in the clip
		if (clip == null) clip = new android.content.ClipData("LoteDoc", new String[] { t }, new android.content.ClipData.Item(u));
		else clip.addItem(new android.content.ClipData.Item(u));
	}
	if (all.isEmpty()) return;
	android.content.Intent i = new android.content.Intent(all.size() == 1 ? android.content.Intent.ACTION_SEND : android.content.Intent.ACTION_SEND_MULTIPLE);
	i.setType(type);
	if (all.size() == 1) i.putExtra(android.content.Intent.EXTRA_STREAM, all.get(0));
	else i.putParcelableArrayListExtra(android.content.Intent.EXTRA_STREAM, all);
	i.setClipData(clip);
	i.addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION);
	activity().startActivity(android.content.Intent.createChooser(i, null));
}

public void download(java.util.List<?> paths) {
	final java.util.List<Object> copy = new java.util.ArrayList<Object>(paths);
	new Thread(new Runnable() {
		public void run() {
			int n = 0;
			try {
				//Before Android 10 this needs a permission; sharing does the same without it
				if (android.os.Build.VERSION.SDK_INT < 29) throw new java.io.IOException("Needs Android 10");
				android.content.ContentResolver r = anywheresoftware.b4a.BA.applicationContext.getContentResolver();
				for (Object p : copy) {
					java.io.File f = new java.io.File(String.valueOf(p));
					android.content.ContentValues v = new android.content.ContentValues();
					v.put("_display_name", f.getName());
					v.put("mime_type", typeOf(f.getName()));
					v.put("relative_path", "Download/LoteDoc/" + (copy.size() > 1 ? f.getParentFile().getName() : ""));
					android.net.Uri u = r.insert(android.net.Uri.parse("content://media/external/downloads"), v);
					try (java.io.OutputStream o = r.openOutputStream(u)) { java.nio.file.Files.copy(f.toPath(), o); }
					n++;
				}
			} catch (Exception e) {
				e.printStackTrace();
				if (n == 0) n = -1;
			}
			raise("files_saved", n);
		}
	}).start();
}

public void print(final String path, final String title) {
	android.print.PrintManager m = (android.print.PrintManager) activity().getSystemService(android.content.Context.PRINT_SERVICE);
	m.print(title, new android.print.PrintDocumentAdapter() {
		public void onLayout(android.print.PrintAttributes o, android.print.PrintAttributes n, android.os.CancellationSignal c, LayoutResultCallback back, android.os.Bundle b) {
			if (c.isCanceled()) back.onLayoutCancelled();
			else back.onLayoutFinished(new android.print.PrintDocumentInfo.Builder(title + ".pdf").setContentType(android.print.PrintDocumentInfo.CONTENT_TYPE_DOCUMENT).build(), !n.equals(o));
		}
		public void onWrite(android.print.PageRange[] pages, android.os.ParcelFileDescriptor to, android.os.CancellationSignal c, WriteResultCallback back) {
			try (java.io.OutputStream o = new java.io.FileOutputStream(to.getFileDescriptor())) {
				java.nio.file.Files.copy(new java.io.File(path).toPath(), o);
				back.onWriteFinished(new android.print.PageRange[] { android.print.PageRange.ALL_PAGES });
			} catch (java.io.IOException e) {
				back.onWriteFailed(e.getMessage());
			}
		}
	}, null);
}

public void copyText(String text) {
	android.content.ClipboardManager c = (android.content.ClipboardManager) activity().getSystemService(android.content.Context.CLIPBOARD_SERVICE);
	c.setPrimaryClip(android.content.ClipData.newPlainText("LoteDoc", text));
}

public void setBars(int color, boolean dark) {
	android.view.Window w = activity().getWindow();
	w.getDecorView().setBackgroundColor(color);
	int light = android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR | android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR;
	int now = w.getDecorView().getSystemUiVisibility();
	w.getDecorView().setSystemUiVisibility(dark ? now & ~light : now | light);
}

//Lets the app that the user chose read one document, and nothing else. Declared in the manifest.
public static class Files extends android.content.ContentProvider {
	private java.io.File file(android.net.Uri u) throws java.io.FileNotFoundException {
		try {
			java.io.File f = new java.io.File(u.getLastPathSegment()).getCanonicalFile(), root = getContext().getFilesDir().getCanonicalFile();
			if (f.getPath().startsWith(root.getPath() + "/") && f.isFile()) return f;
		} catch (java.io.IOException e) {
			e.printStackTrace();
		}
		throw new java.io.FileNotFoundException(String.valueOf(u));
	}
	public boolean onCreate() { return true; }
	public String getType(android.net.Uri u) { return typeOf(String.valueOf(u.getLastPathSegment())); }
	public android.os.ParcelFileDescriptor openFile(android.net.Uri u, String mode) throws java.io.FileNotFoundException {
		return android.os.ParcelFileDescriptor.open(file(u), android.os.ParcelFileDescriptor.MODE_READ_ONLY);
	}
	public android.database.Cursor query(android.net.Uri u, String[] wanted, String s, String[] a, String o) {
		android.database.MatrixCursor c = new android.database.MatrixCursor(new String[] { "_display_name", "_size" });
		try {
			java.io.File f = file(u);
			c.addRow(new Object[] { f.getName(), f.length() });
		} catch (java.io.FileNotFoundException e) {
			//An empty answer
		}
		return c;
	}
	public android.net.Uri insert(android.net.Uri u, android.content.ContentValues v) { return null; }
	public int delete(android.net.Uri u, String s, String[] a) { return 0; }
	public int update(android.net.Uri u, android.content.ContentValues v, String s, String[] a) { return 0; }
}
#End If
