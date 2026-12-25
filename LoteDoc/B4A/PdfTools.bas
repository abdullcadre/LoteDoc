B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Android only: does on the phone what the PdfTools of the PC does with Edge. Both have the same subs, so the other modules use either.
'The documents are shown in a browser outside the screen, and each page is drawn from there in a PDF or a picture. Nothing goes to the internet.
Sub Class_Globals
	Private native As JavaObject
	Private mTarget As Object
End Sub

'Target receives Pdf_Progress(done), Pdf_Finished(done), Pdf_Joined(path) and Pdf_Thumbnail(id).
Public Sub Initialize (Target As Object)
	mTarget = Target
	native = Me
	Dim pages As OfficePages
	pages.Initialize
	Dim joiner As PdfJoiner
	joiner.Initialize
	native.RunMethod("prepare", Array(pages.Maker, joiner.Maker, InstallFonts))
	pages.UseFonts(native.RunMethod("fontRules", Null))
End Sub

'Fonts with the same widths as those of Office, so that lines break in the same place. The browser reads them from a folder.
Private Sub InstallFonts As String
	File.MakeDir(File.DirInternal, "Fonts")
	Dim folder As String = File.Combine(File.DirInternal, "Fonts")
	Dim families() As String = Array As String("carlito", "caladea", "liberationsans", "liberationserif")
	Dim styles() As String = Array As String("regular", "bold", "italic", "bolditalic")
	For f = 0 To families.Length - 1
		For s = 0 To styles.Length - 1
			Dim name As String = families(f) & "_" & styles(s) & ".ttf"
			If File.Exists(folder, name) = False Then File.Copy(File.DirAssets, name, folder, name)
		Next
	Next
	Return folder
End Sub

'If LoteDoc itself draws the pages of this format.
Public Sub IsOwn (Format As String) As Boolean
	Return Format <> "HTML"
End Sub

Public Sub CanConvert (Format As String) As Boolean
	Return True
End Sub

'Every file gives a .pdf with the same name beside it.
Public Sub Convert (Paths As List, Format As String, CacheFolder As String)
	native.RunMethod("convert", Array(Paths, Format, False))
End Sub

'Every file gives a .png with the same name beside it, and _p2.png, _p3.png... if it has more pages.
Public Sub Pictures (Paths As List, Format As String, CacheFolder As String)
	native.RunMethod("convert", Array(Paths, Format, True))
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

'Writes an HTML page with a picture made by Pictures, in its real size, to print it with the other documents.
Public Sub WrapPicture (FileName As String, Target As String)
	native.RunMethod("wrapPicture", Array(FileName, Target))
End Sub

'Small picture of the first page. The event gives -Id if it was not possible.
Public Sub Thumbnail (Id As Int, Path As String, Format As String, Target As String, CacheFolder As String)
	native.RunMethod("thumbnail", Array(Id, Path, Format, Target))
End Sub

'Opens the browser before it is needed.
Public Sub Warm (CacheFolder As String)
	native.RunMethod("warm", Null)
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
private static java.util.function.BiFunction<java.util.List<String>, String, int[]> maker;
private static java.util.function.Function<Object[], Object> joiner;
private static String fonts;
private static final android.os.Handler UI = new android.os.Handler(android.os.Looper.getMainLooper());
//Reads and writes files, one thing at a time
private static final java.util.concurrent.ExecutorService WORK = java.util.concurrent.Executors.newSingleThreadExecutor();
private static final int PICTURE_SCALE = 2;
//The browser asks for its files in this address, which exists only inside the app (see Files)
private static final String HOST = "https://lotedoc.local/";

public static void prepare(Object pages, Object forJoining, String fontFolder) {
	maker = (java.util.function.BiFunction<java.util.List<String>, String, int[]>) pages;
	joiner = (java.util.function.Function<Object[], Object>) forJoining;
	fonts = fontFolder;
}

