B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'PC only: converts documents to PDF and joins several PDF files into one for printing.
'Edge or Chrome make the PDF. PowerPoint and Word files are drawn by OfficePages, or, if the user chooses the automatic mode, by LibreOffice
'or Microsoft Office when they are installed.
Sub Class_Globals
	Private native As JavaObject
	Private mTarget As Object
End Sub

'Target receives Pdf_Progress(done), Pdf_Finished(done), Pdf_Joined(path), Pdf_Thumbnail(id)
'and Pdf_Page(id, boxes).
Public Sub Initialize (Target As Object)
	mTarget = Target
	native = Me
	Dim pages As OfficePages
	pages.Initialize
	native.RunMethod("prepare", Array(pages.Maker, pages.Checker, "own" = Database.GetSetting("pdf_engine", "own")))
End Sub

'If LoteDoc itself will draw the pages of this format.
Public Sub IsOwn (Format As String) As Boolean
	Dim other As Boolean = native.RunMethod("hasProgram", Array(Format))
	Return Format <> "HTML" And other = False
End Sub

Public Sub CanConvert (Format As String) As Boolean
	Return native.RunMethod("canConvert", Array(Format))
End Sub

'Every file gives a .pdf with the same name beside it. Names must be plain, such as 0001.docx.
'CacheFolder keeps the converter profiles, which make the next conversions faster.
Public Sub Convert (Paths As List, Format As String, CacheFolder As String)
	native.RunMethod("convert", Array(Paths, Format, CacheFolder))
End Sub

Public Sub Cancel
	native.RunMethod("cancel", Null)
End Sub

Public Sub Join (Paths As List, Target As String)
	JoinSheets(Paths, Target, 1, 1)
End Sub

'Copies of each document, and 1, 2 or 4 pages in each A4 sheet.
Public Sub JoinSheets (Paths As List, Target As String, Copies As Int, PerSheet As Int)
	native.RunMethod("join", Array(Paths, Target, Copies, PerSheet))
End Sub

'Every file gives a .png with the same name beside it, and _p2.png, _p3.png... if it has more pages.
'Uses the events of Convert.
Public Sub Pictures (Paths As List, Format As String, CacheFolder As String)
	native.RunMethod("pictures", Array(Paths, Format, CacheFolder))
End Sub

'Writes an HTML page with a picture made by Pictures, in its real size, to print it with the other documents.
Public Sub WrapPicture (FileName As String, Target As String)
	native.RunMethod("wrapPicture", Array(FileName, Target))
End Sub

'Makes a small picture of the first page, one template at a time. The event gives -Id if it was not possible.
Public Sub Thumbnail (Id As Int, Path As String, Format As String, Target As String, CacheFolder As String)
	native.RunMethod("thumbnail", Array(Id, Path, Format, Target, CacheFolder))
End Sub

'For the template editor: picture of the first page, and where each text is. MarkedPath is the copy made by Engine.MarkTexts.
'The event gives Id and, for each text found, index,left,top,width,height in ten-thousandths of the page, separated by ";".
'Boxes is empty if it was not possible. Only the last request is answered.
Public Sub DrawPage (Id As Int, Path As String, MarkedPath As String, Format As String, Target As String, CacheFolder As String)
	native.RunMethod("drawPage", Array(Id, Path, MarkedPath, Format, Target, CacheFolder))
End Sub

'Opens the browser in the background, so that the first page of the editor does not wait for it.
Public Sub Warm (CacheFolder As String)
	native.RunMethod("warm", Array(CacheFolder))
End Sub

'If the first page can be shown on this computer.
Public Sub CanDraw (Format As String) As Boolean
	Return native.RunMethod("canDraw", Array(Format))
End Sub

Private Sub Pdf_Page (Id As Int, Boxes As String)
	CallSub3(mTarget, "Pdf_Page", Id, Boxes)
End Sub

Private Sub Pdf_Thumbnail (Id As Int)
	CallSub2(mTarget, "Pdf_Thumbnail", Id)
End Sub

Private Sub Pdf_Progress (Done As Int)
	CallSub2(mTarget, "Pdf_Progress", Done)
End Sub

Private Sub Pdf_Finished (Done As Int)
	CallSub2(mTarget, "Pdf_Finished", Done)
End Sub

Private Sub Pdf_Joined (Path As String)
	CallSub2(mTarget, "Pdf_Joined", Path)
End Sub

#If Java
//Two LibreOffice processes cannot share a profile
private static final Object OFFICE = new Object();
private static final java.util.concurrent.ExecutorService THUMBS = java.util.concurrent.Executors.newSingleThreadExecutor(r -> {
	Thread t = new Thread(r);
	t.setDaemon(true);
	return t;
});
//The editor does not wait for the thumbnails
private static final java.util.concurrent.ExecutorService EDITOR = java.util.concurrent.Executors.newSingleThreadExecutor(r -> {
	Thread t = new Thread(r);
	t.setDaemon(true);
	return t;
});
private volatile boolean cancelled;
private volatile Process running;

private static boolean windows() { return System.getProperty("os.name").toLowerCase().startsWith("win"); }

private static String firstThatExists(String... paths) {
	for (String p : paths) if (p != null && new java.io.File(p).isFile()) return p;
	return "";
}

private static String inPrograms(String tail) {
	return firstThatExists(System.getenv("ProgramFiles") + tail, System.getenv("ProgramFiles(x86)") + tail,
		System.getenv("ProgramW6432") + tail, System.getenv("LOCALAPPDATA") + tail);
}

//LibreOffice, or empty
public static String findLibreOffice() {
	if (!windows()) return firstThatExists("/usr/bin/soffice", "/Applications/LibreOffice.app/Contents/MacOS/soffice");
	String p = inPrograms("\\LibreOffice\\program\\soffice.com");
	return p.length() > 0 ? p : inPrograms("\\LibreOffice\\program\\soffice.exe");
}

//Microsoft Office, only used when there is no LibreOffice
public static boolean hasOffice(String format) {
	if (!windows()) return false;
	String exe = format.equals("PPTX") ? "POWERPNT.EXE" : "WINWORD.EXE";
	for (String v : new String[] { "16", "15" })
		for (String r : new String[] { "\\Microsoft Office\\root\\Office" + v + "\\", "\\Microsoft Office\\Office" + v + "\\" })
			if (inPrograms(r + exe).length() > 0) return true;
	return false;
}

//Edge or Chrome, for the HTML templates
public static String findBrowser() {
	if (!windows()) return firstThatExists("/usr/bin/google-chrome", "/usr/bin/microsoft-edge", "/usr/bin/chromium");
	String p = inPrograms("\\Microsoft\\Edge\\Application\\msedge.exe");
	return p.length() > 0 ? p : inPrograms("\\Google\\Chrome\\Application\\chrome.exe");
}

//Draws a PowerPoint or Word file as HTML (see OfficePages)
private static volatile java.util.function.BiFunction<java.util.List<String>, String, int[]> maker;
private static volatile java.util.function.Predicate<String> incomplete;
private static volatile boolean ownOnly;

public static void prepare(Object pages, Object checker, boolean own) {
	incomplete = (java.util.function.Predicate<String>) checker;
	maker = (java.util.function.BiFunction<java.util.List<String>, String, int[]>) pages;
	ownOnly = own;
}

//If there is another program for this format, and it may be used
public static boolean hasProgram(String format) {
	return !ownOnly && !format.equals("HTML") && (findLibreOffice().length() > 0 || hasOffice(format));
}

public static boolean canConvert(String format) {
	return findBrowser().length() > 0 || hasProgram(format);
}

private static java.io.File pdfOf(java.io.File f) {
	String n = f.getName();
	return new java.io.File(f.getParentFile(), n.substring(0, n.lastIndexOf('.')) + ".pdf");
}

private static int ready(java.util.List<java.io.File> files) {
	int n = 0;
	for (java.io.File f : files) if (pdfOf(f).length() > 0) n++;
	return n;
}

