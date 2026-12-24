B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'PC only: asks GitHub which is the latest published version, and installs it when the user asks.
'Only checks when the About section opens, and sends nothing about the user.
Sub Class_Globals
	Private native As JavaObject
	Private mTarget As Object
	'"" (not asked yet), checking, current, new, none (nothing published yet) or failed;
	'after Update: downloading, then ready
	Public State As String
	Public Latest As String
	Public Percent As Int
	Private tagName As String
	Private mFile As String
End Sub

'Target receives Update_Changed("") when the answer arrives.
Public Sub Initialize (Target As Object)
	mTarget = Target
	native = Me
End Sub

'An answer is good until the app closes; after a failure it asks again.
Public Sub Check
	If State <> "" And State <> "none" And State <> "failed" Then Return
	State = "checking"
	native.RunMethod("check", Array(Theme.RELEASES_PAGE))
End Sub

'Address: page that GitHub answers with, such as .../releases/tag/v1.0.0
Private Sub Version_Found (Address As String)
	If Address.Contains("/releases/tag/") Then
		tagName = Address.SubString(Address.LastIndexOf("/") + 1)
		Latest = tagName
		If Latest.ToLowerCase.StartsWith("v") Then Latest = Latest.SubString(1)
		State = "current"
		If native.RunMethod("isNewer", Array(Latest, Theme.APP_VERSION)) = True Then State = "new"
	Else If Address.EndsWith("/releases") Then
		State = "none"
	Else
		State = "failed"
	End If
	CallSub2(mTarget, "Update_Changed", "")
End Sub

'Only the finished program can replace itself; when it runs from B4J there is nothing to replace.
Public Sub CanInstall As Boolean
	Return native.RunMethod("canInstall", Null)
End Sub

'Target receives Update_Progress(percent) and, at the end, Update_Downloaded(ok, cancelled, missing or failed).
Public Sub Download
	If State <> "new" Then Return
	State = "downloading"
	Percent = 0
	mFile = File.Combine(TemplateLibrary.TempFolder, "LoteDoc.exe")
	'The file may have been published with the version in its name
	Dim folder As String = Theme.RELEASES_FILES & tagName & "/"
	native.RunMethod("download", Array(folder & "LoteDoc.exe " & folder & "LoteDoc" & Latest & ".exe " & folder & "LoteDoc-" & Latest & ".exe", mFile))
End Sub

Public Sub Cancel
	native.RunMethod("cancel", Null)
End Sub

Private Sub Download_Progress (Value As Int)
	Percent = Value
	CallSub2(mTarget, "Update_Progress", Value)
End Sub

Private Sub Download_Done (Result As String)
	State = "new"
	If Result = "ok" Then State = "ready"
	CallSub2(mTarget, "Update_Downloaded", Result)
End Sub

'Starts the new LoteDoc.exe, which waits for this one to close. The caller closes the app when it returns True.
Public Sub Install As Boolean
	Return native.RunMethod("install", Array(mFile))
End Sub

#If Java
//Folder of the program: the Java that runs the finished app is inside it.
private static java.io.File home() {
	return new java.io.File(System.getProperty("java.home"));
}

public static boolean canInstall() {
	return new java.io.File(home(), "LoteDoc.exe").isFile();
}

private volatile boolean stopped;

public void cancel() {
	stopped = true;
}

