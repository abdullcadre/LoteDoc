B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Generation engine: reads Excel and fills placeholders in PPTX, DOCX and HTML.
'The heavy work is in Java, the same on PC and Android.
Sub Class_Globals
	Private native As JavaObject
End Sub

Public Sub Initialize
	native = Me
End Sub

'List of rows; each row is an Array As String. The first one has the headings.
Public Sub ReadExcel (Path As String) As List
	Dim rows As List = native.RunMethod("readExcel", Array(Path))
	Return rows
End Sub

Public Sub ReadPlaceholders (Path As String, Format As String) As List
	Dim names As List = native.RunMethod("placeholders", Array(Path, Format))
	Return names
End Sub

'Call once before Fill.
Public Sub LoadTemplate (Path As String, Format As String)
	native.RunMethod("loadTemplate", Array(Path, Format))
End Sub

Public Sub Fill (Values As Map, Target As String)
	native.RunMethod("fill", Array(Values, Target))
End Sub

'Look of the text in position Index of ReadTexts: bold (1 or 0), italic, size, colour (RRGGBB) and align.
'Size is in points; in HTML it is a percentage. Align is left, center, right or empty.
Public Sub ReadFormat (Path As String, Format As String, Index As Int) As Map
	Dim values() As String = native.RunMethod("readFormat", Array(Path, Format, Index))
	Dim m As Map
	m.Initialize
	m.Put("bold", values(0))
	m.Put("italic", values(1))
	m.Put("size", values(2))
	m.Put("color", values(3))
	m.Put("align", values(4))
	Return m
End Sub

'Name: bold, italic, size, color or align, with the values of ReadFormat.
Public Sub WriteFormat (Path As String, Format As String, Index As Int, Name As String, Value As String)
	native.RunMethod("writeFormat", Array(Path, Format, Index, Name, Value))
End Sub

'Copy of the template with a different background in each text. PdfTools uses it to know where each one is.
Public Sub MarkTexts (Path As String, Format As String, Target As String)
	native.RunMethod("markTexts", Array(Path, Format, Target))
End Sub

'The texts of the template, one per paragraph, for the editor.
Public Sub ReadTexts (Path As String, Format As String) As List
	Dim texts As List = native.RunMethod("readTexts", Array(Path, Format))
	Return texts
End Sub

'OldTexts is the list from ReadTexts; NewTexts has the same size and order.
'Fails if the file changed in the meantime.
Public Sub WriteTexts (Path As String, Format As String, OldTexts As List, NewTexts As List)
	native.RunMethod("writeTexts", Array(Path, Format, OldTexts, NewTexts))
End Sub

'"Carga horária" becomes "carga_horaria".
Public Sub Normalize (Text As String) As String
	Return native.RunMethod("normalize", Array(Text))
End Sub

Public Sub SafeFileName (Text As String) As String
	Return native.RunMethod("safeFileName", Array(Text))
End Sub

'Replaces the placeholders in a line of text; unknown ones disappear.
Public Sub FillText (Text As String, Values As Map) As String
	Return native.RunMethod("fillText", Array(Text, Values))
End Sub

'Puts all the files of a folder in a ZIP.
Public Sub ZipFolder (Folder As String, Target As String)
	native.RunMethod("zipFolder", Array(Folder, Target))
End Sub

Public Sub Unzip (Path As String, Folder As String)
	native.RunMethod("unzip", Array(Path, Folder))
End Sub

'Deletes what is inside the app's own Temp folder. Any other folder is refused.
Public Sub EmptyTemp (Folder As String)
	native.RunMethod("emptyTemp", Array(Folder))
End Sub

Public Sub ToJson (Values As Map) As String
	Return native.RunMethod("toJson", Array(Values))
End Sub

'Reads what ToJson wrote: one level, only texts.
Public Sub FromJson (Text As String) As Map
	Dim result As Map
	result.Initialize
	Dim parts() As String = native.RunMethod("fromJson", Array(Text))
	For i = 0 To parts.Length / 2 - 1
		result.Put(parts(2 * i), parts(2 * i + 1))
	Next
	Return result
End Sub

'Documents are in Portuguese: 24 de Dezembro de 2026
Public Sub LongDate (When As Long) As String
	Return native.RunMethod("longDate", Array(When))
End Sub

'Secret kept instead of a PIN: it is not possible to read the PIN from it.
Public Sub HashSecret (Text As String, Salt As String) As String
	Return native.RunMethod("hashSecret", Array(Text, Salt))
End Sub

'Random letters and digits, without those that look alike.
Public Sub RandomText (Length As Int) As String
	Return native.RunMethod("randomText", Array(Length))
End Sub

#If Java
public static String hashSecret(String text, String salt) throws Exception {
	javax.crypto.spec.PBEKeySpec k = new javax.crypto.spec.PBEKeySpec(text.toCharArray(), salt.getBytes("UTF-8"), 120000, 256);
	byte[] b = javax.crypto.SecretKeyFactory.getInstance("PBKDF2WithHmacSHA1").generateSecret(k).getEncoded();
	return new java.math.BigInteger(1, b).toString(16);
}

public static String randomText(int length) {
	String from = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
	java.security.SecureRandom r = new java.security.SecureRandom();
	StringBuilder s = new StringBuilder();
	for (int i = 0; i < length; i++) s.append(from.charAt(r.nextInt(from.length())));
	return s.toString();
}

//---- JSON with one level: returns key, value, key, value...
public static String[] fromJson(String json) {
	java.util.ArrayList<String> out = new java.util.ArrayList<String>();
	int i = 0, n = json == null ? 0 : json.length();
	while (i < n) {
		if (json.charAt(i) != '"') { i++; continue; }
		StringBuilder sb = new StringBuilder();
		i++;
		while (i < n && json.charAt(i) != '"') {
			char c = json.charAt(i);
			if (c == '\\' && i + 1 < n) {
				i++;
				c = json.charAt(i);
				if (c == 'n') c = '\n';
				else if (c == 'r') c = '\r';
				else if (c == 't') c = '\t';
				else if (c == 'b') c = '\b';
				else if (c == 'f') c = '\f';
				else if (c == 'u' && i + 4 < n) {
					c = (char) Integer.parseInt(json.substring(i + 1, i + 5), 16);
					i += 4;
				}
			}
			sb.append(c);
			i++;
		}
		i++;
		out.add(sb.toString());
	}
	return out.toArray(new String[0]);
}

//---- ZIP files (DOCX, PPTX and XLSX are ZIP files with XML inside)
private static byte[] readAll(java.io.InputStream in) throws java.io.IOException {
	java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
	byte[] b = new byte[16384];
	int n;
	while ((n = in.read(b)) > 0) o.write(b, 0, n);
	return o.toByteArray();
}