public static String fontRules() {
	String[][] names = { { "Calibri", "carlito" }, { "Calibri Light", "carlito" }, { "Cambria", "caladea" }, { "Arial", "liberationsans" }, { "Helvetica", "liberationsans" }, { "Times New Roman", "liberationserif" } };
	StringBuilder s = new StringBuilder();
	for (String[] n : names)
		for (int i = 0; i < 4; i++)
			s.append("@font-face{font-family:'").append(n[0]).append("';font-weight:").append(i % 2 == 0 ? 400 : 700).append(";font-style:").append(i < 2 ? "normal" : "italic")
				.append(";src:url(").append(HOST).append("font/").append(n[1]).append("_").append(new String[] { "regular", "bold", "italic", "bolditalic" }[i]).append(".ttf)}");
	return s.toString();
}

private void raise(final String event, final Object... args) {
	UI.post(new Runnable() { public void run() { ba.raiseEventFromUI(pdftools.this, event, args); } });
}

//---- One document to draw
private static class Job {
	java.io.File file, page;
	boolean html;
	int width, height, tries;
	//pdf, png or thumbnail
	String kind;
	java.io.File target;
	java.util.function.Consumer<Boolean> done;
}

private static final java.util.ArrayDeque<Job> QUEUE = new java.util.ArrayDeque<Job>();
private static Job current;
private static android.webkit.WebView web;
private static int visit;
//Pixels of the view for each pixel of the page
private static double scale = 1;
private volatile boolean cancelled;

public void convert(final java.util.List<?> paths, final String format, final boolean pictures) {
	cancelled = false;
	final int total = paths.size();
	if (total == 0) { raise("pdf_finished", 0); return; }
	final int[] count = { 0, 0 };
	for (Object p : paths) {
		Job j = new Job();
		j.file = new java.io.File(String.valueOf(p));
		j.html = format.equals("HTML");
		j.kind = pictures ? "png" : "pdf";
		j.target = new java.io.File(j.file.getPath().replaceAll("\\.\\w+$", pictures ? ".png" : ".pdf"));
		j.done = new java.util.function.Consumer<Boolean>() {
			public void accept(Boolean ok) {
				count[0]++;
				if (ok) count[1]++;
				raise("pdf_progress", count[1]);
				if (count[0] == total) raise("pdf_finished", count[1]);
			}
		};
		add(j);
	}
}

public void thumbnail(final int id, String path, String format, final String target) {
	Job j = new Job();
	final java.io.File copy = new java.io.File(target + "." + format.toLowerCase());
	j.file = copy;
	j.html = format.equals("HTML");
	j.kind = "thumbnail";
	j.target = new java.io.File(target);
	j.done = new java.util.function.Consumer<Boolean>() {
		public void accept(Boolean ok) {
			copy.delete();
			raise("pdf_thumbnail", ok ? id : -id);
		}
	};
	WORK.execute(new Runnable() {
		public void run() {
			try {
				//A copy, so that the library is not touched
				java.nio.file.Files.copy(new java.io.File(path).toPath(), copy.toPath(), java.nio.file.StandardCopyOption.REPLACE_EXISTING);
			} catch (Exception e) {
				e.printStackTrace();
			}
			add(j);
		}
	});
}

public void cancel() {
	cancelled = true;
	UI.post(new Runnable() {
		public void run() {
			//What is waiting ends without being drawn
			java.util.List<Job> left = new java.util.ArrayList<Job>(QUEUE);
			QUEUE.clear();
			for (Job j : left) if (j.kind.equals("thumbnail")) QUEUE.add(j); else j.done.accept(false);
		}
	});
}

public void warm() { UI.post(new Runnable() { public void run() { try { open(); } catch (Throwable e) { e.printStackTrace(); } } }); }

private void add(final Job j) { UI.post(new Runnable() { public void run() { QUEUE.add(j); next(); } }); }