//Addresses: separated by spaces; uses the first one that exists.
public void download(final String addresses, final String target) {
	stopped = false;
	Thread t = new Thread(() -> {
		String result = "failed";
		java.io.File part = new java.io.File(target + ".part");
		try {
			System.setProperty("java.net.useSystemProxies", "true");
			java.net.HttpURLConnection c = null;
			int code = 404;
			for (String address : addresses.split(" ")) {
				c = (java.net.HttpURLConnection) new java.net.URL(address).openConnection();
				c.setConnectTimeout(15000);
				c.setReadTimeout(30000);
				c.setRequestProperty("User-Agent", "LoteDoc");
				code = c.getResponseCode();
				if (code != 404 || stopped) break;
			}
			if (code == 404) result = "missing";
			if (code == 200) {
				long size = c.getContentLengthLong(), done = 0;
				int shown = 0;
				byte[] piece = new byte[65536];
				boolean program = false;
				try (java.io.InputStream from = c.getInputStream(); java.io.OutputStream to = new java.io.FileOutputStream(part)) {
					for (int n; !stopped && (n = from.read(piece)) > 0; ) {
						if (done == 0) program = n > 1 && piece[0] == 'M' && piece[1] == 'Z';
						to.write(piece, 0, n);
						done += n;
						final int percent = size > 0 ? (int) (done * 100 / size) : 0;
						if (percent != shown) {
							shown = percent;
							javafx.application.Platform.runLater(() -> ba.raiseEventFromUI(this, "download_progress", percent));
						}
					}
				}
				//An incomplete file, or a page instead of the program, is never installed
				if (!stopped && program && size > 0 && done == size) {
					java.nio.file.Files.move(part.toPath(), java.nio.file.Paths.get(target), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
					result = "ok";
				}
			}
			c.disconnect();
		} catch (Exception e) {
			//No internet, or no space on the disk: the section says that it failed
		}
		if (stopped) result = "cancelled";
		part.delete();
		final String end = result;
		javafx.application.Platform.runLater(() -> ba.raiseEventFromUI(this, "download_done", end));
	});
	t.setDaemon(true);
	t.start();
}

//The new file takes the place of the LoteDoc.exe that the user opens. In the ZIP version there is none, and it only
//replaces the files in the folder. See portable.cs for --update.
public static boolean install(String downloaded) {
	java.io.File run = new java.io.File(downloaded);
	String opened = System.getenv("LOTEDOC_EXE");
	java.io.File old = opened == null ? new java.io.File(home().getParentFile(), "LoteDoc.exe") : new java.io.File(opened);
	if (old.isFile() && new java.io.File(home(), "portable.txt").isFile()) {
		try {
			java.nio.file.Files.move(run.toPath(), old.toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
			run = old;
		} catch (Exception e) {
			//No permission to write there: runs from where it is
		}
	}
	try {
		new ProcessBuilder(run.getPath(), "--update", String.valueOf(ProcessHandle.current().pid()), home().getPath())
			.directory(run.getParentFile())
			.redirectErrorStream(true)
			.redirectOutput(ProcessBuilder.Redirect.DISCARD)
			.start();
		return true;
	} catch (Exception e) {
		return false;
	}
}

//The page of the latest version redirects to the page of its tag, so there is nothing to download or read.
public void check(final String page) {
	Thread t = new Thread(() -> {
		String found = "";
		try {
			System.setProperty("java.net.useSystemProxies", "true");
			java.net.HttpURLConnection c = (java.net.HttpURLConnection) new java.net.URL(page).openConnection();
			c.setInstanceFollowRedirects(false);
			c.setConnectTimeout(8000);
			c.setReadTimeout(8000);
			c.setRequestMethod("HEAD");
			c.setRequestProperty("User-Agent", "LoteDoc");
			String to = c.getHeaderField("Location");
			if (c.getResponseCode() / 100 == 3 && to != null) found = java.net.URLDecoder.decode(to, "UTF-8");
			c.disconnect();
		} catch (Exception e) {
			//No internet is normal: the section says that it could not check
		}
		final String result = found;
		javafx.application.Platform.runLater(() -> ba.raiseEventFromUI(this, "version_found", result));
	});
	t.setDaemon(true);
	t.start();
}

//Compares number by number: 0.10.0 is newer than 0.9.0. What comes after a hyphen does not count.
public static boolean isNewer(String a, String b) {
	String[] x = a.split("-")[0].split("\\."), y = b.split("-")[0].split("\\.");
	for (int i = 0; i < Math.max(x.length, y.length); i++) {
		int p = number(x, i), q = number(y, i);
		if (p != q) return p > q;
	}
	return false;
}

private static int number(String[] parts, int i) {
	String s = i < parts.length ? parts[i].replaceAll("\\D", "") : "";
	return s.length() == 0 || s.length() > 8 ? 0 : Integer.parseInt(s);
}
#End If