private static java.util.LinkedHashMap<String, byte[]> openZip(String path) throws java.io.IOException {
	java.util.LinkedHashMap<String, byte[]> m = new java.util.LinkedHashMap<String, byte[]>();
	java.util.zip.ZipInputStream z = new java.util.zip.ZipInputStream(new java.io.BufferedInputStream(new java.io.FileInputStream(path)));
	try {
		java.util.zip.ZipEntry e;
		while ((e = z.getNextEntry()) != null) {
			if (!e.isDirectory()) m.put(e.getName(), readAll(z));
		}
	} finally {
		z.close();
	}
	if (m.isEmpty()) throw new java.io.IOException("The file is damaged or password-protected.");
	return m;
}

private static byte[] zipBytes(java.util.Map<String, byte[]> parts) throws java.io.IOException {
	java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
	java.util.zip.ZipOutputStream z = new java.util.zip.ZipOutputStream(o);
	for (java.util.Map.Entry<String, byte[]> e : parts.entrySet()) {
		z.putNextEntry(new java.util.zip.ZipEntry(e.getKey()));
		z.write(e.getValue());
		z.closeEntry();
	}
	z.close();
	return o.toByteArray();
}

private static boolean hasText(String name, String format) {
	if (format.equals("DOCX")) return name.matches("word/(document|header\\d*|footer\\d*|footnotes|endnotes)\\.xml");
	return name.matches("ppt/slides/slide\\d+\\.xml");
}

//---- Placeholders
private static final java.util.regex.Pattern MARK = java.util.regex.Pattern.compile("\\{\\{\\s*([^{}]{1,60}?)\\s*\\}\\}");
private static final java.util.regex.Pattern PIECE = java.util.regex.Pattern.compile("</?(?:w|a):p[ >/]|<(w|a):t(?: [^>]*)?>([^<]*)</\\1:t>");

//"Carga horária" and "carga_horaria" become the same name
public static String normalize(String s) {
	s = java.text.Normalizer.normalize(s.trim(), java.text.Normalizer.Form.NFD).replaceAll("\\p{M}+", "");
	return s.toLowerCase(java.util.Locale.ROOT).replaceAll("[^a-z0-9]+", "_").replaceAll("^_+|_+$", "");
}

private static String unescape(String s) {
	return s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'").replace("&#160;", "\u00a0").replace("&amp;", "&");
}

private static String escape(String s) {
	StringBuilder b = new StringBuilder();
	for (int i = 0; i < s.length(); i++) {
		char c = s.charAt(i);
		if (c == '&') b.append("&amp;");
		else if (c == '<') b.append("&lt;");
		else if (c == '>') b.append("&gt;");
		else if (c >= 32 || c == '\t' || c == '\n') b.append(c);
	}
	return b.toString();
}

//Office often splits {{name}} into several runs. The texts of each paragraph are joined here,
//placeholders are replaced, and the value goes into the run where the placeholder starts,
//so the formatting is kept. With values = null, it only collects the names.
private static String processXml(String xml, java.util.Map<String, String> values, java.util.Set<String> names) {
	java.util.List<int[]> pos = new java.util.ArrayList<int[]>();
	java.util.List<String> texts = new java.util.ArrayList<String>();
	java.util.Map<Integer, String> changed = new java.util.TreeMap<Integer, String>();
	java.util.List<int[]> all = new java.util.ArrayList<int[]>();
	java.util.regex.Matcher m = PIECE.matcher(xml);
	while (m.find()) {
		if (m.group(1) == null) {
			processParagraph(texts, all.size() - texts.size(), values, names, changed);
			texts.clear();
		} else {
			all.add(new int[] { m.start(), m.end() });
			texts.add(unescape(m.group(2)));
		}
	}
	processParagraph(texts, all.size() - texts.size(), values, names, changed);
	return rebuild(xml, all, changed);
}

//Puts the changed runs back into the document.
private static String rebuild(String xml, java.util.List<int[]> all, java.util.Map<Integer, String> changed) {
	if (changed.isEmpty()) return xml;
	StringBuilder r = new StringBuilder(xml.length() + 256);
	int last = 0;
	for (java.util.Map.Entry<Integer, String> n : changed.entrySet()) {
		int[] p = all.get(n.getKey());
		boolean word = xml.charAt(p[0] + 1) == 'w';
		String t = escape(n.getValue());
		r.append(xml, last, p[0]);
		if (word) {
			t = t.replace("\n", "</w:t><w:br/><w:t xml:space=\"preserve\">");
			r.append("<w:t xml:space=\"preserve\">").append(t).append("</w:t>");
		} else {
			r.append("<a:t>").append(t.replace("\n", " ")).append("</a:t>");
		}
		last = p[1];
	}
	return r.append(xml, last, xml.length()).toString();
}

private static void processParagraph(java.util.List<String> texts, int base, java.util.Map<String, String> values,
		java.util.Set<String> names, java.util.Map<Integer, String> changed) {
	if (texts.isEmpty()) return;
	StringBuilder joined = new StringBuilder();
	int[] start = new int[texts.size() + 1];
	for (int i = 0; i < texts.size(); i++) {
		start[i] = joined.length();
		joined.append(texts.get(i));
	}
	start[texts.size()] = joined.length();
	java.util.regex.Matcher m = MARK.matcher(joined);
	StringBuilder[] output = null;
	int done = 0;
	while (m.find()) {
		String name = normalize(m.group(1));
		if (name.length() == 0) continue;
		if (values == null) { names.add(name); continue; }
		String value = values.get(name);
		if (value == null) continue;
		if (output == null) {
			output = new StringBuilder[texts.size()];
			for (int i = 0; i < output.length; i++) output[i] = new StringBuilder();
		}
		copyRange(joined, start, output, done, m.start());
		output[pieceAt(start, m.start())].append(value);
		done = m.end();
	}
	if (output == null) return;
	copyRange(joined, start, output, done, joined.length());
	for (int i = 0; i < output.length; i++) {
		if (!output[i].toString().equals(texts.get(i))) changed.put(base + i, output[i].toString());
	}
}

private static int pieceAt(int[] start, int p) {
	for (int i = 0; i < start.length - 1; i++) if (p < start[i + 1]) return i;
	return start.length - 2;
}

private static void copyRange(CharSequence joined, int[] start, StringBuilder[] output, int from, int to) {
	for (int p = from; p < to; p++) output[pieceAt(start, p)].append(joined.charAt(p));
}