private static Process start(java.util.List<String> command) throws java.io.IOException {
	java.lang.ProcessBuilder b = new java.lang.ProcessBuilder(command);
	b.redirectErrorStream(true);
	b.redirectOutput(java.lang.ProcessBuilder.Redirect.DISCARD);
	return b.start();
}

private void raise(final String event, final Object... args) {
	javafx.application.Platform.runLater(() -> ba.raiseEventFromUI(this, event, args));
}

//Converts in the background. Each file gives a .pdf beside it.
//Events: pdf_progress(done) and pdf_finished(done).
public void convert(final java.util.List<?> paths, final String format, final String workFolder) {
	final java.util.List<java.io.File> files = new java.util.ArrayList<java.io.File>();
	for (Object p : paths) files.add(new java.io.File(String.valueOf(p)));
	cancelled = false;
	Thread t = new Thread(() -> {
		try {
			if (format.equals("HTML")) withBrowser(files, workFolder);
			else {
				if (hasProgram(format)) {
					if (findLibreOffice().length() > 0) withLibreOffice(files, workFolder);
					else withOffice(files, format);
				}
				//Also the ones that the other program could not do
				withPages(files, workFolder);
			}
		} catch (Exception e) {
			e.printStackTrace();
		}
		raise("pdf_finished", ready(files));
	});
	t.setDaemon(true);
	t.start();
}

//One picture for each page
public void pictures(final java.util.List<?> paths, final String format, final String cache) {
	final java.util.List<java.io.File> files = new java.util.ArrayList<java.io.File>();
	for (Object p : paths) files.add(new java.io.File(String.valueOf(p)));
	cancelled = false;
	Thread t = new Thread(() -> {
		int done = 0;
		for (java.io.File f : files) {
			if (cancelled) break;
			try {
				if (picturesOf(f, format, cache)) done++;
			} catch (Exception e) {
				e.printStackTrace();
			}
			raise("pdf_progress", done);
		}
		raise("pdf_finished", done);
	});
	t.setDaemon(true);
	t.start();
}

private static final int PICTURE_SCALE = 2;

private static boolean picturesOf(java.io.File file, String format, String cache) throws Exception {
	String base = file.getPath().replaceAll("\\.\\w+$", "");
	boolean html = format.equals("HTML");
	java.io.File page = html ? file : new java.io.File(file.getPath() + ".html");
	try {
		int[] size = html ? pageSize(new String(java.nio.file.Files.readAllBytes(file.toPath()), "UTF-8")) : maker.apply(java.util.Arrays.asList(file.getPath()), page.getPath());
		if (size == null) return false;
		java.util.List<byte[]> png = LIVE.pages(page.toPath().toUri().toString(), size[0], size[1], html, new java.io.File(cache, "browser_profile_live"));
		if (png == null) {
			//Without the open browser there is only the first page
			java.awt.image.BufferedImage[] one = browserPages(new java.io.File[] { file }, format, cache, "browser_profile_thumb", PICTURE_SCALE);
			if (one == null) return false;
			java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
			javax.imageio.ImageIO.write(one[0], "png", o);
			png = java.util.Arrays.asList(o.toByteArray());
		}
		for (int i = png.size() - 1; i >= 0; i--) java.nio.file.Files.write(java.nio.file.Paths.get(base + (i == 0 ? "" : "_p" + (i + 1)) + ".png"), withSize(png.get(i)));
		return true;
	} finally {
		if (!html) page.delete();
	}
}

//Writes in the PNG how many pixels make a metre, so that it prints in the size of the page.
private static byte[] withSize(byte[] png) throws java.io.IOException {
	int perMetre = (int) Math.round(96 * PICTURE_SCALE / 0.0254);
	java.nio.ByteBuffer chunk = java.nio.ByteBuffer.allocate(21);
	chunk.putInt(9).put("pHYs".getBytes("ISO-8859-1")).putInt(perMetre).putInt(perMetre).put((byte) 1);
	java.util.zip.CRC32 crc = new java.util.zip.CRC32();
	crc.update(chunk.array(), 4, 13);
	chunk.putInt((int) crc.getValue());
	//8 bytes of signature and 25 of the first block
	java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
	o.write(png, 0, 33);
	o.write(chunk.array());
	o.write(png, 33, png.length - 33);
	return o.toByteArray();
}

public static void wrapPicture(String picture, String target) throws Exception {
	java.awt.image.BufferedImage i = javax.imageio.ImageIO.read(new java.io.File(picture));
	double w = i.getWidth() / (96.0 * PICTURE_SCALE) * 25.4, h = i.getHeight() / (96.0 * PICTURE_SCALE) * 25.4;
	String html = String.format(java.util.Locale.ROOT, "<!DOCTYPE html><meta charset=\"utf-8\"><style>@page{size:%.2fmm %.2fmm;margin:0}body{margin:0}img{display:block;width:%.2fmm;height:%.2fmm}</style><img src=\"%s\">",
		w, h, w, h - 0.3, new java.io.File(picture).toPath().toUri());
	java.nio.file.Files.write(java.nio.file.Paths.get(target), html.getBytes("UTF-8"));
}

public void cancel() {
	cancelled = true;
	Process p = running;
	if (p != null) {
		p.descendants().forEach(c -> c.destroy());
		p.destroy();
	}
}

//Waits for the process and reports how many files are ready.
private void follow(Process p, java.util.List<java.io.File> all, int seconds) throws Exception {
	running = p;
	long limit = System.currentTimeMillis() + seconds * 1000L;
	while (!p.waitFor(300, java.util.concurrent.TimeUnit.MILLISECONDS)) {
		raise("pdf_progress", ready(all));
		if (cancelled || System.currentTimeMillis() > limit) {
			p.descendants().forEach(c -> c.destroyForcibly());
			p.destroyForcibly();
			break;
		}
	}
	running = null;
	raise("pdf_progress", ready(all));
}

private void withLibreOffice(java.util.List<java.io.File> files, String workFolder) throws Exception {
	//Its own profile, so it also works while the user has LibreOffice open
	String profile = "-env:UserInstallation=" + new java.io.File(workFolder, "office_profile").toPath().toUri();
	//Second round: one by one, only those that failed
	for (int size : new int[] { 20, 1 }) {
		java.util.List<java.io.File> missing = new java.util.ArrayList<java.io.File>();
		for (java.io.File f : files) if (pdfOf(f).length() == 0) missing.add(f);
		for (int i = 0; i < missing.size() && !cancelled; i += size) {
			java.util.List<java.io.File> part = missing.subList(i, Math.min(missing.size(), i + size));
			java.util.List<String> c = new java.util.ArrayList<String>(java.util.Arrays.asList(findLibreOffice(), profile, "--headless", "--norestore",
				"--convert-to", "pdf", "--outdir", part.get(0).getParent()));
			for (java.io.File f : part) c.add(f.getPath());
			synchronized (OFFICE) {
				if (!cancelled) follow(start(c), files, 120 + 10 * part.size());
			}
		}
	}
}

private void withPages(java.util.List<java.io.File> files, String workFolder) throws Exception {
	if (findBrowser().length() == 0) return;
	java.util.List<java.io.File> missing = new java.util.ArrayList<java.io.File>();
	for (java.io.File f : files) if (pdfOf(f).length() == 0) missing.add(f);
	//Many in the same HTML, because opening the browser is what takes longer. In the end, one by one, those that failed.
	for (int size : new int[] { 12, 1 }) {
		java.util.List<java.util.List<java.io.File>> parts = new java.util.ArrayList<java.util.List<java.io.File>>();
		for (int i = 0; i < missing.size(); i += size) parts.add(new java.util.ArrayList<java.io.File>(missing.subList(i, Math.min(missing.size(), i + size))));
		print(parts, files, workFolder);
		missing.removeIf(f -> pdfOf(f).length() > 0);
		if (missing.isEmpty() || cancelled) return;
	}
}

