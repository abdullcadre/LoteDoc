B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Joins PDF files, with copies and several pages in each sheet, and separates one PDF into several. Used by PdfTools.
Sub Class_Globals
	Private native As JavaObject
End Sub

Public Sub Initialize
	native = Me
End Sub

'What PdfTools calls: "join" with the paths, the target, the copies and the pages in each sheet;
'or "split" with a PDF and the files whose documents it has.
Public Sub Maker As Object
	Return native.RunMethod("maker", Null)
End Sub

#If Java
public static java.util.function.Function<Object[], Object> maker() {
	return new java.util.function.Function<Object[], Object>() {
		public Object apply(Object[] a) {
			try {
				if (a[0].equals("join")) joinNow((java.util.List<?>) a[1], (String) a[2], (Integer) a[3], (Integer) a[4]);
				else separate((java.io.File) a[1], (java.util.List<java.io.File>) a[2]);
				return "";
			} catch (Exception e) {
				throw new RuntimeException(e);
			}
		}
	};
}

private static java.io.File pdfOf(java.io.File f) {
	String n = f.getName();
	return new java.io.File(f.getParentFile(), n.substring(0, n.lastIndexOf('.')) + ".pdf");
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
	java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
	byte[] part = new byte[16384];
	for (int n; (n = in.read(part)) > 0; ) o.write(part, 0, n);
	return o.toByteArray();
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
#End If