private static String readHtml(String path) throws java.io.IOException {
	java.io.InputStream in = new java.io.FileInputStream(path);
	byte[] b;
	try { b = readAll(in); } finally { in.close(); }
	String s;
	try {
		s = java.nio.charset.Charset.forName("UTF-8").newDecoder().decode(java.nio.ByteBuffer.wrap(b)).toString();
	} catch (java.nio.charset.CharacterCodingException e) {
		s = new String(b, "windows-1252").replaceAll("(?i)charset=(\"?)(windows-1252|iso-8859-1)", "charset=$1utf-8");
	}
	return s.startsWith("\ufeff") ? s.substring(1) : s;
}

//Placeholder names in the template, without repeats, in order of appearance.
public java.util.List<Object> placeholders(String path, String format) throws Exception {
	java.util.LinkedHashSet<String> names = new java.util.LinkedHashSet<String>();
	if (format.equals("HTML")) {
		java.util.regex.Matcher m = MARK.matcher(unescape(readHtml(path)));
		while (m.find()) { String n = normalize(m.group(1)); if (n.length() > 0) names.add(n); }
	} else {
		for (java.util.Map.Entry<String, byte[]> e : openZip(path).entrySet()) {
			if (hasText(e.getKey(), format)) processXml(new String(e.getValue(), "UTF-8"), null, names);
		}
	}
	return new java.util.ArrayList<Object>(names);
}

//The template stays in memory, so it is not read from disk once per person.
private java.util.LinkedHashMap<String, byte[]> templateZip;
private String templateHtml, templateFormat;

public void loadTemplate(String path, String format) throws Exception {
	templateFormat = format;
	templateZip = null;
	templateHtml = null;
	if (format.equals("HTML")) {
		//Templates need no scripts; removing them avoids surprises in files from others
		templateHtml = readHtml(path).replaceAll("(?is)<script\\b.*?</script\\s*>", "").replaceAll("(?i)\\son[a-z]+\\s*=\\s*(\"[^\"]*\"|'[^']*')", "");
	} else {
		templateZip = openZip(path);
	}
}

public void fill(java.util.Map<Object, Object> data, String target) throws Exception {
	java.util.Map<String, String> values = new java.util.HashMap<String, String>();
	for (java.util.Map.Entry<Object, Object> e : data.entrySet())
		values.put(String.valueOf(e.getKey()), e.getValue() == null ? "" : String.valueOf(e.getValue()).replace("\r\n", "\n").replace('\r', '\n'));
	java.io.OutputStream f = new java.io.BufferedOutputStream(new java.io.FileOutputStream(target));
	try {
		if (templateHtml != null) {
			java.util.regex.Matcher m = MARK.matcher(templateHtml);
			StringBuilder r = new StringBuilder();
			int last = 0;
			while (m.find()) {
				String v = values.get(normalize(m.group(1)));
				if (v == null) continue;
				r.append(templateHtml, last, m.start()).append(escape(v).replace("\"", "&quot;").replace("\n", "<br>"));
				last = m.end();
			}
			f.write(r.append(templateHtml, last, templateHtml.length()).toString().getBytes("UTF-8"));
		} else {
			java.util.Map<String, byte[]> parts = new java.util.LinkedHashMap<String, byte[]>(templateZip);
			for (java.util.Map.Entry<String, byte[]> e : parts.entrySet()) {
				if (hasText(e.getKey(), templateFormat)) e.setValue(processXml(new String(e.getValue(), "UTF-8"), values, null).getBytes("UTF-8"));
			}
			f.write(zipBytes(parts));
		}
	} finally {
		f.close();
	}
}

//---- Template texts, for the editor
private static final java.util.regex.Pattern HTML_TEXT = java.util.regex.Pattern.compile("(?is)<!--.*?-->|<(head|style|script)\\b.*?</\\1\\s*>|<[^>]+>|([^<]+)");

//With newTexts = null it only collects; otherwise it returns the document with the new texts.
private static String walkHtml(String html, java.util.List<Object> found, java.util.List<?> newTexts) {
	StringBuilder r = new StringBuilder();
	java.util.regex.Matcher m = HTML_TEXT.matcher(html);
	int last = 0;
	while (m.find()) {
		if (m.group(2) == null) continue;
		String shown = unescape(m.group(2)).replaceAll("\\s+", " ").trim();
		if (shown.length() == 0) continue;
		int i = found.size();
		found.add(shown);
		if (newTexts == null || shown.equals(String.valueOf(newTexts.get(i)))) continue;
		String raw = m.group(2), body = raw.trim();
		int from = m.start(2) + raw.indexOf(body);
		//Entities the user did not touch, such as &eacute;, stay as they are
		String t = escape(String.valueOf(newTexts.get(i))).replaceAll("&amp;(#?\\w+;)", "&$1").replace("\n", "<br>");
		r.append(html, last, from).append(t);
		last = from + body.length();
	}
	return r.append(html, last, html.length()).toString();
}

private static String walkXml(String xml, java.util.List<Object> found, java.util.List<?> newTexts) {
	java.util.List<int[]> all = new java.util.ArrayList<int[]>();
	java.util.List<String> texts = new java.util.ArrayList<String>();
	java.util.Map<Integer, String> changed = new java.util.TreeMap<Integer, String>();
	java.util.regex.Matcher m = PIECE.matcher(xml);
	boolean more = true;
	while (more) {
		more = m.find();
		if (more && m.group(1) != null) {
			all.add(new int[] { m.start(), m.end() });
			texts.add(unescape(m.group(2)));
			continue;
		}
		StringBuilder b = new StringBuilder();
		for (String s : texts) b.append(s);
		if (b.toString().trim().length() > 0) {
			int i = found.size();
			found.add(b.toString());
			if (newTexts != null) spread(texts, b.toString(), String.valueOf(newTexts.get(i)), all.size() - texts.size(), changed);
		}
		texts.clear();
	}
	return rebuild(xml, all, changed);
}

//Only the part that changed goes into the run where the change starts, so bold words stay bold.
private static void spread(java.util.List<String> texts, String before, String after, int base, java.util.Map<Integer, String> changed) {
	if (before.equals(after)) return;
	int max = Math.min(before.length(), after.length()), p = 0, s = 0;
	while (p < max && before.charAt(p) == after.charAt(p)) p++;
	while (s < max - p && before.charAt(before.length() - 1 - s) == after.charAt(after.length() - 1 - s)) s++;
	int[] start = new int[texts.size() + 1];
	StringBuilder[] output = new StringBuilder[texts.size()];
	for (int i = 0; i < output.length; i++) {
		start[i + 1] = start[i] + texts.get(i).length();
		output[i] = new StringBuilder();
	}
	copyRange(before, start, output, 0, p);
	output[pieceAt(start, p == before.length() || s + p == before.length() && p > 0 ? p - 1 : p)].append(after, p, after.length() - s);
	copyRange(before, start, output, before.length() - s, before.length());
	for (int i = 0; i < output.length; i++) {
		if (!output[i].toString().equals(texts.get(i))) changed.put(base + i, output[i].toString());
	}
}