//---- The browser, always in the main thread
private void next() {
	if (current != null) return;
	final Job j = QUEUE.poll();
	if (j == null) return;
	current = j;
	WORK.execute(new Runnable() {
		public void run() {
			boolean ok = false;
			try {
				int[] size;
				if (j.html) {
					j.page = j.file;
					size = pageSize(new String(java.nio.file.Files.readAllBytes(j.file.toPath()), "UTF-8"));
				} else {
					j.page = new java.io.File(j.file.getPath() + ".html");
					size = maker.apply(java.util.Arrays.asList(j.file.getPath()), j.page.getPath());
				}
				if (size != null) {
					j.width = size[0];
					j.height = size[1];
					ok = true;
				}
			} catch (Throwable e) {
				e.printStackTrace();
			}
			final boolean ready = ok;
			UI.post(new Runnable() { public void run() { if (ready) show(j); else finish(j, false); } });
		}
	});
}

private void open() {
	if (web != null && web.getContext() == getActivityBA().activity) return;
	//Without this, only what is on the screen would be drawn
	android.webkit.WebView.enableSlowWholeDocumentDraw();
	android.app.Activity a = getActivityBA().activity;
	final android.webkit.WebView w = new android.webkit.WebView(a);
	android.webkit.WebSettings s = w.getSettings();
	s.setJavaScriptEnabled(true);
	s.setAllowFileAccess(false);
	s.setAllowContentAccess(false);
	s.setBlockNetworkLoads(true);
	s.setUseWideViewPort(false);
	s.setTextZoom(100);
	w.setInitialScale(100);
	w.setVerticalScrollBarEnabled(false);
	w.setHorizontalScrollBarEnabled(false);
	w.setBackgroundColor(android.graphics.Color.WHITE);
	w.setFocusable(false);
	w.setImportantForAccessibility(android.view.View.IMPORTANT_FOR_ACCESSIBILITY_NO_HIDE_DESCENDANTS);
	w.setWebViewClient(new Files());
	//Beyond the edge of the screen: a view that is not in the window may not draw
	a.addContentView(w, new android.view.ViewGroup.LayoutParams(1123, 1123));
	w.setTranslationX(30000);
	web = w;
}

private void show(final Job j) {
	try {
		open();
		resize(j);
		final int mine = ++visit;
		web.loadUrl(HOST + "page/" + mine);
		//A page that never answers does not stop the others
		UI.postDelayed(new Runnable() { public void run() { if (current == j) finish(j, false); } }, 30000);
	} catch (Throwable e) {
		e.printStackTrace();
		finish(j, false);
	}
}

private static void resize(Job j) {
	android.view.ViewGroup.LayoutParams p = web.getLayoutParams();
	p.width = (int) Math.round(j.width * scale);
	p.height = (int) Math.round(j.height * scale);
	web.setLayoutParams(p);
}

//Answers what the browser asks for: the page, what is beside it, and the fonts. Everything else is refused.
private class Files extends android.webkit.WebViewClient {
	public android.webkit.WebResourceResponse shouldInterceptRequest(android.webkit.WebView v, android.webkit.WebResourceRequest r) {
		String path = r.getUrl().getPath();
		Job j = current;
		java.io.File f = null;
		if ("lotedoc.local".equals(r.getUrl().getHost()) && path != null && j != null && j.page != null) {
			String name = new java.io.File(path).getName();
			if (path.startsWith("/font/")) f = new java.io.File(fonts, name);
			else if (path.matches("/page/\\d+")) f = j.page;
			else if (path.startsWith("/page/")) f = new java.io.File(j.page.getParentFile(), name);
		}
		java.util.Map<String, String> h = new java.util.HashMap<String, String>();
		h.put("Access-Control-Allow-Origin", "*");
		h.put("Cache-Control", "no-store");
		try {
			if (f != null && f.isFile()) {
				String n = f.getName().toLowerCase();
				String type = n.endsWith(".ttf") ? "font/ttf" : n.endsWith(".png") ? "image/png" : n.endsWith(".jpg") || n.endsWith(".jpeg") ? "image/jpeg" : n.endsWith(".svg") ? "image/svg+xml" : n.endsWith(".css") ? "text/css" : "text/html";
				if (f == j.page) type = "text/html";
				return new android.webkit.WebResourceResponse(type, type.startsWith("text") ? "UTF-8" : null, 200, "OK", h, new java.io.FileInputStream(f));
			}
		} catch (java.io.IOException e) {
			e.printStackTrace();
		}
		return new android.webkit.WebResourceResponse("text/plain", "UTF-8", 404, "Not found", h, new java.io.ByteArrayInputStream(new byte[0]));
	}