private void withBrowser(java.util.List<java.io.File> files, String workFolder) throws Exception {
	java.util.List<java.util.List<java.io.File>> parts = new java.util.ArrayList<java.util.List<java.io.File>>();
	for (java.io.File f : files) parts.add(java.util.Arrays.asList(f));
	print(parts, files, workFolder);
}

//Each part is printed at once. All: every file of this conversion, for the progress.
private void print(java.util.List<java.util.List<java.io.File>> parts, final java.util.List<java.io.File> all, final String workFolder) throws Exception {
	final java.util.concurrent.ConcurrentLinkedQueue<java.util.List<java.io.File>> queue = new java.util.concurrent.ConcurrentLinkedQueue<java.util.List<java.io.File>>(parts);
	java.util.List<Thread> workers = new java.util.ArrayList<Thread>();
	for (int w = 0; w < Math.min(3, parts.size()); w++) {
		final String profile = "--user-data-dir=" + new java.io.File(workFolder, "browser_profile_" + w).getPath();
		Thread t = new Thread(() -> {
			java.util.List<java.io.File> part;
			while (!cancelled && (part = queue.poll()) != null) {
				java.io.File first = part.get(0), page = first, pdf = pdfOf(first);
				boolean drawn = !first.getName().toLowerCase().matches(".*\\.html?");
				try {
					if (drawn) {
						java.util.List<String> paths = new java.util.ArrayList<String>();
						for (java.io.File f : part) paths.add(f.getPath());
						page = new java.io.File(first.getPath() + ".html");
						pdf = new java.io.File(first.getPath() + ".part");
						pdf.delete();
						if (maker.apply(paths, page.getPath()) == null) continue;
					}
					java.util.List<String> c = new java.util.ArrayList<String>(java.util.Arrays.asList(findBrowser(), "--headless=new", "--disable-gpu",
						"--no-first-run", "--disable-extensions", profile, "--no-pdf-header-footer", "--print-to-pdf=" + pdf.getPath()));
					if (!windows()) c.add("--no-sandbox");
					c.add(page.toPath().toUri().toString());
					Process p = start(c);
					if (!p.waitFor(60 + 3 * part.size(), java.util.concurrent.TimeUnit.SECONDS)) p.destroyForcibly();
					//On Windows the browser may finish writing just after its launcher ends
					for (int i = 0; i < 50 && !complete(pdf) && !cancelled; i++) Thread.sleep(100);
					if (drawn && complete(pdf)) separate(pdf, part);
				} catch (Exception e) {
					e.printStackTrace();
				} finally {
					if (drawn) {
						page.delete();
						pdf.delete();
					}
				}
				raise("pdf_progress", ready(all));
			}
		});
		t.setDaemon(true);
		t.start();
		workers.add(t);
	}
	for (Thread t : workers) t.join();
}

private static boolean complete(java.io.File pdf) throws java.io.IOException {
	if (pdf.length() < 100) return false;
	java.io.RandomAccessFile f = new java.io.RandomAccessFile(pdf, "r");
	try {
		byte[] b = new byte[32];
		f.seek(f.length() - b.length);
		f.readFully(b);
		return new String(b, "ISO-8859-1").contains("%%EOF");
	} finally { f.close(); }
}

//One PDF for each file. The title says how many pages each one has.
private static void separate(java.io.File pdf, java.util.List<java.io.File> files) throws Exception {
	Pdf p = new Pdf(java.nio.file.Files.readAllBytes(pdf.toPath()));
	java.util.regex.Matcher m = null;
	for (String v : p.text.values()) {
		m = java.util.regex.Pattern.compile("/Title\\s*\\((\\d+(?: \\d+)*)\\)").matcher(v);
		if (m.find()) break;
		m = null;
	}
	String[] counts = m == null ? new String[0] : m.group(1).split(" ");
	if (counts.length != files.size()) return;
	int from = 0;
	for (int i = 0; i < counts.length; i++) {
		int to = from + Integer.parseInt(counts[i]);
		Joiner j = new Joiner();
		j.from = from;
		j.to = to;
		j.add(p);
		//Written with another name, so that a file that exists is always complete
		java.io.File whole = pdfOf(files.get(i)), half = new java.io.File(whole.getPath() + ".half");
		if (j.pages == to - from && j.pages > 0) {
			j.save(half.getPath());
			half.renameTo(whole);
		}
		half.delete();
		from = to;
	}
}

private void withOffice(java.util.List<java.io.File> files, String format) throws Exception {
	StringBuilder s = new StringBuilder("$ErrorActionPreference='Continue'\n");
	boolean ppt = format.equals("PPTX");
	s.append(ppt ? "$a=New-Object -ComObject PowerPoint.Application\n" : "$a=New-Object -ComObject Word.Application\n$a.Visible=$false\n");
	for (java.io.File f : files) {
		String from = "'" + f.getPath().replace("'", "''") + "'", to = "'" + pdfOf(f).getPath().replace("'", "''") + "'";
		if (ppt) s.append("$d=$a.Presentations.Open(").append(from).append(",-1,0,0); $d.SaveAs(").append(to).append(",32); $d.Close()\n");
		else s.append("$d=$a.Documents.Open(").append(from).append(",$false,$true); $d.SaveAs([ref]").append(to).append(",[ref]17); $d.Close(0)\n");
	}
	s.append("$a.Quit()\n");
	java.io.File script = new java.io.File(files.get(0).getParentFile(), "convert.ps1");
	java.io.OutputStream o = new java.io.FileOutputStream(script);
	try { o.write(("\ufeff" + s).getBytes("UTF-8")); } finally { o.close(); }
	follow(start(java.util.Arrays.asList("powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", script.getPath())),
		files, 120 + 15 * files.size());
}

//---- Pictures of the templates
public void thumbnail(final int id, final String path, final String format, final String target, final String cache) {
	THUMBS.submit(() -> {
		boolean ok = false;
		try {
			ok = makeThumbnail(new java.io.File(path), format, new java.io.File(target), cache);
		} catch (Throwable e) {
			e.printStackTrace();
		}
		raise("pdf_thumbnail", ok ? id : -id);
	});
}

public static boolean canDraw(String format) {
	return findBrowser().length() > 0 || !ownOnly && !format.equals("HTML") && findLibreOffice().length() > 0;
}

//Picture of the first page of each file. Returns null if any of them failed.
//LibreOffice takes seconds to open, so it only draws what LoteDoc cannot.
private static java.awt.image.BufferedImage[] firstPages(java.io.File[] files, String format, String cache, String profile, int sharp) throws Exception {
	boolean office = !ownOnly && !format.equals("HTML") && findLibreOffice().length() > 0;
	if (findBrowser().length() > 0 && !(office && incomplete.test(files[0].getPath()))) {
		java.awt.image.BufferedImage[] r = browserPages(files, format, cache, profile, sharp);
		if (r != null) return r;
	}
	return office ? officePages(files, cache) : null;
}