public java.util.List<Object> readTexts(String path, String format) throws Exception {
	java.util.List<Object> found = new java.util.ArrayList<Object>();
	if (format.equals("HTML")) walkHtml(readHtml(path), found, null);
	else for (java.util.Map.Entry<String, byte[]> e : openZip(path).entrySet()) {
		if (hasText(e.getKey(), format)) walkXml(new String(e.getValue(), "UTF-8"), found, null);
	}
	return found;
}

public void writeTexts(String path, String format, java.util.List<?> oldTexts, java.util.List<?> newTexts) throws Exception {
	if (!readTexts(path, format).equals(oldTexts)) throw new java.io.IOException("The template was changed in another program.");
	java.util.List<Object> found = new java.util.ArrayList<Object>();
	byte[] result;
	if (format.equals("HTML")) {
		result = walkHtml(readHtml(path), found, newTexts).getBytes("UTF-8");
	} else {
		java.util.Map<String, byte[]> parts = openZip(path);
		for (java.util.Map.Entry<String, byte[]> e : parts.entrySet()) {
			if (hasText(e.getKey(), format)) e.setValue(walkXml(new String(e.getValue(), "UTF-8"), found, newTexts).getBytes("UTF-8"));
		}
		result = zipBytes(parts);
	}
	java.io.OutputStream f = new java.io.FileOutputStream(path);
	try { f.write(result); } finally { f.close(); }
}

//---- Formatting of the template texts
private static final java.util.List<String> WORD_RUN = java.util.Arrays.asList(("rStyle rFonts b bCs i iCs caps smallCaps strike dstrike outline shadow emboss imprint noProof snapToGrid vanish webHidden "
	+ "color spacing w kern position sz szCs highlight u effect bdr shd fitText vertAlign rtl cs em lang eastAsianLayout specVanish oMath").split(" "));
private static final java.util.List<String> WORD_PARAGRAPH = java.util.Arrays.asList(("pStyle keepNext keepLines pageBreakBefore framePr widowControl numPr suppressLineNumbers pBdr shd tabs suppressAutoHyphens "
	+ "kinsoku wordWrap overflowPunct topLinePunct autoSpaceDE autoSpaceDN bidi adjustRightInd snapToGrid spacing ind contextualSpacing mirrorIndents suppressOverlap jc textDirection textAlignment "
	+ "textboxTightWrap outlineLvl divId cnfStyle rPr sectPr pPrChange").split(" "));
private static final java.util.List<String> SLIDE_RUN = java.util.Arrays.asList(("ln noFill solidFill gradFill blipFill pattFill grpFill effectLst effectDag highlight uLnTx uLn uFillTx uFill "
	+ "latin ea cs sym hlinkClick hlinkMouseOver rtl extLst").split(" "));

//Background that identifies a text. PdfTools.indexOf does the opposite.
private static String markOf(int index) {
	int n = index + 1;
	return String.format("%02X%02X%02X", 40 + 30 * (n % 7), 40 + 30 * (n / 7 % 7), 40 + 30 * (n / 49 % 7));
}

//The elements directly inside a piece of XML: start, end.
private static java.util.List<int[]> parts(String xml) {
	java.util.List<int[]> r = new java.util.ArrayList<int[]>();
	java.util.regex.Matcher m = java.util.regex.Pattern.compile("<(/?)[A-Za-z][^>]*?(/?)>").matcher(xml);
	int depth = 0, start = 0;
	while (m.find()) {
		if (m.group(1).length() > 0) {
			if (--depth == 0) r.add(new int[] { start, m.end() });
		} else {
			if (depth == 0) start = m.start();
			if (m.group(2).length() == 0) depth++;
			else if (depth == 0) r.add(new int[] { start, m.end() });
		}
	}
	return r;
}

private static String nameAt(String xml, int start) {
	int i = xml.indexOf(':', start) + 1, e = i;
	while (e < xml.length() && Character.isLetterOrDigit(xml.charAt(e))) e++;
	return xml.substring(i, e);
}

//Replaces the elements called remove by a new one, in the place the format requires.
private static String place(String inner, java.util.List<String> order, String name, String element, String... remove) {
	java.util.List<String> gone = java.util.Arrays.asList(remove);
	StringBuilder b = new StringBuilder();
	boolean done = element.length() == 0;
	for (int[] p : parts(inner)) {
		String n = nameAt(inner, p[0]);
		if (n.equals(name) || gone.contains(n)) continue;
		if (!done && order.indexOf(n) > order.indexOf(name)) {
			b.append(element);
			done = true;
		}
		b.append(inner, p[0], p[1]);
	}
	if (!done) b.append(element);
	return b.toString();
}

private static String attribute(String tag, String name) {
	java.util.regex.Matcher m = java.util.regex.Pattern.compile("\\s" + name + "=\"([^\"]*)\"").matcher(tag);
	return m.find() ? m.group(1) : "";
}

private static String withAttribute(String tag, String name, String value) {
	tag = tag.replaceAll("\\s" + name + "=\"[^\"]*\"", "");
	int e = tag.endsWith("/>") ? tag.length() - 2 : tag.length() - 1;
	return tag.substring(0, e) + " " + name + "=\"" + value + "\"" + tag.substring(e);
}

//Limits of the properties element (rPr or pPr) that starts at p, or null if there is none.
private static int[] properties(String xml, int p, String tag) {
	if (!xml.startsWith("<" + tag, p) || " />".indexOf(xml.charAt(p + tag.length() + 1)) < 0) return null;
	int e = xml.indexOf('>', p) + 1;
	if (xml.charAt(e - 2) == '/') return new int[] { p, e };
	return new int[] { p, xml.indexOf("</" + tag + ">", p) + tag.length() + 3 };
}

private static String openTag(String element) { return element.substring(0, element.indexOf('>') + 1); }

private static String inside(String element) {
	int a = element.indexOf('>') + 1, b = element.lastIndexOf("</");
	return b < a ? "" : element.substring(a, b);
}