	public boolean shouldOverrideUrlLoading(android.webkit.WebView v, android.webkit.WebResourceRequest r) { return true; }

	public void onPageFinished(android.webkit.WebView v, String url) {
		if (current != null && url.equals(HOST + "page/" + visit)) look(current, visit);
	}

	//The browser of the system may be ended to free memory: the next document opens another
	public boolean onRenderProcessGone(android.webkit.WebView v, android.webkit.RenderProcessGoneDetail d) {
		((android.view.ViewGroup) v.getParent()).removeView(v);
		v.destroy();
		if (web == v) web = null;
		if (current != null) finish(current, false);
		return true;
	}
}

//Waits until the page is arranged, and asks where each sheet is
private void look(final Job j, final int mine) {
	String find = "(function(){var w=document.documentElement;if(document.fonts.status!='loaded'||" + (j.html ? "false" : "document.title=='-'") + ")return 'wait';var p=Array.from(document.querySelectorAll('.page'));"
		+ (j.html ? "if(!document.body.dataset.pages)p=[];" : "")
		+ "var a=p.length?p.map(function(e){var r=e.getBoundingClientRect();return [r.left+scrollX,r.top+scrollY,r.width,r.height].join(' ')}):Array.from({length:Math.max(1,Math.ceil((w.scrollHeight-4)/" + j.height + "))},function(x,i){return '0 '+i*" + j.height + "+' " + j.width + " " + j.height + "'});"
		+ "return innerWidth+'|'+a.join(',')})()";
	web.evaluateJavascript(find, new android.webkit.ValueCallback<String>() {
		public void onReceiveValue(String answer) {
			if (current != j || mine != visit) return;
			String a = answer == null ? "" : answer.replace("\"", "");
			int bar = a.indexOf('|');
			if (bar < 0) {
				UI.postDelayed(new Runnable() { public void run() { if (current == j && mine == visit) look(j, mine); } }, 40);
				return;
			}
			double wide = Double.parseDouble(a.substring(0, bar));
			if (Math.abs(wide - j.width) > 2 && j.tries++ < 3) {
				//The screen has more pixels than the page: corrects the size once, for all the next ones too
				scale = web.getWidth() / wide;
				resize(j);
				UI.postDelayed(new Runnable() { public void run() { if (current == j && mine == visit) look(j, mine); } }, 120);
				return;
			}
			scale = web.getWidth() / wide;
			final String places = a.substring(bar + 1);
			final boolean[] drawn = { false };
			final Runnable draw = new Runnable() {
				public void run() {
					if (drawn[0] || current != j || mine != visit) return;
					drawn[0] = true;
					draw(j, places);
				}
			};
			web.postVisualStateCallback(mine, new android.webkit.WebView.VisualStateCallback() { public void onComplete(long id) { draw.run(); } });
			UI.postDelayed(draw, 1500);
		}
	});
}

private void draw(final Job j, String places) {
	try {
		String[] all = places.split(",");
		if (j.kind.equals("pdf")) {
			final android.graphics.pdf.PdfDocument d = new android.graphics.pdf.PdfDocument();
			for (int i = 0; i < all.length; i++) {
				double[] p = numbers(all[i]);
				android.graphics.pdf.PdfDocument.Page page = d.startPage(new android.graphics.pdf.PdfDocument.PageInfo.Builder((int) Math.round(p[2] * .75), (int) Math.round(p[3] * .75), i + 1).create());
				paint(page.getCanvas(), p, .75);
				d.finishPage(page);
			}
			WORK.execute(new Runnable() {
				public void run() {
					boolean ok = false;
					java.io.File half = new java.io.File(j.target.getPath() + ".half");
					try (java.io.OutputStream o = new java.io.BufferedOutputStream(new java.io.FileOutputStream(half))) {
						d.writeTo(o);
						ok = true;
					} catch (java.io.IOException e) {
						e.printStackTrace();
					}
					d.close();
					final boolean done = ok && half.renameTo(j.target);
					UI.post(new Runnable() { public void run() { finish(j, done); } });
				}
			});
			return;
		}
		boolean small = j.kind.equals("thumbnail");
		drawPictures(j, all, small ? 1 : all.length, 0);
	} catch (Throwable e) {
		e.printStackTrace();
		finish(j, false);
	}
}