//All in one picture, one below the other, because opening the browser is what takes longer
private static java.awt.image.BufferedImage[] browserPages(java.io.File[] files, String format, String cache, String profile, int sharp) throws Exception {
	boolean html = format.equals("HTML");
	java.util.List<java.io.File> pages = new java.util.ArrayList<java.io.File>();
	java.io.File all = new java.io.File(files[0].getPath() + ".all.html"), png = new java.io.File(files[0].getPath() + ".png");
	try {
		int[][] size = new int[files.length][];
		int width = 0, height = 0;
		StringBuilder s = new StringBuilder("<!DOCTYPE html><meta charset=\"utf-8\"><style>html,body{margin:0;background:#fff}iframe{display:block;border:0}</style>");
		for (int i = 0; i < files.length; i++) {
			java.io.File page = html ? files[i] : new java.io.File(files[i].getPath() + ".html");
			if (!html) pages.add(page);
			size[i] = html ? pageSize(new String(java.nio.file.Files.readAllBytes(page.toPath()), "UTF-8")) : maker.apply(java.util.Arrays.asList(files[i].getPath()), page.getPath());
			if (size[i] == null) return null;
			width = Math.max(width, size[i][0]);
			height += size[i][1];
			s.append("<iframe scrolling=\"no\" width=\"").append(size[i][0]).append("\" height=\"").append(size[i][1]).append("\" src=\"").append(page.toPath().toUri()).append("\"></iframe>");
		}
		java.nio.file.Files.write(all.toPath(), s.toString().getBytes("UTF-8"));
		png.delete();
		java.util.List<String> c = new java.util.ArrayList<String>(java.util.Arrays.asList(findBrowser(), "--headless=new", "--disable-gpu", "--no-first-run", "--disable-extensions",
			"--no-default-browser-check", "--disable-sync", "--disable-background-networking", "--disable-component-update",
			"--user-data-dir=" + new java.io.File(cache, profile).getPath(), "--hide-scrollbars", "--force-device-scale-factor=" + sharp,
			"--window-size=" + Math.max(width, 600) + "," + Math.max(height, 600), "--screenshot=" + png.getPath()));
		if (!windows()) c.add("--no-sandbox");
		c.add(all.toPath().toUri().toString());
		java.awt.image.BufferedImage picture = LIVE.draw(all.toPath().toUri().toString(), width, height, sharp, new java.io.File(cache, "browser_profile_live"));
		if (picture == null) {
			run(c, png);
			if (png.length() > 0) picture = javax.imageio.ImageIO.read(png);
		}
		if (picture == null || picture.getWidth() < width * sharp || picture.getHeight() < height * sharp) return null;
		java.awt.image.BufferedImage[] r = new java.awt.image.BufferedImage[files.length];
		int y = 0;
		for (int i = 0; i < files.length; i++) {
			r[i] = picture.getSubimage(0, y, size[i][0] * sharp, size[i][1] * sharp);
			y += size[i][1] * sharp;
		}
		return r;
	} finally {
		for (java.io.File f : pages) f.delete();
		all.delete();
		png.delete();
	}
}

//Opens the browser before it is needed
public static void warm(final String cache) {
	if (findBrowser().length() > 0) EDITOR.submit(() -> LIVE.open(new java.io.File(cache, "browser_profile_live")));
}

//A browser without a window that stays open while pages are being drawn, because opening and closing it takes longer than drawing.
//It is controlled by its own protocol (DevTools), only from this computer. If this is not possible, each page opens a browser.
private static final Live LIVE = new Live();

private static class Live {
	private Process process;
	private java.net.Socket socket;
	private java.io.DataInputStream in;
	private String session;
	private int number, failures;
	private long used;
	private boolean loaded;

	synchronized boolean open(java.io.File profile) {
		used = System.currentTimeMillis();
		if (session != null && process.isAlive()) return true;
		if (failures >= 2) return false;
		close();
		try {
			profile.mkdirs();
			java.io.File note = new java.io.File(profile, "DevToolsActivePort");
			if (note.length() > 0) endOld(note);
			note.delete();
			java.util.List<String> c = new java.util.ArrayList<String>(java.util.Arrays.asList(findBrowser(), "--headless=new", "--disable-gpu", "--no-first-run", "--disable-extensions",
				"--no-default-browser-check", "--disable-sync", "--disable-background-networking", "--disable-component-update", "--hide-scrollbars",
				"--user-data-dir=" + profile.getPath(), "--remote-debugging-port=0"));
			if (!windows()) c.add("--no-sandbox");
			c.add("about:blank");
			process = start(c);
			String[] place = new String[0];
			for (int i = 0; i < 400 && place.length < 2 && process.isAlive(); i++) {
				Thread.sleep(25);
				if (note.length() > 0) place = new String(java.nio.file.Files.readAllBytes(note.toPath()), "UTF-8").trim().split("\\s+");
			}
			if (place.length < 2) throw new java.io.IOException("The browser did not answer");
			connect(Integer.parseInt(place[0]), place[1]);
			String target = value(ask("Target.createTarget", "{\"url\":\"about:blank\"}"), "targetId");
			String s = value(ask("Target.attachToTarget", "{\"targetId\":\"" + target + "\",\"flatten\":true}"), "sessionId");
			session = s;
			ask("Page.enable", "{}");
			watch();
			return true;
		} catch (Exception e) {
			e.printStackTrace();
			failures++;
			close();
			return false;
		}
	}

	synchronized java.awt.image.BufferedImage draw(String url, int width, int height, int sharp, java.io.File profile) {
		if (!open(profile)) return null;
		try {
			ask("Emulation.setDeviceMetricsOverride", "{\"width\":" + width + ",\"height\":" + height + ",\"deviceScaleFactor\":" + sharp + ",\"mobile\":false}");
			loaded = false;
			ask("Page.navigate", "{\"url\":\"" + url.replace("\"", "%22") + "\"}");
			while (!loaded) loaded = read().contains("\"Page.loadEventFired\"");
			String r = ask("Page.captureScreenshot", "{\"format\":\"png\"}");
			failures = 0;
			used = System.currentTimeMillis();
			return javax.imageio.ImageIO.read(new java.io.ByteArrayInputStream(java.util.Base64.getDecoder().decode(value(r, "data"))));
		} catch (Exception e) {
			e.printStackTrace();
			failures++;
			close();
			return null;
		}
	}

	//One that stayed open because LoteDoc was ended by force
	private void endOld(java.io.File note) {
		try {
			String[] place = new String(java.nio.file.Files.readAllBytes(note.toPath()), "UTF-8").trim().split("\\s+");
			connect(Integer.parseInt(place[0]), place[1]);
			ask("Browser.close", "{}");
			Thread.sleep(700);
		} catch (Exception e) {
			//It was already closed
		}
		close();
	}

	//PNG of each page. Html: one long page, cut by the height of the paper; otherwise the pages made by OfficePages.
	synchronized java.util.List<byte[]> pages(String url, int width, int height, boolean html, java.io.File profile) {
		if (!open(profile)) return null;
		try {
			ask("Emulation.setDeviceMetricsOverride", "{\"width\":" + width + ",\"height\":" + height + ",\"deviceScaleFactor\":" + PICTURE_SCALE + ",\"mobile\":false}");
			ask("Emulation.setEmulatedMedia", "{\"media\":\"print\"}");
			loaded = false;
			ask("Page.navigate", "{\"url\":\"" + url.replace("\"", "%22") + "\"}");
			while (!loaded) loaded = read().contains("\"Page.loadEventFired\"");
			String find = html ? "Array.from({length:Math.max(1,Math.ceil((document.documentElement.scrollHeight-4)/" + height + "))},function(x,i){return '0 '+i*" + height + "+' " + width + " " + height + "'}).join(',')"
				: "Array.from(document.querySelectorAll('.page')).map(function(p){var r=p.getBoundingClientRect();return Math.round(r.left+scrollX)+' '+Math.round(r.top+scrollY)+' '+Math.floor(r.width+.1)+' '+Math.floor(r.height+.1)}).join(',')";
			String places = value(ask("Runtime.evaluate", "{\"returnByValue\":true,\"expression\":\"" + find + "\"}"), "value");
			java.util.List<byte[]> r = new java.util.ArrayList<byte[]>();
			for (String place : places.split(",")) {
				String[] v = place.split(" ");
				r.add(java.util.Base64.getDecoder().decode(value(ask("Page.captureScreenshot", "{\"format\":\"png\",\"captureBeyondViewport\":true,\"clip\":{\"x\":" + v[0] + ",\"y\":" + v[1]
					+ ",\"width\":" + v[2] + ",\"height\":" + v[3] + ",\"scale\":1}}"), "data")));
			}
			ask("Emulation.setEmulatedMedia", "{\"media\":\"\"}");
			failures = 0;
			used = System.currentTimeMillis();
			return r;
		} catch (Exception e) {
			e.printStackTrace();
			failures++;
			close();
			return null;
		}
	}