//New properties of a run or paragraph. old is empty when it has none.
private static String changed(String old, boolean word, String name, String value) {
	boolean align = name.equals("align");
	String tag = (word ? "w:" : "a:") + (align ? "pPr" : "rPr");
	String open = old.length() == 0 ? "<" + tag + ">" : openTag(old), inner = inside(old);
	if (open.endsWith("/>")) open = open.substring(0, open.length() - 2) + ">";
	if (word) {
		String v = " w:val=\"" + value + "\"/>";
		if (align) inner = place(inner, WORD_PARAGRAPH, "jc", "<w:jc" + v);
		if (name.equals("bold")) inner = place(place(inner, WORD_RUN, "bCs", ""), WORD_RUN, "b", "<w:b" + v);
		if (name.equals("italic")) inner = place(place(inner, WORD_RUN, "iCs", ""), WORD_RUN, "i", "<w:i" + v);
		if (name.equals("color")) inner = place(inner, WORD_RUN, "color", "<w:color" + v);
		if (name.equals("size")) {
			v = " w:val=\"" + Math.round(Double.parseDouble(value) * 2) + "\"/>";
			inner = place(place(inner, WORD_RUN, "szCs", "<w:szCs" + v), WORD_RUN, "sz", "<w:sz" + v);
		}
		if (name.equals("mark")) inner = place(inner, WORD_RUN, "shd", "<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"" + value + "\"/>", "highlight");
	} else {
		if (align) open = withAttribute(open, "algn", value.equals("center") ? "ctr" : value.equals("right") ? "r" : "l");
		if (name.equals("bold")) open = withAttribute(open, "b", value);
		if (name.equals("italic")) open = withAttribute(open, "i", value);
		if (name.equals("size")) open = withAttribute(open, "sz", "" + Math.round(Double.parseDouble(value) * 100));
		String c = "<a:srgbClr val=\"" + value + "\"/>";
		if (name.equals("color")) inner = place(inner, SLIDE_RUN, "solidFill", "<a:solidFill>" + c + "</a:solidFill>", "noFill", "gradFill", "blipFill", "pattFill", "grpFill");
		if (name.equals("mark")) inner = place(inner, SLIDE_RUN, "highlight", "<a:highlight>" + c + "</a:highlight>");
	}
	return open + inner + "</" + tag + ">";
}

//Goes through the texts in the same order as walkXml. count[0] is the position of the next one.
//Changes the text in position wanted, or marks all of them if wanted is -1. With read, only collects its look.
private static String formatXml(String xml, int[] count, int wanted, String name, String value, String[] read) {
	java.util.TreeMap<Integer, int[]> places = new java.util.TreeMap<Integer, int[]>();
	java.util.Map<Integer, String> texts = new java.util.HashMap<Integer, String>();
	java.util.List<Integer> pieces = new java.util.ArrayList<Integer>();
	StringBuilder shown = new StringBuilder();
	java.util.regex.Matcher m = PIECE.matcher(xml);
	int paragraph = -1;
	boolean more = true;
	while (more) {
		more = m.find();
		if (more && m.group(1) != null) {
			pieces.add(m.start());
			shown.append(unescape(m.group(2)));
			continue;
		}
		if (shown.toString().trim().length() > 0) {
			int i = count[0]++;
			if (wanted == -1 || wanted == i) {
				boolean word = xml.charAt(pieces.get(0) + 1) == 'w';
				String w = word ? "w:" : "a:";
				if (read != null || name.equals("align")) {
					int[] pp = paragraph < 0 ? null : properties(xml, xml.indexOf('>', paragraph) + 1, w + "pPr");
					String old = pp == null ? "" : xml.substring(pp[0], pp[1]);
					if (read != null) {
						readLook(old, word, read, true);
						//Where to look for the size when the text does not have its own
						int shape = word ? -1 : Math.max(xml.lastIndexOf("<p:sp>", pieces.get(0)), xml.lastIndexOf("<p:sp ", pieces.get(0)));
						int table = word ? -1 : xml.lastIndexOf("<a:tbl>", pieces.get(0));
						read[6] = word ? old : shape > table ? xml.substring(shape, pieces.get(0)) : "";
					}
					else if (paragraph >= 0) {
						int at = xml.indexOf('>', paragraph) + 1;
						places.put(at, new int[] { at, pp == null ? at : pp[1] });
						texts.put(at, changed(old, word, name, value));
					}
				}
				if (read != null || !name.equals("align")) for (int p : pieces) {
					int run = Math.max(xml.lastIndexOf("<" + w + "r>", p), xml.lastIndexOf("<" + w + "r ", p));
					if (!word) run = Math.max(run, xml.lastIndexOf("<a:fld ", p));
					if (run < 0) continue;
					int at = xml.indexOf('>', run) + 1;
					int[] rp = properties(xml, at, w + "rPr");
					String old = rp == null ? "" : xml.substring(rp[0], rp[1]);
					if (read != null) { readLook(old, word, read, false); break; }
					places.put(at, new int[] { at, rp == null ? at : rp[1] });
					texts.put(at, changed(old, word, name, wanted == -1 ? markOf(i) : value));
				}
			}
		}
		pieces.clear();
		shown.setLength(0);
		if (more) paragraph = xml.charAt(m.start() + 1) == '/' ? -1 : m.start();
	}
	StringBuilder r = new StringBuilder(xml.length() + 1024);
	int last = 0;
	for (int[] p : places.values()) {
		r.append(xml, last, p[0]).append(texts.get(p[0]));
		last = p[1];
	}
	return r.append(xml, last, xml.length()).toString();
}

private static void readLook(String old, boolean word, String[] look, boolean paragraph) {
	if (old.length() == 0) return;
	String open = openTag(old), inner = inside(old);
	if (!word) {
		if (paragraph) {
			String a = attribute(open, "algn");
			look[4] = a.equals("ctr") ? "center" : a.equals("r") ? "right" : a.equals("l") ? "left" : "";
			return;
		}
		if (attribute(open, "b").matches("1|true")) look[0] = "1";
		if (attribute(open, "i").matches("1|true")) look[1] = "1";
		if (attribute(open, "sz").length() > 0) look[2] = "" + Integer.parseInt(attribute(open, "sz")) / 100.0;
	}
	for (int[] p : parts(inner)) {
		String e = inner.substring(p[0], p[1]), n = nameAt(inner, p[0]), v = attribute(openTag(e), "w:val");
		if (!word) {
			if (n.equals("solidFill")) look[3] = attribute(e, "val");
		} else if (paragraph) {
			if (n.equals("jc")) look[4] = v.equals("start") ? "left" : v.equals("end") ? "right" : v;
		} else {
			boolean on = !v.matches("0|false|off|none");
			if (n.equals("b")) look[0] = on ? "1" : "0";
			if (n.equals("i")) look[1] = on ? "1" : "0";
			if (n.equals("sz")) look[2] = "" + Integer.parseInt(v) / 2.0;
			if (n.equals("color")) look[3] = v;
		}
	}
}