//One at a time, because each one takes a lot of memory
private void drawPictures(final Job j, final String[] places, final int count, final int i) {
	try {
		double[] p = numbers(places[i]);
		double k = j.kind.equals("thumbnail") ? Math.min(1, 420 / Math.max(p[2], p[3])) : PICTURE_SCALE;
		final android.graphics.Bitmap b = android.graphics.Bitmap.createBitmap((int) Math.round(p[2] * k), (int) Math.round(p[3] * k), android.graphics.Bitmap.Config.ARGB_8888);
		android.graphics.Canvas c = new android.graphics.Canvas(b);
		c.drawColor(android.graphics.Color.WHITE);
		paint(c, p, k);
		final java.io.File target = i == 0 ? j.target : new java.io.File(j.target.getPath().replaceAll("\\.png$", "_p" + (i + 1) + ".png"));
		WORK.execute(new Runnable() {
			public void run() {
				boolean ok = false;
				try (java.io.OutputStream o = new java.io.BufferedOutputStream(new java.io.FileOutputStream(target))) {
					ok = b.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, o);
				} catch (java.io.IOException e) {
					e.printStackTrace();
				}
				b.recycle();
				final boolean good = ok;
				UI.post(new Runnable() { public void run() { if (good && i + 1 < count && current == j) drawPictures(j, places, count, i + 1); else finish(j, good); } });
			}
		});
	} catch (Throwable e) {
		e.printStackTrace();
		finish(j, false);
	}
}

private static double[] numbers(String place) {
	String[] v = place.split(" ");
	double[] r = new double[4];
	for (int i = 0; i < 4; i++) r[i] = Double.parseDouble(v[i]);
	return r;
}

private static void paint(android.graphics.Canvas c, double[] place, double size) {
	float k = (float) (size / scale);
	c.save();
	c.scale(k, k);
	c.translate((float) (-place[0] * scale), (float) (-place[1] * scale));
	web.draw(c);
	c.restore();
}

private void finish(Job j, boolean ok) {
	if (current != j) return;
	current = null;
	if (!j.html && j.page != null) j.page.delete();
	j.done.accept(ok);
	next();
}

//---- The same as on the PC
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

public static void wrapPicture(String picture, String target) throws Exception {
	android.graphics.BitmapFactory.Options o = new android.graphics.BitmapFactory.Options();
	o.inJustDecodeBounds = true;
	android.graphics.BitmapFactory.decodeFile(picture, o);
	double w = o.outWidth / (double) PICTURE_SCALE, h = o.outHeight / (double) PICTURE_SCALE;
	String html = String.format(java.util.Locale.ROOT, "<!DOCTYPE html><meta charset=\"utf-8\"><style>@page{size:%.2fpx %.2fpx;margin:0}body{margin:0}img{display:block;width:%.2fpx;height:%.2fpx}</style><img src=\"%s\">",
		w, h, w, h, new java.io.File(picture).getName());
	java.nio.file.Files.write(java.nio.file.Paths.get(target), html.getBytes("UTF-8"));
}

public void join(final java.util.List<?> paths, final String target, final int copies, final int perSheet) {
	final java.util.List<Object> copy = new java.util.ArrayList<Object>(paths);
	WORK.execute(new Runnable() {
		public void run() {
			String result = target;
			try {
				joiner.apply(new Object[] { "join", copy, target, copies, perSheet });
			} catch (Throwable e) {
				e.printStackTrace();
				result = "";
			}
			raise("pdf_joined", result);
		}
	});
}
#End If