	synchronized void close() {
		session = null;
		try { if (socket != null) socket.close(); } catch (java.io.IOException e) { }
		socket = null;
		if (process != null) {
			process.descendants().forEach(c -> c.destroyForcibly());
			process.destroyForcibly();
		}
		process = null;
	}

	//Closes after three minutes without work, and with LoteDoc
	private boolean watched;
	private void watch() {
		if (watched) return;
		watched = true;
		Runtime.getRuntime().addShutdownHook(new Thread(() -> {
			Process p = process;
			if (p == null) return;
			p.descendants().forEach(c -> c.destroyForcibly());
			p.destroyForcibly();
		}));
		Thread t = new Thread(() -> {
			while (true) {
				try { Thread.sleep(20000); } catch (InterruptedException e) { return; }
				synchronized (this) {
					if (process != null && System.currentTimeMillis() - used > 180000) close();
				}
			}
		});
		t.setDaemon(true);
		t.start();
	}

	private static String value(String json, String name) throws java.io.IOException {
		int i = json.indexOf("\"" + name + "\":\"");
		if (i < 0) throw new java.io.IOException(json.substring(0, Math.min(300, json.length())));
		i += name.length() + 4;
		return json.substring(i, json.indexOf('"', i));
	}

	private String ask(String method, String values) throws Exception {
		int id = ++number;
		send("{\"id\":" + id + (session == null ? "" : ",\"sessionId\":\"" + session + "\"") + ",\"method\":\"" + method + "\",\"params\":" + values + "}");
		while (true) {
			String r = read();
			if (r.contains("\"Page.loadEventFired\"")) loaded = true;
			if (r.startsWith("{\"id\":" + id + ",")) return r;
		}
	}

	//The few parts of the WebSocket protocol that are needed here
	private void connect(int port, String path) throws Exception {
		socket = new java.net.Socket();
		socket.connect(new java.net.InetSocketAddress("127.0.0.1", port), 3000);
		socket.setSoTimeout(20000);
		socket.setTcpNoDelay(true);
		in = new java.io.DataInputStream(new java.io.BufferedInputStream(socket.getInputStream(), 65536));
		byte[] key = new byte[16];
		new java.util.Random().nextBytes(key);
		socket.getOutputStream().write(("GET " + path + " HTTP/1.1\r\nHost: 127.0.0.1:" + port + "\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: "
			+ java.util.Base64.getEncoder().encodeToString(key) + "\r\nSec-WebSocket-Version: 13\r\n\r\n").getBytes("ISO-8859-1"));
		StringBuilder s = new StringBuilder();
		while (s.indexOf("\r\n\r\n") < 0) s.append((char) in.readUnsignedByte());
		if (!s.toString().startsWith("HTTP/1.1 101")) throw new java.io.IOException(s.toString());
	}

	private void send(String text) throws Exception { send(1, text.getBytes("UTF-8")); }

	private void send(int kind, byte[] b) throws Exception {
		java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
		o.write(0x80 | kind);
		if (b.length < 126) o.write(0x80 | b.length);
		else { o.write(0x80 | 126); o.write(b.length >> 8); o.write(b.length); }
		//The protocol asks for a mask; zeros leave the text as it is
		o.write(new byte[4]);
		o.write(b);
		socket.getOutputStream().write(o.toByteArray());
	}

	private String read() throws Exception {
		java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
		while (true) {
			int first = in.readUnsignedByte(), n = in.readUnsignedByte() & 127, kind = first & 15;
			long size = n == 126 ? in.readUnsignedShort() : n == 127 ? in.readLong() : n;
			byte[] b = new byte[(int) size];
			in.readFully(b);
			if (kind == 8) throw new java.io.IOException("The browser closed");
			if (kind == 9) send(10, b);
			if (kind > 2) continue;
			o.write(b);
			if ((first & 128) != 0) return o.toString("UTF-8");
		}
	}
}

private static java.awt.image.BufferedImage[] officePages(java.io.File[] files, String cache) throws Exception {
	java.io.File[] png = new java.io.File[files.length];
	for (int i = 0; i < files.length; i++) {
		png[i] = new java.io.File(files[i].getParentFile(), files[i].getName().replaceAll("\\.\\w+$", ".png"));
		png[i].delete();
	}
	java.util.List<String> c = new java.util.ArrayList<String>(java.util.Arrays.asList(findLibreOffice(), "-env:UserInstallation=" + new java.io.File(cache, "office_profile").toPath().toUri(),
		"--headless", "--norestore", "--convert-to", "png", "--outdir", files[0].getParent()));
	for (java.io.File f : files) c.add(f.getPath());
	synchronized (OFFICE) { run(c, png[files.length - 1]); }
	java.awt.image.BufferedImage[] r = new java.awt.image.BufferedImage[files.length];
	for (int i = 0; i < files.length; i++) {
		if (png[i].length() == 0) return null;
		r[i] = javax.imageio.ImageIO.read(png[i]);
		if (r[i] == null) return null;
	}
	return r;
}

private static volatile int lastPage;