//HTML: the look goes in a span around the text.
private static final String SPAN = "<span data-lotedoc=\"\" style=\"";

private static String formatHtml(String html, int wanted, String name, String value, String[] read) {
	StringBuilder r = new StringBuilder();
	java.util.regex.Matcher m = HTML_TEXT.matcher(html);
	int last = 0, i = -1;
	while (m.find()) {
		if (m.group(2) == null || unescape(m.group(2)).replaceAll("\\s+", " ").trim().length() == 0) continue;
		i++;
		if (wanted != -1 && wanted != i) continue;
		String raw = m.group(2), body = raw.trim(), style = "";
		int from = m.start(2) + raw.indexOf(body), to = from + body.length(), open = html.lastIndexOf('<', from);
		boolean ours = open >= last && html.startsWith(SPAN, open) && html.indexOf('>', open) + 1 == from && html.startsWith("</span>", to);
		if (ours) {
			style = html.substring(open + SPAN.length(), html.indexOf('"', open + SPAN.length()));
			from = open;
			to += 7;
		}
		java.util.Map<String, String> css = new java.util.LinkedHashMap<String, String>();
		for (String s : style.split(";")) if (s.indexOf(':') > 0) css.put(s.substring(0, s.indexOf(':')).trim(), s.substring(s.indexOf(':') + 1).trim());
		if (read != null) {
			if ("700".equals(css.get("font-weight"))) read[0] = "1";
			if ("italic".equals(css.get("font-style"))) read[1] = "1";
			if (css.containsKey("font-size")) read[2] = css.get("font-size").replace("%", "");
			if (css.containsKey("color")) read[3] = css.get("color").replace("#", "");
			return html;
		}
		if (name.equals("bold")) css.put("font-weight", value.equals("1") ? "700" : "400");
		if (name.equals("italic")) css.put("font-style", value.equals("1") ? "italic" : "normal");
		if (name.equals("size")) css.put("font-size", value + "%");
		if (name.equals("color")) css.put("color", "#" + value);
		if (name.equals("mark")) css.put("background", "#" + markOf(i));
		r.append(html, last, from).append(SPAN);
		for (java.util.Map.Entry<String, String> e : css.entrySet()) r.append(e.getKey()).append(":").append(e.getValue()).append(";");
		r.append("\">").append(body).append("</span>");
		last = to;
	}
	return r.append(html, last, html.length()).toString();
}

private static byte[] format(String path, String format, int index, String name, String value, String[] read) throws Exception {
	if (format.equals("HTML")) return formatHtml(readHtml(path), index, name, value, read).getBytes("UTF-8");
	java.util.Map<String, byte[]> files = openZip(path);
	int[] count = { 0 };
	for (java.util.Map.Entry<String, byte[]> e : files.entrySet()) {
		if (!hasText(e.getKey(), format)) continue;
		String xml = new String(e.getValue(), "UTF-8"), after = formatXml(xml, count, index, name, value, read);
		if (read != null && read[5] == null && read[6] != null) read[5] = e.getKey();
		if (read == null) e.setValue(after.getBytes("UTF-8"));
	}
	return read != null ? null : zipBytes(files);
}

private static void save(byte[] data, String path) throws java.io.IOException {
	java.io.OutputStream f = new java.io.FileOutputStream(path);
	try { f.write(data); } finally { f.close(); }
}

private static String find(String text, String pattern) {
	java.util.regex.Matcher m = java.util.regex.Pattern.compile("(?s)" + pattern).matcher(text);
	return m.find() ? m.group(1) : "";
}

private static String textOf(java.util.Map<String, byte[]> files, String name) throws java.io.IOException {
	byte[] b = files.get(name);
	return b == null ? "" : new String(b, "UTF-8");
}

//File that a slide or a layout is based on.
private static String basedOn(java.util.Map<String, byte[]> files, String name, String kind) throws java.io.IOException {
	int p = name.lastIndexOf('/') + 1;
	String target = find(textOf(files, name.substring(0, p) + "_rels/" + name.substring(p) + ".rels"), "Target=\"[^\"]*?(" + kind + "\\d+\\.xml)\"");
	return "ppt/" + kind + "s/" + target;
}

//Size that comes from the style of the paragraph, or from the layout of the slide.
private static String inheritedSize(java.util.Map<String, byte[]> files, String format, String part, String place) throws java.io.IOException {
	if (part == null) part = "";
	if (place == null) place = "";
	if (format.equals("DOCX")) {
		String styles = textOf(files, "word/styles.xml"), id = find(place, "<w:pStyle w:val=\"([^\"]*)\"");
		if (id.length() == 0) id = find(styles, "<w:style (?=[^>]*w:type=\"paragraph\")(?=[^>]*w:default=\"1\")[^>]*w:styleId=\"([^\"]*)\"");
		for (int i = 0; i < 12 && id.length() > 0; i++) {
			String style = find(styles, "(<w:style [^>]*w:styleId=\"" + java.util.regex.Pattern.quote(id) + "\".*?</w:style>)"), sz = find(style, "<w:sz w:val=\"(\\d+)\"");
			if (sz.length() > 0) return "" + Integer.parseInt(sz) / 2.0;
			id = find(style, "<w:basedOn w:val=\"([^\"]*)\"");
		}
		String sz = find(find(styles, "<w:docDefaults>(.*?)</w:docDefaults>"), "<w:sz w:val=\"(\\d+)\"");
		return sz.length() > 0 ? "" + Integer.parseInt(sz) / 2.0 : "10";
	}
	String first = "<a:lvl1pPr.*?<a:defRPr[^>]*\\ssz=\"(\\d+)\"", sz = find(find(place, "<a:lstStyle>(.*?)</a:lstStyle>"), first);
	String holder = find(place, "(<p:ph[^>]*>)");
	if (sz.length() == 0 && holder.length() > 0) {
		String type = attribute(holder, "type"), idx = attribute(holder, "idx");
		String layout = basedOn(files, part, "slideLayout"), master = basedOn(files, layout, "slideMaster");
		for (String name : new String[] { layout, master }) {
			java.util.regex.Matcher m = java.util.regex.Pattern.compile("(?s)<p:sp>.*?</p:sp>").matcher(textOf(files, name));
			while (m.find() && sz.length() == 0) {
				String h = find(m.group(), "(<p:ph[^>]*>)");
				if (h.length() == 0) continue;
				boolean same = idx.length() > 0 && idx.equals(attribute(h, "idx")) || type.length() > 0 && type.equals(attribute(h, "type"));
				if (same) sz = find(find(m.group(), "<a:lstStyle>(.*?)</a:lstStyle>"), first);
			}
		}
		if (sz.length() == 0) {
			String style = type.equals("title") || type.equals("ctrTitle") ? "titleStyle" : type.matches("|body|subTitle|obj") ? "bodyStyle" : "otherStyle";
			sz = find(find(textOf(files, master), "<p:" + style + ">(.*?)</p:" + style + ">"), first);
		}
	}
	return sz.length() > 0 ? "" + Integer.parseInt(sz) / 100.0 : "18";
}

public static String[] readFormat(String path, String format, int index) throws Exception {
	String[] look = { "0", "0", format.equals("HTML") ? "100" : "", "", "", null, null };
	format(path, format, index, "", "", look);
	if (look[2].length() == 0) look[2] = inheritedSize(openZip(path), format, look[5], look[6]);
	if (look[2].endsWith(".0")) look[2] = look[2].substring(0, look[2].length() - 2);
	return look;
}

public static void writeFormat(String path, String format, int index, String name, String value) throws Exception {
	save(format(path, format, index, name, value, null), path);
}

public static void markTexts(String path, String format, String target) throws Exception {
	save(format(path, format, -1, "mark", "", null), target);
}

//---- Excel
private static org.w3c.dom.Element xmlRoot(byte[] b) throws Exception {
	javax.xml.parsers.DocumentBuilderFactory f = javax.xml.parsers.DocumentBuilderFactory.newInstance();
	f.setNamespaceAware(false);
	javax.xml.parsers.DocumentBuilder d = f.newDocumentBuilder();
	//Never fetch anything outside the file
	d.setEntityResolver(new org.xml.sax.EntityResolver() {
		public org.xml.sax.InputSource resolveEntity(String a, String s) { return new org.xml.sax.InputSource(new java.io.StringReader("")); }
	});
	return d.parse(new java.io.ByteArrayInputStream(b)).getDocumentElement();
}

private static java.util.List<org.w3c.dom.Element> children(org.w3c.dom.Node parent, String name) {
	java.util.List<org.w3c.dom.Element> l = new java.util.ArrayList<org.w3c.dom.Element>();
	for (org.w3c.dom.Node n = parent.getFirstChild(); n != null; n = n.getNextSibling()) {
		if (n.getNodeType() != 1) continue;
		String t = n.getNodeName();
		if (t.substring(t.indexOf(':') + 1).equals(name)) l.add((org.w3c.dom.Element) n);
	}
	return l;
}

private static org.w3c.dom.Element child(org.w3c.dom.Node parent, String name) {
	java.util.List<org.w3c.dom.Element> l = children(parent, name);
	return l.isEmpty() ? null : l.get(0);
}

private static String richText(org.w3c.dom.Element si) {
	StringBuilder b = new StringBuilder();
	for (org.w3c.dom.Element t : children(si, "t")) b.append(t.getTextContent());
	for (org.w3c.dom.Element r : children(si, "r")) for (org.w3c.dom.Element t : children(r, "t")) b.append(t.getTextContent());
	return b.toString();
}

private static final String[] MONTHS = { "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro" };

public static String longDate(long when) {
	java.util.Calendar c = java.util.Calendar.getInstance();
	c.setTimeInMillis(when);
	return c.get(java.util.Calendar.DAY_OF_MONTH) + " de " + MONTHS[c.get(java.util.Calendar.MONTH)] + " de " + c.get(java.util.Calendar.YEAR);
}

//0 = number, 1 = date, 2 = time
private static int formatKind(int id, String code) {
	if (id >= 14 && id <= 17 || id == 22) return 1;
	if (id >= 18 && id <= 21 || id >= 45 && id <= 47) return 2;
	if (code == null) return 0;
	String s = code.toLowerCase(java.util.Locale.ROOT).replaceAll("\"[^\"]*\"|\\\\.|\\[[^\\]]*\\]", "");
	if (s.indexOf('d') >= 0 || s.indexOf('y') >= 0 || s.indexOf('a') >= 0 && s.indexOf('m') >= 0 && s.indexOf('h') < 0) return 1;
	return s.indexOf('h') >= 0 || s.indexOf(":ss") >= 0 ? 2 : 0;
}

private static String number(String v, int kind, boolean from1904) {
	double d;
	try { d = Double.parseDouble(v); } catch (NumberFormatException e) { return v; }
	if (kind == 1) {
		java.util.Calendar c = java.util.Calendar.getInstance();
		c.clear();
		if (from1904) c.set(1904, 0, 1); else c.set(1899, 11, 30);
		c.add(java.util.Calendar.DAY_OF_MONTH, (int) Math.floor(d));
		return longDate(c.getTimeInMillis());
	}
	if (kind == 2) {
		int min = (int) Math.round((d - Math.floor(d)) * 1440) % 1440;
		return String.format(java.util.Locale.ROOT, "%02d:%02d", min / 60, min % 60);
	}
	return new java.math.BigDecimal(d).round(new java.math.MathContext(15)).stripTrailingZeros().toPlainString().replace('.', ',');
}