public void drawPage(final int id, final String path, final String marked, final String format, final String target, final String cache) {
	lastPage = id;
	EDITOR.submit(() -> {
		if (id != lastPage) return;
		String boxes = "";
		try {
			//Pages already drawn are kept, by the content of the file
			java.io.File folder = new java.io.File(cache, "pages");
			folder.mkdirs();
			String key = keyOf(new java.io.File(path)) + (ownOnly ? "o" : "a");
			java.io.File picture = new java.io.File(folder, key + ".png"), places = new java.io.File(folder, key + ".txt");
			//An HTML file may use pictures that are beside it, and these can change
			boolean alone = !format.equals("HTML") || !new String(java.nio.file.Files.readAllBytes(java.nio.file.Paths.get(path)), "UTF-8").matches("(?is).*(\\bsrc\\s*=\\s*[\"']?|url\\(\\s*[\"']?)(?!data:|[\"']).*");
			if (alone && places.length() > 0 && picture.length() > 0) {
				boxes = new String(java.nio.file.Files.readAllBytes(places.toPath()), "UTF-8");
				places.setLastModified(System.currentTimeMillis());
			} else {
				java.awt.image.BufferedImage[] i = firstPages(new java.io.File[] { new java.io.File(path), new java.io.File(marked) }, format, cache, "browser_profile_editor", 2);
				if (i != null) {
					boxes = findBoxes(i[0], i[1]);
					javax.imageio.ImageIO.write(i[0], "png", picture);
					java.nio.file.Files.write(places.toPath(), boxes.getBytes("UTF-8"));
				}
			}
			if (boxes.length() > 0) {
				java.nio.file.Files.copy(picture.toPath(), new java.io.File(target).toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
				half(picture, new java.io.File(target.replace(".png", "_half.png")));
			}
			keepNewest(folder, 60);
		} catch (Throwable e) {
			e.printStackTrace();
			boxes = "";
		}
		raise("pdf_page", id, boxes);
	});
}

//For small windows. Reducing the big one on the screen would lose thin lines.
private static void half(java.io.File picture, java.io.File target) throws Exception {
	java.awt.image.BufferedImage i = javax.imageio.ImageIO.read(picture);
	java.awt.image.BufferedImage o = new java.awt.image.BufferedImage(i.getWidth() / 2, i.getHeight() / 2, java.awt.image.BufferedImage.TYPE_INT_RGB);
	java.awt.Graphics2D g = o.createGraphics();
	g.setRenderingHint(java.awt.RenderingHints.KEY_INTERPOLATION, java.awt.RenderingHints.VALUE_INTERPOLATION_BILINEAR);
	g.drawImage(i, 0, 0, o.getWidth(), o.getHeight(), java.awt.Color.WHITE, null);
	g.dispose();
	javax.imageio.ImageIO.write(o, "png", target);
}

private static String keyOf(java.io.File f) throws Exception {
	StringBuilder s = new StringBuilder();
	for (byte b : java.security.MessageDigest.getInstance("SHA-1").digest(java.nio.file.Files.readAllBytes(f.toPath()))) s.append(String.format("%02x", b));
	return s.toString();
}

private static void keepNewest(java.io.File folder, int count) {
	java.io.File[] f = folder.listFiles((d, n) -> n.endsWith(".txt"));
	if (f == null || f.length <= count) return;
	java.util.Arrays.sort(f, (a, b) -> Long.compare(b.lastModified(), a.lastModified()));
	for (int i = count; i < f.length; i++) {
		new java.io.File(f[i].getPath().replace(".txt", ".png")).delete();
		f[i].delete();
	}
}

//Position of the text a colour belongs to (see Engine.markOf), or -1.
private static int indexOf(int rgb) {
	int n = 0;
	for (int shift = 0; shift <= 16; shift += 8) {
		int v = (rgb >> shift & 255) - 39;
		if (v < 0 || v % 30 > 2 || v / 30 > 6) return -1;
		n = n * 7 + v / 30;
	}
	return n - 1;
}

//Compares the page with the marked copy. Only solid areas count, because the edges of letters mix colours.
private static String findBoxes(java.awt.image.BufferedImage page, java.awt.image.BufferedImage marked) {
	int w = Math.min(page.getWidth(), marked.getWidth()), h = Math.min(page.getHeight(), marked.getHeight());
	java.util.Map<Integer, int[]> found = new java.util.TreeMap<Integer, int[]>();
	int[][] rows = new int[3][w];
	for (int y = 0; y < h; y++) {
		int[] row = rows[y % 3];
		for (int x = 0; x < w; x++) {
			int c = marked.getRGB(x, y);
			row[x] = c == page.getRGB(x, y) ? -1 : indexOf(c);
		}
		if (y < 2) continue;
		for (int x = 2; x < w; x++) {
			int n = row[x];
			if (n < 0) continue;
			boolean solid = true;
			for (int[] r : rows) if (r[x] != n || r[x - 1] != n || r[x - 2] != n) solid = false;
			if (!solid) continue;
			int[] b = found.get(n);
			if (b == null) found.put(n, b = new int[] { x - 2, y - 2, x, y });
			b[0] = Math.min(b[0], x - 2);
			b[1] = Math.min(b[1], y - 2);
			b[2] = Math.max(b[2], x);
			b[3] = Math.max(b[3], y);
		}
	}
	StringBuilder s = new StringBuilder("page");
	for (java.util.Map.Entry<Integer, int[]> e : found.entrySet()) {
		int[] b = e.getValue();
		s.append(";").append(e.getKey()).append(",").append(b[0] * 10000L / w).append(",").append(b[1] * 10000L / h).append(",")
			.append((b[2] - b[0] + 1) * 10000L / w).append(",").append((b[3] - b[1] + 1) * 10000L / h);
	}
	return s.toString();
}

private static boolean makeThumbnail(java.io.File file, String format, java.io.File target, String cache) throws Exception {
	java.io.File folder = new java.io.File(cache, "thumb_work");
	folder.mkdirs();
	java.io.File copy = new java.io.File(folder, "page." + format.toLowerCase());
	java.nio.file.Files.copy(file.toPath(), copy.toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
	java.awt.image.BufferedImage[] pages = firstPages(new java.io.File[] { copy }, format, cache, "browser_profile_thumb", 1);
	if (pages == null) return false;
	java.awt.image.BufferedImage i = pages[0];
	//Halving step by step keeps the small text clean
	double scale = Math.min(1, 420.0 / Math.max(i.getWidth(), i.getHeight()));
	int tw = (int) Math.round(i.getWidth() * scale), th = (int) Math.round(i.getHeight() * scale);
	do {
		int nw = Math.max(tw, i.getWidth() / 2), nh = Math.max(th, i.getHeight() / 2);
		java.awt.image.BufferedImage o = new java.awt.image.BufferedImage(nw, nh, java.awt.image.BufferedImage.TYPE_INT_RGB);
		java.awt.Graphics2D g = o.createGraphics();
		g.setRenderingHint(java.awt.RenderingHints.KEY_INTERPOLATION, java.awt.RenderingHints.VALUE_INTERPOLATION_BILINEAR);
		g.drawImage(i, 0, 0, nw, nh, java.awt.Color.WHITE, null);
		g.dispose();
		i = o;
	} while (i.getWidth() > tw || i.getHeight() > th);
	return javax.imageio.ImageIO.write(i, "png", target);
}

private static void run(java.util.List<String> command, java.io.File result) throws Exception {
	Process p = start(command);
	if (!p.waitFor(90, java.util.concurrent.TimeUnit.SECONDS)) {
		//soffice.exe starts soffice.bin, which would stay open
		p.descendants().forEach(c -> c.destroyForcibly());
		p.destroyForcibly();
	}
	for (int i = 0; i < 30 && result.length() == 0; i++) Thread.sleep(100);
}

//Page size of an HTML template in pixels, from its @page rule. A4 if it has none.
private static int[] pageSize(String html) {
	int w = 794, h = 1123;
	java.util.regex.Matcher m = java.util.regex.Pattern.compile("(?is)@page[^{]*\\{[^}]*?\\bsize\\s*:\\s*([^;}]+)").matcher(html);
	if (m.find()) {
		String v = m.group(1).toLowerCase();
		if (v.contains("a5")) { w = 559; h = 794; }
		if (v.contains("a3")) { w = 1123; h = 1587; }
		if (v.contains("letter")) { w = 816; h = 1056; }
		java.util.regex.Matcher n = java.util.regex.Pattern.compile("([\\d.]+)\\s*(mm|cm|in|px|pt)").matcher(v);
		double[] d = new double[2];
		int k = 0;
		while (k < 2 && n.find()) {
			String u = n.group(2);
			d[k++] = Double.parseDouble(n.group(1)) * (u.equals("mm") ? 96 / 25.4 : u.equals("cm") ? 96 / 2.54 : u.equals("in") ? 96 : u.equals("pt") ? 96 / 72.0 : 1);
		}
		if (k > 0) { w = (int) Math.round(d[0]); h = (int) Math.round(k == 2 ? d[1] : d[0]); }
		if (v.contains("landscape") && h > w) { int t = w; w = h; h = t; }
	}
	return new int[] { w, h };
}

//---- Joining several PDF files into one, for printing
//Reads the objects one after the other, including compressed ones, and copies only what the pages use.
private static class Pdf {
	final java.util.Map<Integer, String> text = new java.util.HashMap<Integer, String>();
	final java.util.Map<Integer, byte[]> stream = new java.util.HashMap<Integer, byte[]>();
	String root;

	Pdf(byte[] b) throws Exception {
		String s = new String(b, "ISO-8859-1");
		java.util.regex.Matcher m = java.util.regex.Pattern.compile("(\\d+)\\s+\\d+\\s+obj\\b|trailer").matcher(s);
		java.util.List<Integer> packed = new java.util.ArrayList<Integer>();
		int pos = 0;
		while (m.find(pos)) {
			int i = blank(s, m.end()), e = end(s, i);
			String v = s.substring(i, e);
			pos = Math.max(e, m.end());
			if (m.group(1) == null) { noteRoot(v); continue; }
			int n = Integer.parseInt(m.group(1));
			text.put(n, v);
			stream.remove(n);
			int k = blank(s, e);
			if (!v.startsWith("<<") || !s.startsWith("stream", k)) continue;
			k += 6;
			if (s.charAt(k) == '\r') k++;
			if (s.charAt(k) == '\n') k++;
			int len = length(s, dict(v).get("Length"));
			if (len < 0 || k + len > b.length || !s.startsWith("endstream", blank(s, k + len))) {
				len = s.indexOf("endstream", k) - k;
				if (len < 0) throw new java.io.IOException("Damaged PDF");
			}
			stream.put(n, java.util.Arrays.copyOfRange(b, k, k + len));
			pos = k + len;
			String type = dict(v).get("Type");
			if ("/ObjStm".equals(type)) packed.add(n);
			if ("/XRef".equals(type)) noteRoot(v);
			if (dict(v).containsKey("Encrypt")) throw new java.io.IOException("Protected PDF");
		}
		for (int n : packed) {
			java.util.Map<String, String> d = dict(text.get(n));
			byte[] data = stream.get(n);
			if (d.containsKey("Filter")) data = inflate(data);
			String t = new String(data, "ISO-8859-1");
			int first = Integer.parseInt(d.get("First"));
			String[] h = t.substring(0, first).trim().split("\\s+");
			for (int i = 0; i + 1 < h.length; i += 2) {
				int id = Integer.parseInt(h[i]), at = blank(t, first + Integer.parseInt(h[i + 1]));
				if (!text.containsKey(id)) text.put(id, t.substring(at, end(t, at)));
			}
		}
		if (root == null) throw new java.io.IOException("PDF without pages");
	}

	void noteRoot(String v) {
		String r = dict(v).get("Root");
		if (r != null) root = r;
	}

	int length(String s, String v) {
		if (v == null) return -1;
		if (v.endsWith("R")) {
			String n = text.get(ref(v));
			if (n == null) {
				java.util.regex.Matcher m = java.util.regex.Pattern.compile("(?<!\\d)" + ref(v) + "\\s+0\\s+obj\\s+(\\d+)").matcher(s);
				if (!m.find()) return -1;
				n = m.group(1);
			}
			v = n;
		}
		return Integer.parseInt(v.trim());
	}

	String value(String v) { return v != null && v.endsWith("R") && v.matches("\\d+\\s+\\d+\\s+R") ? value(text.get(ref(v))) : v; }
}

private static byte[] inflate(byte[] b) throws java.io.IOException {
	java.util.zip.InflaterInputStream in = new java.util.zip.InflaterInputStream(new java.io.ByteArrayInputStream(b));
	return in.readAllBytes();
}

private static int ref(String v) { return Integer.parseInt(v.trim().split("\\s+")[0]); }

private static int blank(String s, int i) {
	while (i < s.length()) {
		char c = s.charAt(i);
		if (c == '%') { while (i < s.length() && s.charAt(i) != '\n' && s.charAt(i) != '\r') i++; }
		else if (c <= 32) i++;
		else break;
	}
	return i;
}

//Where the value that starts at i ends.
private static int end(String s, int i) {
	if (i >= s.length()) return s.length();
	char c = s.charAt(i);
	if (c == '(') {
		int depth = 0;
		for (; i < s.length(); i++) {
			c = s.charAt(i);
			if (c == '\\') i++;
			else if (c == '(') depth++;
			else if (c == ')' && --depth == 0) return i + 1;
		}
		return i;
	}
	if (s.startsWith("<<", i) || c == '[') {
		String close = c == '[' ? "]" : ">>";
		i = blank(s, i + close.length());
		while (i < s.length() && !s.startsWith(close, i)) i = blank(s, end(s, i));
		return Math.min(s.length(), i + close.length());
	}
	if (c == '<') return s.indexOf('>', i) + 1;
	java.util.regex.Matcher m = REF.matcher(s);
	m.region(i, s.length());
	if (m.lookingAt()) return m.end();
	int j = i + 1;
	while (j < s.length() && s.charAt(j) > 32 && "()<>[]/%".indexOf(s.charAt(j)) < 0) j++;
	return j;
}

private static final java.util.regex.Pattern REF = java.util.regex.Pattern.compile("(\\d+)\\s+(\\d+)\\s+R\\b");

private static java.util.LinkedHashMap<String, String> dict(String s) {
	java.util.LinkedHashMap<String, String> d = new java.util.LinkedHashMap<String, String>();
	if (s == null || !s.startsWith("<<")) return d;
	int i = blank(s, 2);
	while (i < s.length() && s.charAt(i) == '/') {
		int e = end(s, i), v = blank(s, e), f = end(s, v);
		d.put(s.substring(i + 1, e), s.substring(v, f));
		i = blank(s, f);
	}
	return d;
}

private static class Joiner {
	final java.util.List<byte[]> objects = new java.util.ArrayList<byte[]>();
	final java.util.Map<String, Integer> same = new java.util.HashMap<String, Integer>();
	final StringBuilder kids = new StringBuilder();
	int pages, seen, from = 0, to = Integer.MAX_VALUE;
	//With more than 1, each page becomes a part of an A4 sheet
	int perSheet = 1;
	final java.util.List<double[]> parts = new java.util.ArrayList<double[]>();
	Pdf pdf;
	java.util.Map<Integer, Integer> numbers;
	java.util.ArrayDeque<Integer> pending;

	Joiner() { objects.add(null); objects.add(null); }

	void add(Pdf p) throws Exception {
		pdf = p;
		numbers = new java.util.HashMap<Integer, Integer>();
		pending = new java.util.ArrayDeque<Integer>();
		walk(dict(p.value(p.root)).get("Pages"), new java.util.LinkedHashMap<String, String>());
		while (!pending.isEmpty()) {
			int n = pending.poll(), at = numbers.get(n);
			String t = p.text.get(n);
			objects.set(at - 1, bytes(t == null ? "null" : rewrite(t), p.stream.get(n)));
		}
	}

	void walk(String node, java.util.Map<String, String> inherited) throws Exception {
		java.util.LinkedHashMap<String, String> d = dict(pdf.value(node));
		java.util.LinkedHashMap<String, String> in = new java.util.LinkedHashMap<String, String>(inherited);
		for (String k : new String[] { "Resources", "MediaBox", "CropBox", "Rotate" }) if (d.containsKey(k)) in.put(k, d.get(k));
		if (d.containsKey("Kids")) {
			java.util.regex.Matcher m = REF.matcher(pdf.value(d.get("Kids")));
			while (m.find()) walk(m.group(), in);
			return;
		}
		if (seen < from || seen >= to) { seen++; return; }
		seen++;
		d.putAll(in);
		if (perSheet > 1) {
			part(d);
			if (parts.size() == perSheet) sheet();
			return;
		}
		for (String k : new String[] { "Parent", "StructParents", "Annots", "B", "Tabs" }) d.remove(k);
		StringBuilder b = new StringBuilder("<<");
		for (java.util.Map.Entry<String, String> e : d.entrySet()) b.append("/").append(e.getKey()).append(" ").append(rewrite(e.getValue())).append("\n");
		objects.add(bytes(b.append("/Parent 2 0 R>>").toString(), null));
		kids.append(objects.size()).append(" 0 R ");
		pages++;
	}

	//The page as a drawing that can be placed in another page
	void part(java.util.Map<String, String> d) throws Exception {
		String[] b = pdf.value(d.containsKey("CropBox") ? d.get("CropBox") : d.get("MediaBox")).replaceAll("[\\[\\]]", " ").trim().split("\\s+");
		double x0 = Double.parseDouble(b[0]), y0 = Double.parseDouble(b[1]), x1 = Double.parseDouble(b[2]), y1 = Double.parseDouble(b[3]);
		String contents = d.get("Contents"), filter = "";
		if (contents != null && contents.endsWith("R") && pdf.text.containsKey(ref(contents)) && pdf.text.get(ref(contents)).startsWith("[")) contents = pdf.text.get(ref(contents));
		java.util.List<Integer> from = new java.util.ArrayList<Integer>();
		java.util.regex.Matcher m = REF.matcher(contents == null ? "" : contents);
		while (m.find()) from.add(Integer.parseInt(m.group(1)));
		java.io.ByteArrayOutputStream data = new java.io.ByteArrayOutputStream();
		for (int n : from) {
			java.util.Map<String, String> s = dict(pdf.text.get(n));
			String f = pdf.value(s.get("Filter"));
			if (from.size() == 1 && f != null) {
				filter = "/Filter " + f + (s.containsKey("DecodeParms") ? "/DecodeParms " + rewrite(s.get("DecodeParms")) : "");
				data.write(pdf.stream.get(n));
			} else {
				if (f != null && !f.replaceAll("[\\[\\]\\s]", "").equals("/FlateDecode") || s.containsKey("DecodeParms")) throw new java.io.IOException("Unknown page");
				data.write(f == null ? pdf.stream.get(n) : inflate(pdf.stream.get(n)));
				data.write('\n');
			}
		}
		String form = String.format(java.util.Locale.ROOT, "<</Type/XObject/Subtype/Form/BBox[%.4f %.4f %.4f %.4f]/Resources %s%s%s>>", x0, y0, x1, y1,
			d.containsKey("Resources") ? rewrite(d.get("Resources")) : "<<>>", d.containsKey("Group") ? "/Group " + rewrite(d.get("Group")) : "", filter);
		objects.add(bytes(form, data.toByteArray()));
		parts.add(new double[] { objects.size(), x0, y0, x1 - x0, y1 - y0 });
	}

	//A4 sheet, upright or lying, whichever leaves the pages bigger. They are never enlarged.
	void sheet() throws Exception {
		if (parts.isEmpty()) return;
		double pw = parts.get(0)[3], ph = parts.get(0)[4];
		double tall = Math.min(1, Math.min(595.28 / (perSheet / 2) / pw, 420.945 / ph)), wide = Math.min(1, Math.min(420.945 / pw, 595.28 / (perSheet / 2) / ph));
		boolean lying = wide > tall + 0.001;
		double w = lying ? 841.89 : 595.28, h = lying ? 595.28 : 841.89;
		int columns = perSheet == 4 || lying ? 2 : 1, rows = perSheet / columns;
		StringBuilder draw = new StringBuilder(), names = new StringBuilder();
		for (int i = 0; i < parts.size(); i++) {
			double[] p = parts.get(i);
			double cw = w / columns, ch = h / rows, s = Math.min(1, Math.min(cw / p[3], ch / p[4]));
			double x = cw * (i % columns) + (cw - p[3] * s) / 2 - p[1] * s, y = h - ch * (i / columns + 1) + (ch - p[4] * s) / 2 - p[2] * s;
			draw.append(String.format(java.util.Locale.ROOT, "q %.5f 0 0 %.5f %.4f %.4f cm /P%d Do Q\n", s, s, x, y, i));
			names.append("/P").append(i).append(" ").append((int) p[0]).append(" 0 R");
		}
		objects.add(bytes("<<>>", draw.toString().getBytes("ISO-8859-1")));
		objects.add(String.format(java.util.Locale.ROOT, "<</Type/Page/Parent 2 0 R/MediaBox[0 0 %.2f %.2f]/Resources<</XObject<<%s>>>>/Contents %d 0 R>>", w, h, names, objects.size()).getBytes("ISO-8859-1"));
		kids.append(objects.size()).append(" 0 R ");
		pages++;
		parts.clear();
	}

	//Changes the object numbers, leaving texts alone.
	String rewrite(String s) {
		StringBuilder r = new StringBuilder();
		for (int i = 0; i < s.length();) {
			char c = s.charAt(i);
			if (s.startsWith("<<", i)) {
				r.append("<<");
				i += 2;
			} else if (c == '(' || c == '<') {
				int e = end(s, i);
				r.append(s, i, e);
				i = e;
			} else if (c == '/') {
				int e = end(s, i);
				r.append(s, i, e);
				i = e;
			} else if (c >= '0' && c <= '9') {
				int e = end(s, i);
				String v = s.substring(i, e);
				r.append(v.endsWith("R") ? number(ref(v)) + " 0 R" : v);
				i = e;
			} else {
				r.append(c);
				i++;
			}
		}
		return r.toString();
	}

	//The same font or picture in every document is stored only once.
	int number(int old) {
		Integer n = numbers.get(old);
		if (n != null) return n;
		String t = pdf.text.get(old);
		byte[] data = pdf.stream.get(old);
		String key = null;
		if (t != null && !REF.matcher(t).find()) {
			key = t + "|" + (data == null ? "" : data.length + "|" + hash(data));
			n = same.get(key);
			if (n != null) { numbers.put(old, n); return n; }
		}
		objects.add(null);
		n = objects.size();
		numbers.put(old, n);
		if (key != null) same.put(key, n);
		pending.add(old);
		return n;
	}

	static String hash(byte[] b) {
		try { return new java.math.BigInteger(1, java.security.MessageDigest.getInstance("SHA-256").digest(b)).toString(36); }
		catch (Exception e) { throw new RuntimeException(e); }
	}

	static byte[] bytes(String t, byte[] data) throws java.io.IOException {
		java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
		if (data != null) {
			java.util.LinkedHashMap<String, String> d = dict(t);
			d.put("Length", String.valueOf(data.length));
			StringBuilder b = new StringBuilder("<<");
			for (java.util.Map.Entry<String, String> e : d.entrySet()) b.append("/").append(e.getKey()).append(" ").append(e.getValue()).append(" ");
			t = b.append(">>").toString();
		}
		o.write(t.getBytes("ISO-8859-1"));
		if (data != null) {
			o.write("\nstream\n".getBytes());
			o.write(data);
			o.write("\nendstream".getBytes());
		}
		return o.toByteArray();
	}

	void save(String path) throws Exception {
		objects.set(0, "<</Type/Catalog/Pages 2 0 R>>".getBytes());
		objects.set(1, ("<</Type/Pages/Count " + pages + "/Kids[" + kids + "]>>").getBytes());
		java.io.OutputStream f = new java.io.BufferedOutputStream(new java.io.FileOutputStream(path));
		try {
			StringBuilder x = new StringBuilder("xref\n0 " + (objects.size() + 1) + "\n0000000000 65535 f \n");
			byte[] h = "%PDF-1.7\n%\u00e2\u00e3\u00cf\u00d3\n".getBytes("ISO-8859-1");
			f.write(h);
			long at = h.length;
			for (int i = 0; i < objects.size(); i++) {
				x.append(String.format("%010d 00000 n \n", at));
				byte[] a = ((i + 1) + " 0 obj\n").getBytes(), z = "\nendobj\n".getBytes();
				f.write(a); f.write(objects.get(i)); f.write(z);
				at += a.length + objects.get(i).length + z.length;
			}
			f.write((x + "trailer\n<</Size " + (objects.size() + 1) + "/Root 1 0 R>>\nstartxref\n" + at + "\n%%EOF\n").getBytes());
		} finally {
			f.close();
		}
	}
}

public static void joinNow(java.util.List<?> paths, String target, int copies, int perSheet) throws Exception {
	Joiner j = new Joiner();
	j.perSheet = perSheet;
	for (Object p : paths) {
		Pdf pdf = new Pdf(java.nio.file.Files.readAllBytes(new java.io.File(String.valueOf(p)).toPath()));
		for (int i = 0; i < copies; i++) j.add(pdf);
	}
	j.sheet();
	j.save(target);
}

//Joins in the background. Event: pdf_joined(path), empty if it failed.
public void join(final java.util.List<?> paths, final String target, final int copies, final int perSheet) {
	final java.util.List<Object> copy = new java.util.ArrayList<Object>(paths);
	Thread t = new Thread(() -> {
		String result = target;
		try {
			joinNow(copy, target, copies, perSheet);
		} catch (Exception e) {
			e.printStackTrace();
			result = "";
		}
		raise("pdf_joined", result);
	});
	t.setDaemon(true);
	t.start();
}
#End If