//First visible sheet. The first row of the list has the headings; empty rows are left out.
public java.util.List<Object> readExcel(String path) throws Exception {
	java.util.Map<String, byte[]> z = openZip(path);
	if (!z.containsKey("xl/workbook.xml")) throw new java.io.IOException("This is not a valid Excel (.xlsx) file.");
	org.w3c.dom.Element workbook = xmlRoot(z.get("xl/workbook.xml"));
	org.w3c.dom.Element pr = child(workbook, "workbookPr");
	boolean from1904 = pr != null && (pr.getAttribute("date1904").equals("1") || pr.getAttribute("date1904").equals("true"));
	String rid = null;
	for (org.w3c.dom.Element s : children(child(workbook, "sheets"), "sheet")) {
		if (s.getAttribute("state").startsWith("hidden") || s.getAttribute("state").startsWith("very")) continue;
		rid = s.getAttribute("r:id");
		break;
	}
	String sheet = null;
	for (org.w3c.dom.Element r : children(xmlRoot(z.get("xl/_rels/workbook.xml.rels")), "Relationship")) {
		if (r.getAttribute("Id").equals(rid)) sheet = r.getAttribute("Target");
	}
	if (sheet == null) throw new java.io.IOException("The Excel file has no visible sheet.");
	sheet = sheet.startsWith("/") ? sheet.substring(1) : "xl/" + sheet;

	java.util.List<String> texts = new java.util.ArrayList<String>();
	if (z.containsKey("xl/sharedStrings.xml"))
		for (org.w3c.dom.Element si : children(xmlRoot(z.get("xl/sharedStrings.xml")), "si")) texts.add(richText(si));

	java.util.List<Integer> kinds = new java.util.ArrayList<Integer>();
	if (z.containsKey("xl/styles.xml")) {
		org.w3c.dom.Element styles = xmlRoot(z.get("xl/styles.xml"));
		java.util.Map<Integer, String> codes = new java.util.HashMap<Integer, String>();
		org.w3c.dom.Element nf = child(styles, "numFmts");
		if (nf != null) for (org.w3c.dom.Element n : children(nf, "numFmt")) codes.put(Integer.valueOf(n.getAttribute("numFmtId")), n.getAttribute("formatCode"));
		org.w3c.dom.Element xfs = child(styles, "cellXfs");
		if (xfs != null) for (org.w3c.dom.Element x : children(xfs, "xf")) {
			int id = x.getAttribute("numFmtId").length() == 0 ? 0 : Integer.parseInt(x.getAttribute("numFmtId"));
			kinds.add(formatKind(id, codes.get(id)));
		}
	}

	java.util.List<java.util.TreeMap<Integer, String>> rows = new java.util.ArrayList<java.util.TreeMap<Integer, String>>();
	int columns = 0;
	for (org.w3c.dom.Element row : children(child(xmlRoot(z.get(sheet)), "sheetData"), "row")) {
		java.util.TreeMap<Integer, String> l = new java.util.TreeMap<Integer, String>();
		int col = -1;
		for (org.w3c.dom.Element c : children(row, "c")) {
			String ref = c.getAttribute("r");
			if (ref.length() > 0) {
				col = 0;
				for (int i = 0; i < ref.length() && Character.isLetter(ref.charAt(i)); i++) col = col * 26 + (ref.charAt(i) - 'A' + 1);
				col--;
			} else col++;
			String t = c.getAttribute("t"), v = "";
			org.w3c.dom.Element ev = child(c, "v");
			if (t.equals("inlineStr")) { if (child(c, "is") != null) v = richText(child(c, "is")); }
			else if (ev != null) {
				v = ev.getTextContent();
				if (t.equals("s")) v = texts.get(Integer.parseInt(v.trim()));
				else if (t.equals("b")) v = v.equals("1") ? "Sim" : "Não";
				else if (t.equals("e")) v = "";
				else if (t.length() == 0 || t.equals("n")) {
					String e = c.getAttribute("s");
					int i = e.length() == 0 ? 0 : Integer.parseInt(e);
					v = number(v, i < kinds.size() ? kinds.get(i) : 0, from1904);
				}
			}
			v = v.replace('\u00a0', ' ').trim();
			if (v.length() > 0) l.put(col, v);
		}
		if (l.isEmpty()) continue;
		columns = Math.max(columns, l.lastKey() + 1);
		rows.add(l);
	}
	java.util.List<Object> r = new java.util.ArrayList<Object>();
	for (java.util.TreeMap<Integer, String> l : rows) {
		String[] s = new String[columns];
		for (int i = 0; i < columns; i++) s[i] = l.containsKey(i) ? l.get(i) : "";
		r.add(s);
	}
	return r;
}

//---- Other
public static String fillText(String text, java.util.Map<Object, Object> values) {
	java.util.regex.Matcher m = MARK.matcher(text);
	StringBuilder r = new StringBuilder();
	int last = 0;
	while (m.find()) {
		Object v = values.get(normalize(m.group(1)));
		r.append(text, last, m.start()).append(v == null ? "" : v);
		last = m.end();
	}
	return r.append(text, last, text.length()).toString();
}

public static void zipFolder(String folder, String target) throws java.io.IOException {
	java.util.zip.ZipOutputStream z = new java.util.zip.ZipOutputStream(new java.io.BufferedOutputStream(new java.io.FileOutputStream(target)));
	try {
		java.io.File[] files = new java.io.File(folder).listFiles();
		java.util.Arrays.sort(files);
		for (java.io.File f : files) {
			if (!f.isFile()) continue;
			z.putNextEntry(new java.util.zip.ZipEntry(f.getName()));
			java.io.InputStream in = new java.io.FileInputStream(f);
			try { z.write(readAll(in)); } finally { in.close(); }
			z.closeEntry();
		}
	} finally {
		z.close();
	}
}

public static void unzip(String path, String folder) throws java.io.IOException {
	for (java.util.Map.Entry<String, byte[]> e : openZip(path).entrySet()) {
		//Only the file name, so nothing is written outside the folder
		java.io.OutputStream o = new java.io.FileOutputStream(new java.io.File(folder, new java.io.File(e.getKey()).getName()));
		try { o.write(e.getValue()); } finally { o.close(); }
	}
}

public static void emptyTemp(String folder) {
	java.io.File f = new java.io.File(folder);
	if (!f.getName().equals("Temp")) return;
	deleteInside(f);
}

private static void deleteInside(java.io.File folder) {
	java.io.File[] files = folder.listFiles();
	if (files == null) return;
	for (java.io.File f : files) {
		if (f.isDirectory() && !java.nio.file.Files.isSymbolicLink(f.toPath())) deleteInside(f);
		f.delete();
	}
}

public static String toJson(java.util.Map<Object, Object> m) {
	StringBuilder b = new StringBuilder("{");
	for (java.util.Map.Entry<Object, Object> e : m.entrySet()) {
		if (b.length() > 1) b.append(",");
		quote(b, String.valueOf(e.getKey()));
		b.append(":");
		quote(b, String.valueOf(e.getValue()));
	}
	return b.append("}").toString();
}

private static void quote(StringBuilder b, String s) {
	b.append('"');
	for (int i = 0; i < s.length(); i++) {
		char c = s.charAt(i);
		if (c == '"' || c == '\\') b.append('\\').append(c);
		else if (c < 32) b.append(String.format("\\u%04x", (int) c));
		else b.append(c);
	}
	b.append('"');
}

//Removes what Windows does not accept in file names and limits the length.
public static String safeFileName(String s) {
	s = s.replaceAll("[\\\\/:*?\"<>|\\x00-\\x1f]", " ").trim().replaceAll("[\\s_]+", "_");
	if (s.length() > 100) s = s.substring(0, 100);
	return s.replaceAll("[._]+$", "");
}
#End If
