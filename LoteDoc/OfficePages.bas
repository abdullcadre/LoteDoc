B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Draws the pages of PowerPoint and Word files as HTML, so that LoteDoc needs no other program to make the PDF.
'PdfTools then prints the HTML with Edge or Chrome, or with the browser of Android. Charts, SmartArt and old Windows pictures (EMF, WMF) are left out.
Sub Class_Globals
	Private native As JavaObject
End Sub

Public Sub Initialize
	native = Me
End Sub

'What PdfTools calls to write the HTML of one or more files.
Public Sub Maker As Object
	Return native.RunMethod("maker", Null)
End Sub

'If the file has something that would be left out.
Public Sub IsIncomplete (Path As String) As Boolean
	Return native.RunMethod("isIncomplete", Array(Path))
End Sub

'The same question, for PdfTools.
Public Sub Checker As Object
	Return native.RunMethod("checker", Null)
End Sub

'For phones, which do not have the Office fonts. Css has the @font-face rules; the pages are arranged after they load.
Public Sub UseFonts (Css As String)
	native.RunMethod("useFonts", Array(Css))
End Sub

#If Java
private static volatile String fontCss = "";

public static void useFonts(String css) { fontCss = css; }

//Gives the size of the first page, or null if the file could not be read
public static java.util.function.BiFunction<java.util.List<String>, String, int[]> maker() {
	return new java.util.function.BiFunction<java.util.List<String>, String, int[]>() {
		public int[] apply(java.util.List<String> from, String to) {
			try {
				return write(from, to);
			} catch (Throwable e) {
				e.printStackTrace();
				return null;
			}
		}
	};
}

public static java.util.function.Predicate<String> checker() { return new java.util.function.Predicate<String>() { public boolean test(String path) { return isIncomplete(path); } }; }

public static boolean isIncomplete(String path) {
	try {
		java.util.zip.ZipFile z = new java.util.zip.ZipFile(path);
		try {
			java.util.Enumeration<? extends java.util.zip.ZipEntry> e = z.entries();
			while (e.hasMoreElements()) if (e.nextElement().getName().matches("(ppt|word)/(charts/chart[^/]*\\.xml|diagrams/data[^/]*\\.xml|media/.*\\.(emf|wmf|EMF|WMF))")) return true;
		} finally { z.close(); }
	} catch (Exception e) {
		return false;
	}
	return false;
}

//What several files drawn in the same HTML have in common
private static class Shared {
	final java.util.Map<String, Integer> fonts = new java.util.LinkedHashMap<String, Integer>();
	int ids, sections;
}

//---- The Office file: a ZIP with XML inside
private static class Pack {
	final Shared shared;
	final java.util.Map<String, byte[]> files = new java.util.HashMap<String, byte[]>();
	final java.util.Map<String, Node> docs = new java.util.HashMap<String, Node>();
	final java.util.Map<String, java.util.Map<String, String[]>> links = new java.util.HashMap<String, java.util.Map<String, String[]>>();
	final java.util.Map<String, String> pictures = new java.util.HashMap<String, String>();

	Pack(java.io.File f, Shared s) throws Exception {
		shared = s;
		java.util.zip.ZipFile z = new java.util.zip.ZipFile(f);
		try {
			java.util.Enumeration<? extends java.util.zip.ZipEntry> e = z.entries();
			while (e.hasMoreElements()) {
				java.util.zip.ZipEntry i = e.nextElement();
				if (!i.isDirectory()) files.put(i.getName(), all(z.getInputStream(i)));
			}
		} finally { z.close(); }
	}

	//InputStream.readAllBytes is too new for many phones
	private static byte[] all(java.io.InputStream in) throws java.io.IOException {
		java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
		byte[] part = new byte[16384];
		for (int n; (n = in.read(part)) > 0; ) o.write(part, 0, n);
		in.close();
		return o.toByteArray();
	}

	Node xml(String path) throws Exception {
		if (docs.containsKey(path)) return docs.get(path);
		Node n = null;
		if (files.containsKey(path)) {
			javax.xml.parsers.DocumentBuilderFactory f = javax.xml.parsers.DocumentBuilderFactory.newInstance();
			//Android does not know this one, and never reads anything outside the file
			try { f.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true); } catch (javax.xml.parsers.ParserConfigurationException e) { }
			n = new Node(f.newDocumentBuilder().parse(new java.io.ByteArrayInputStream(files.get(path))).getDocumentElement());
		}
		docs.put(path, n);
		return n;
	}

	//Id -> path inside the ZIP, kind
	java.util.Map<String, String[]> links(String path) throws Exception {
		java.util.Map<String, String[]> r = links.get(path);
		if (r != null) return r;
		r = new java.util.LinkedHashMap<String, String[]>();
		int i = path.lastIndexOf('/');
		String folder = path.substring(0, i + 1);
		Node x = xml(folder + "_rels/" + path.substring(i + 1) + ".rels");
		if (x != null) for (Node n : x.all("Relationship")) {
			String t = n.get("Target");
			if (n.get("TargetMode").equals("External")) continue;
			t = t.startsWith("/") ? t.substring(1) : java.net.URI.create("/" + folder).resolve(t.replace(" ", "%20")).getPath().substring(1);
			String kind = n.get("Type");
			r.put(n.get("Id"), new String[] { t, kind.substring(kind.lastIndexOf('/') + 1) });
		}
		links.put(path, r);
		return r;
	}

	String linked(String path, String kind) throws Exception {
		for (String[] l : links(path).values()) if (l[1].equals(kind)) return l[0];
		return "";
	}

	//The picture inside the page itself, or empty if the browser cannot show it.
	String picture(String path, String id) throws Exception {
		String[] l = links(path).get(id);
		if (l == null || !files.containsKey(l[0])) return "";
		String p = pictures.get(l[0]);
		if (p == null) {
			String x = l[0].substring(l[0].lastIndexOf('.') + 1).toLowerCase();
			String type = x.equals("jpg") || x.equals("jpe") || x.equals("jfif") ? "jpeg" : x.equals("svg") ? "svg+xml" : x;
			p = type.matches("png|jpeg|gif|bmp|svg\\+xml|webp") ? "data:image/" + type + ";base64," + java.util.Base64.getEncoder().encodeToString(files.get(l[0])) : "";
			pictures.put(l[0], p);
		}
		return p;
	}

	//Number of the font. The page measures its natural line height, which Office uses for the space between lines.
	int font(String name) {
		Integer n = shared.fonts.get(name);
		if (n == null) shared.fonts.put(name, n = shared.fonts.size());
		return n;
	}
}

private static class Node {
	final org.w3c.dom.Element e;
	Node(org.w3c.dom.Element e) { this.e = e; }

	String name() { return e.getNodeName(); }
	String get(String a) { return e.getAttribute(a); }
	String get(String a, String other) { return e.hasAttribute(a) ? e.getAttribute(a) : other; }
	boolean has(String a) { return e.hasAttribute(a); }
	double num(String a, double other) { return number(get(a), other); }
	String text() { return e.getTextContent(); }

	//Children. Office saves some things twice: here only the version that can be drawn is kept.
	java.util.List<Node> kids() {
		java.util.List<Node> r = new java.util.ArrayList<Node>();
		for (org.w3c.dom.Node n = e.getFirstChild(); n != null; n = n.getNextSibling()) {
			if (!(n instanceof org.w3c.dom.Element)) continue;
			Node k = new Node((org.w3c.dom.Element) n);
			if (k.name().equals("mc:AlternateContent")) {
				Node choice = k.kid("mc:Choice"), other = k.kid("mc:Fallback");
				boolean known = choice != null && choice.get("Requires").matches("(wps|wpg|wp14|w14|p14|p15|\\s)+");
				Node use = known || other == null ? choice : other;
				if (use != null) r.addAll(use.kids());
			} else r.add(k);
		}
		return r;
	}

	java.util.List<Node> all(String... names) {
		java.util.List<Node> r = new java.util.ArrayList<Node>();
		for (Node k : kids()) for (String n : names) if (k.name().equals(n)) r.add(k);
		return r;
	}

	//First child with one of the names, going down one level for each "/"
	Node kid(String... names) {
		for (String n : names) {
			Node at = this;
			for (String step : n.split("/")) {
				Node next = null;
				for (org.w3c.dom.Node k = at.e.getFirstChild(); k != null && next == null; k = k.getNextSibling())
					if (k.getNodeName().equals(step)) next = new Node((org.w3c.dom.Element) k);
				at = next;
				if (at == null) break;
			}
			if (at != null) return at;
		}
		return null;
	}

	Node deep(String name) {
		org.w3c.dom.NodeList l = e.getElementsByTagName(name);
		return l.getLength() == 0 ? null : new Node((org.w3c.dom.Element) l.item(0));
	}
}

private static double number(String s, double other) {
	if (s == null || s.length() == 0) return other;
	try {
		if (s.endsWith("%")) return Double.parseDouble(s.substring(0, s.length() - 1)) * 1000;
		return Double.parseDouble(s);
	} catch (NumberFormatException e) {
		return other;
	}
}

private static boolean yes(String v) { return v != null && !v.matches("0|false|off|none"); }

//Pixels, from the units of drawings
private static double px(double emu) { return emu / 9525; }

private static String n(double v) {
	if (Double.isNaN(v) || Double.isInfinite(v)) v = 0;
	String s = String.format(java.util.Locale.US, "%.2f", v);
	return s.endsWith(".00") ? s.substring(0, s.length() - 3) : s;
}

private static String safe(String s) { return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;"); }

//---- Colours and fonts of the theme
private static class Look {
	final Pack pack;
	final java.util.Map<String, String> colours = new java.util.HashMap<String, String>();
	final java.util.Map<String, String> map = new java.util.HashMap<String, String>();
	String major = "Calibri Light", minor = "Calibri";
	Node lines, fills, backs;

	Look(Pack p, Node theme) {
		pack = p;
		if (theme == null) return;
		Node s = theme.kid("a:themeElements/a:clrScheme");
		if (s != null) for (Node c : s.kids()) for (Node v : c.kids()) colours.put(c.name().substring(2), v.get("lastClr", v.get("val")));
		Node f = theme.kid("a:themeElements/a:fontScheme");
		if (f != null) {
			major = f.kid("a:majorFont/a:latin").get("typeface", major);
			minor = f.kid("a:minorFont/a:latin").get("typeface", minor);
		}
		fills = theme.kid("a:themeElements/a:fmtScheme/a:fillStyleLst");
		lines = theme.kid("a:themeElements/a:fmtScheme/a:lnStyleLst");
		backs = theme.kid("a:themeElements/a:fmtScheme/a:bgFillStyleLst");
	}

	void useMap(Node m) {
		if (m == null) return;
		org.w3c.dom.NamedNodeMap a = m.e.getAttributes();
		for (int i = 0; i < a.getLength(); i++) map.put(a.item(i).getNodeName(), a.item(i).getNodeValue());
	}

	String themed(String name) {
		String v = map.containsKey(name) ? map.get(name) : name.equals("tx1") ? "dk1" : name.equals("bg1") ? "lt1" : name.equals("tx2") ? "dk2" : name.equals("bg2") ? "lt2" : name;
		return colours.containsKey(v) ? colours.get(v) : v.startsWith("lt") ? "FFFFFF" : "000000";
	}

	String font(String f) {
		if (f.startsWith("+mj")) return major;
		if (f.startsWith("+mn")) return minor;
		return f;
	}

	//Colour written inside the element, or null. Own: the colour that a style asks to be replaced.
	String colour(Node holder, String own) {
		if (holder == null) return null;
		for (Node c : holder.kids()) {
			String v;
			if (c.name().equals("a:srgbClr")) v = c.get("val");
			else if (c.name().equals("a:sysClr")) v = c.get("lastClr", "000000");
			else if (c.name().equals("a:schemeClr")) v = c.get("val").equals("phClr") ? (own == null ? "000000" : own) : themed(c.get("val"));
			else if (c.name().equals("a:prstClr")) v = named(c.get("val"));
			else if (c.name().equals("a:scrgbClr")) v = hex(new double[] { gamma(c.num("r", 0) / 100000), gamma(c.num("g", 0) / 100000), gamma(c.num("b", 0) / 100000), 1 });
			else if (c.name().equals("a:hslClr")) v = hex(rgb(c.num("hue", 0) / 21600000, c.num("sat", 0) / 100000, c.num("lum", 0) / 100000));
			else continue;
			return change(v, c.kids());
		}
		return null;
	}

	static double gamma(double v) { return v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055; }
	static double linear(double v) { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }

	static String named(String s) {
		String[] all = ("black 000000 white FFFFFF red FF0000 green 008000 blue 0000FF yellow FFFF00 gray 808080 grey 808080 silver C0C0C0 orange FFA500 gold FFD700 navy 000080 "
			+ "purple 800080 teal 008080 maroon 800000 lime 00FF00 aqua 00FFFF cyan 00FFFF magenta FF00FF fuchsia FF00FF olive 808000 brown A52A2A pink FFC0CB dkGray A9A9A9 ltGray D3D3D3 dkRed 8B0000 dkBlue 00008B dkGreen 006400").split(" ");
		for (int i = 0; i < all.length; i += 2) if (all[i].equals(s)) return all[i + 1];
		return "000000";
	}

	static String change(String v, java.util.List<Node> steps) {
		double[] c = parse(v);
		for (Node s : steps) {
			double k = s.num("val", 0) / 100000;
			String t = s.name().substring(2);
			if (t.equals("alpha")) c[3] = k;
			else if (t.equals("shade")) for (int i = 0; i < 3; i++) c[i] = gamma(linear(c[i]) * k);
			else if (t.equals("tint")) for (int i = 0; i < 3; i++) c[i] = gamma(linear(c[i]) * k + 1 - k);
			else if (t.equals("inv")) for (int i = 0; i < 3; i++) c[i] = 1 - c[i];
			else if (t.equals("gray")) c[0] = c[1] = c[2] = 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2];
			else if (t.matches("(lum|sat|hue)(Mod|Off)?")) {
				double[] h = hsl(c);
				int at = t.startsWith("hue") ? 0 : t.startsWith("sat") ? 1 : 2;
				if (t.endsWith("Mod")) h[at] *= k;
				else if (t.endsWith("Off")) h[at] += at == 0 ? s.num("val", 0) / 21600000 : k;
				else h[at] = at == 0 ? s.num("val", 0) / 21600000 : k;
				double a = c[3];
				c = rgb(h[0], Math.min(1, h[1]), Math.min(1, h[2]));
				c[3] = a;
			}
		}
		return hex(c);
	}

	static double[] parse(String v) {
		double[] c = { 0, 0, 0, 1 };
		if (v.startsWith("#")) v = v.substring(1);
		for (int i = 0; i < 4 && i * 2 + 2 <= v.length(); i++) {
			try { c[i] = Integer.parseInt(v.substring(i * 2, i * 2 + 2), 16) / 255.0; } catch (NumberFormatException e) { }
		}
		return c;
	}

	static String hex(double[] c) {
		StringBuilder s = new StringBuilder();
		for (int i = 0; i < (c[3] < 0.999 ? 4 : 3); i++) s.append(String.format("%02X", Math.max(0, Math.min(255, Math.round(c[i] * 255)))));
		return s.toString();
	}

	static double[] hsl(double[] c) {
		double max = Math.max(c[0], Math.max(c[1], c[2])), min = Math.min(c[0], Math.min(c[1], c[2])), l = (max + min) / 2, d = max - min;
		if (d < 1e-9) return new double[] { 0, 0, l };
		double h = max == c[0] ? (c[1] - c[2]) / d + (c[1] < c[2] ? 6 : 0) : max == c[1] ? (c[2] - c[0]) / d + 2 : (c[0] - c[1]) / d + 4;
		return new double[] { h / 6, l > 0.5 ? d / (2 - max - min) : d / (max + min), l };
	}

	static double[] rgb(double h, double s, double l) {
		h = h - Math.floor(h);
		s = Math.max(0, s);
		double q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q;
		double[] c = { 0, 0, 0, 1 };
		for (int i = 0; i < 3; i++) {
			double t = h + (1 - i) / 3.0;
			t = t - Math.floor(t);
			c[i] = t < 1 / 6.0 ? p + (q - p) * 6 * t : t < 0.5 ? q : t < 2 / 3.0 ? p + (q - p) * (2 / 3.0 - t) * 6 : p;
		}
		return c;
	}
}

//---- Shapes
//Outline of the most used shapes. Returns the path; the ones that are only a line start with "L".
private static String outline(String kind, double w, double h, java.util.Map<String, Double> adj) {
	double s = Math.min(w, h), a;
	switch (kind) {
		case "line": case "straightConnector1": return "LM0 0L" + n(w) + " " + n(h);
		case "bentConnector3": case "bentConnector2": case "bentConnector4":
			a = w * of(adj, "adj1", 50000);
			if (kind.equals("bentConnector2")) a = w;
			return "LM0 0H" + n(a) + "V" + n(h) + "H" + n(w);
		case "curvedConnector3": case "curvedConnector2":
			return "LM0 0C" + n(w / 2) + " 0 " + n(w / 2) + " " + n(h) + " " + n(w) + " " + n(h);
		case "ellipse": case "flowChartConnector": return oval(w / 2, h / 2, w / 2, h / 2);
		case "roundRect": case "flowChartAlternateProcess": a = s * of(adj, "adj", 16667); return corners(w, h, a, a, a, a);
		case "flowChartTerminator": return corners(w, h, s / 2, s / 2, s / 2, s / 2);
		case "round1Rect": return corners(w, h, 0, s * of(adj, "adj", 16667), 0, 0);
		case "round2SameRect": a = s * of(adj, "adj1", 16667); double b = s * of(adj, "adj2", 0); return corners(w, h, a, a, b, b);
		case "round2DiagRect": a = s * of(adj, "adj1", 16667); b = s * of(adj, "adj2", 0); return corners(w, h, a, b, a, b);
		case "snip1Rect": a = s * of(adj, "adj", 16667); return poly(0, 0, w - a, 0, w, a, w, h, 0, h);
		case "snip2SameRect": a = s * of(adj, "adj1", 16667); return poly(a, 0, w - a, 0, w, a, w, h, 0, h, 0, a);
		case "snip2DiagRect": a = s * of(adj, "adj2", 16667); return poly(0, 0, w - a, 0, w, a, w, h, a, h, 0, h - a);
		case "triangle": case "flowChartExtract": a = w * of(adj, "adj", 50000); return poly(a, 0, w, h, 0, h);
		case "flowChartMerge": return poly(0, 0, w, 0, w / 2, h);
		case "rtTriangle": return poly(0, 0, w, h, 0, h);
		case "diamond": case "flowChartDecision": return poly(w / 2, 0, w, h / 2, w / 2, h, 0, h / 2);
		case "parallelogram": case "flowChartInputOutput": a = s * of(adj, "adj", 25000); return poly(a, 0, w, 0, w - a, h, 0, h);
		case "trapezoid": a = s * of(adj, "adj", 25000); return poly(a, 0, w - a, 0, w, h, 0, h);
		case "pentagon": return star(5, w, h, 1);
		case "hexagon": a = s * of(adj, "adj", 25000); return poly(0, h / 2, a, 0, w - a, 0, w, h / 2, w - a, h, a, h);
		case "octagon": a = s * of(adj, "adj", 29289); return poly(a, 0, w - a, 0, w, a, w, h - a, w - a, h, a, h, 0, h - a, 0, a);
		case "homePlate": a = s * of(adj, "adj", 50000); return poly(0, 0, w - a, 0, w, h / 2, w - a, h, 0, h);
		case "chevron": a = s * of(adj, "adj", 50000); return poly(0, 0, w - a, 0, w, h / 2, w - a, h, 0, h, a, h / 2);
		case "plus": case "mathPlus": a = s * of(adj, "adj", 25000); return poly(a, 0, w - a, 0, w - a, a, w, a, w, h - a, w - a, h - a, w - a, h, a, h, a, h - a, 0, h - a, 0, a, a, a);
		case "star4": return star(4, w, h, of(adj, "adj", 12500) * 2);
		case "star5": return star(5, w, h, of(adj, "adj", 19098) * 2);
		case "star6": return star(6, w, h, of(adj, "adj", 28868) * 2);
		case "star8": return star(8, w, h, of(adj, "adj", 37500) * 2);
		case "star10": return star(10, w, h, of(adj, "adj", 42533) * 2);
		case "star12": return star(12, w, h, of(adj, "adj", 37500) * 2);
		case "star16": return star(16, w, h, of(adj, "adj", 37500) * 2);
		case "star24": return star(24, w, h, of(adj, "adj", 37500) * 2);
		case "star32": return star(32, w, h, of(adj, "adj", 37500) * 2);
		case "rightArrow": case "leftArrow": case "leftRightArrow": {
			double y = h * (1 - of(adj, "adj1", 50000)) / 2;
			a = s * of(adj, "adj2", 50000);
			if (kind.equals("rightArrow")) return poly(0, y, w - a, y, w - a, 0, w, h / 2, w - a, h, w - a, h - y, 0, h - y);
			if (kind.equals("leftArrow")) return poly(w, y, a, y, a, 0, 0, h / 2, a, h, a, h - y, w, h - y);
			return poly(0, h / 2, a, 0, a, y, w - a, y, w - a, 0, w, h / 2, w - a, h, w - a, h - y, a, h - y, a, h);
		}
		case "upArrow": case "downArrow": {
			double x = w * (1 - of(adj, "adj1", 50000)) / 2;
			a = s * of(adj, "adj2", 50000);
			if (kind.equals("upArrow")) return poly(w / 2, 0, w, a, w - x, a, w - x, h, x, h, x, a, 0, a);
			return poly(x, 0, w - x, 0, w - x, h - a, w, h - a, w / 2, h, 0, h - a, x, h - a);
		}
		case "donut": a = s * of(adj, "adj", 25000); return oval(w / 2, h / 2, w / 2, h / 2) + oval(w / 2, h / 2, w / 2 - a, h / 2 - a);
		case "frame": a = s * of(adj, "adj1", 12500); return poly(0, 0, w, 0, w, h, 0, h) + poly(a, a, w - a, a, w - a, h - a, a, h - a);
		case "halfFrame": a = s * of(adj, "adj1", 33333); b = s * of(adj, "adj2", 33333); return poly(0, 0, w, 0, w - a * w / h, a, b, a, b, h - b * h / w, 0, h);
		case "corner": a = s * of(adj, "adj1", 50000); b = s * of(adj, "adj2", 50000); return poly(0, 0, b, 0, b, h - a, w, h - a, w, h, 0, h);
		case "diagStripe": a = of(adj, "adj", 50000); return poly(0, h * a, w * a, 0, w, 0, 0, h);
		case "plaque": a = s * of(adj, "adj", 16667);
			return "M" + n(a) + " 0H" + n(w - a) + bow(a, w, a, 0) + "V" + n(h - a) + bow(a, w - a, h, 0) + "H" + n(a) + bow(a, 0, h - a, 0) + "V" + n(a) + bow(a, a, 0, 0) + "Z";
		case "arc": case "chord": case "pie": case "blockArc": {
			double from = adj.containsKey("adj1") ? adj.get("adj1") : kind.equals("arc") ? 16200000 : kind.equals("chord") ? 2700000 : 0;
			double to = adj.containsKey("adj2") ? adj.get("adj2") : kind.equals("arc") ? 0 : 16200000;
			if (kind.equals("blockArc")) { from = adj.containsKey("adj1") ? adj.get("adj1") : 10800000; to = adj.containsKey("adj2") ? adj.get("adj2") : 0; }
			double sweep = ((to - from) % 21600000 + 21600000) % 21600000;
			double f = turn(from, w, h);
			String p = "M" + n(w / 2 + w / 2 * Math.cos(f)) + " " + n(h / 2 + h / 2 * Math.sin(f)) + arc(w / 2, h / 2, w / 2, h / 2, from, sweep);
			if (kind.equals("arc")) return "L" + p;
			if (kind.equals("chord")) return p + "Z";
			if (kind.equals("pie")) return p + "L" + n(w / 2) + " " + n(h / 2) + "Z";
			double k = s * of(adj, "adj3", 25000), rw = w / 2 - k, rh = h / 2 - k, t = turn(to, w, h);
			return p + "L" + n(w / 2 + rw * Math.cos(t)) + " " + n(h / 2 + rh * Math.sin(t)) + arc(w / 2, h / 2, rw, rh, to, -sweep) + "Z";
		}
		case "leftBracket": return "LM" + n(w) + " 0Q0 0 0 " + n(Math.min(h / 2, w)) + "V" + n(h - Math.min(h / 2, w)) + "Q0 " + n(h) + " " + n(w) + " " + n(h);
		case "rightBracket": return "LM0 0Q" + n(w) + " 0 " + n(w) + " " + n(Math.min(h / 2, w)) + "V" + n(h - Math.min(h / 2, w)) + "Q" + n(w) + " " + n(h) + " 0 " + n(h);
		case "bracketPair": a = s * of(adj, "adj", 16667);
			return "LM" + n(a) + " 0Q0 0 0 " + n(a) + "V" + n(h - a) + "Q0 " + n(h) + " " + n(a) + " " + n(h) + "M" + n(w - a) + " 0Q" + n(w) + " 0 " + n(w) + " " + n(a) + "V" + n(h - a) + "Q" + n(w) + " " + n(h) + " " + n(w - a) + " " + n(h);
		case "wedgeRectCallout": case "wedgeRoundRectCallout": case "wedgeEllipseCallout": {
			double x = w / 2 + w * (adj.containsKey("adj1") ? adj.get("adj1") / 100000 : -0.20833), y = h / 2 + h * (adj.containsKey("adj2") ? adj.get("adj2") / 100000 : 0.625);
			String base = kind.equals("wedgeEllipseCallout") ? oval(w / 2, h / 2, w / 2, h / 2) : corners(w, h, 0, 0, 0, 0);
			double c = x < w / 2 ? w * 0.29 : w * 0.71, e = y > h / 2 ? h * 0.9 : h * 0.1;
			return base + "M" + n(c - w * 0.09) + " " + n(e) + "L" + n(x) + " " + n(y) + "L" + n(c + w * 0.09) + " " + n(e) + "Z";
		}
		case "ribbon2": case "ribbon": case "ellipseRibbon": case "ellipseRibbon2": {
			double y = h / 6, x = w / 4, k = w / 8;
			if (kind.endsWith("2")) return poly(0, y, x + k / 2, y, x + k / 2, h, x, h, x, h - y) + poly(0, y, x, y, x, h, 0, h, k / 1.5, (h + y) / 2) + poly(w, y, w - x, y, w - x, h, w, h, w - k / 1.5, (h + y) / 2) + poly(x - k / 2, 0, w - x + k / 2, 0, w - x + k / 2, h - y, x - k / 2, h - y);
			return poly(0, 0, x, 0, x, h - y, 0, h - y, k / 1.5, (h - y) / 2) + poly(w, 0, w - x, 0, w - x, h - y, w, h - y, w - k / 1.5, (h - y) / 2) + poly(x - k / 2, y, w - x + k / 2, y, w - x + k / 2, h, x - k / 2, h);
		}
		case "wave": case "doubleWave": a = h * of(adj, "adj1", 12500);
			return "M0 " + n(a) + "C" + n(w / 3) + " " + n(-a * 2) + " " + n(w * 2 / 3) + " " + n(a * 4) + " " + n(w) + " " + n(a) + "V" + n(h - a) + "C" + n(w * 2 / 3) + " " + n(h + a * 2) + " " + n(w / 3) + " " + n(h - a * 4) + " 0 " + n(h - a) + "Z";
		case "cloud": case "cloudCallout": {
			StringBuilder c = new StringBuilder();
			for (int i = 0; i <= 11; i++) {
				double t = 2 * Math.PI * i / 11, x = w / 2 + w * 0.42 * Math.cos(t), y = h / 2 + h * 0.39 * Math.sin(t);
				c.append(i == 0 ? "M" : "A" + n(w * 0.14) + " " + n(h * 0.15) + " 0 0 1 ").append(n(x)).append(" ").append(n(y));
			}
			return c.append("Z").toString();
		}
		case "heart":
			return "M" + n(w / 2) + " " + n(h / 4) + "C" + n(w * 0.708) + " " + n(-h / 3) + " " + n(w * 1.52) + " " + n(h / 4) + " " + n(w / 2) + " " + n(h) + "C" + n(-w * 0.52) + " " + n(h / 4) + " " + n(w * 0.292) + " " + n(-h / 3) + " " + n(w / 2) + " " + n(h / 4) + "Z";
		case "teardrop": return "M0 " + n(h / 2) + "A" + n(w / 2) + " " + n(h / 2) + " 0 0 1 " + n(w / 2) + " 0H" + n(w) + "V" + n(h / 2) + "A" + n(w / 2) + " " + n(h / 2) + " 0 0 1 0 " + n(h / 2) + "Z";
		case "can": case "flowChartMagneticDisk": a = Math.min(h / 4, s * of(adj, "adj", 25000) / 2);
			return "M0 " + n(a) + "A" + n(w / 2) + " " + n(a) + " 0 0 1 " + n(w) + " " + n(a) + "V" + n(h - a) + "A" + n(w / 2) + " " + n(a) + " 0 0 1 0 " + n(h - a) + "Z";
		default: return poly(0, 0, w, 0, w, h, 0, h);
	}
}

private static double of(java.util.Map<String, Double> adj, String name, double other) {
	Double v = adj.get(name);
	if (v == null && name.equals("adj")) v = adj.get("adj1");
	return (v == null ? other : v) / 100000;
}

private static String poly(double... p) {
	StringBuilder s = new StringBuilder();
	for (int i = 0; i < p.length; i += 2) s.append(i == 0 ? "M" : "L").append(n(p[i])).append(" ").append(n(p[i + 1]));
	return s.append("Z").toString();
}

private static String bow(double r, double x, double y, int side) { return "A" + n(r) + " " + n(r) + " 0 0 " + side + " " + n(x) + " " + n(y); }

private static String oval(double x, double y, double rx, double ry) {
	return "M" + n(x - rx) + " " + n(y) + "a" + n(rx) + " " + n(ry) + " 0 1 1 " + n(2 * rx) + " 0a" + n(rx) + " " + n(ry) + " 0 1 1 " + n(-2 * rx) + " 0Z";
}

private static String corners(double w, double h, double a, double b, double c, double d) {
	double m = Math.min(w, h) / 2;
	a = Math.min(a, m); b = Math.min(b, m); c = Math.min(c, m); d = Math.min(d, m);
	return "M" + n(a) + " 0H" + n(w - b) + (b > 0 ? bow(b, w, b, 1) : "") + "V" + n(h - c) + (c > 0 ? bow(c, w - c, h, 1) : "") + "H" + n(d) + (d > 0 ? bow(d, 0, h - d, 1) : "") + "V" + n(a) + (a > 0 ? bow(a, a, 0, 1) : "") + "Z";
}

private static String star(int points, double w, double h, double inner) {
	int steps = inner == 1 ? points : points * 2;
	double[] p = new double[steps * 2];
	for (int i = 0; i < steps; i++) {
		double r = inner == 1 || i % 2 == 0 ? 1 : inner, t = -Math.PI / 2 + 2 * Math.PI * i / steps;
		p[i * 2] = r * Math.cos(t);
		p[i * 2 + 1] = r * Math.sin(t);
	}
	double x0 = 1, x1 = -1, y0 = 1, y1 = -1;
	for (int i = 0; i < steps; i++) {
		x0 = Math.min(x0, p[i * 2]); x1 = Math.max(x1, p[i * 2]);
		y0 = Math.min(y0, p[i * 2 + 1]); y1 = Math.max(y1, p[i * 2 + 1]);
	}
	for (int i = 0; i < steps; i++) {
		p[i * 2] = (p[i * 2] - x0) / (x1 - x0) * w;
		p[i * 2 + 1] = (p[i * 2 + 1] - y0) / (y1 - y0) * h;
	}
	return poly(p);
}

//Office measures the angle on the page; the ellipse needs its own
private static double turn(double angle, double w, double h) {
	double t = angle / 60000 * Math.PI / 180;
	return Math.atan2(w * Math.sin(t), h * Math.cos(t));
}

private static String arc(double x, double y, double rx, double ry, double from, double sweep) {
	StringBuilder s = new StringBuilder();
	int parts = (int) Math.ceil(Math.abs(sweep) / 5400000);
	for (int i = 1; i <= parts; i++) {
		double t = turn(from + sweep * i / parts, rx, ry);
		s.append("A").append(n(rx)).append(" ").append(n(ry)).append(" 0 0 ").append(sweep > 0 ? 1 : 0).append(" ").append(n(x + rx * Math.cos(t))).append(" ").append(n(y + ry * Math.sin(t)));
	}
	return s.toString();
}

//Shapes drawn by hand in Office, with their formulas
private static String freeform(Node g, double w, double h) {
	java.util.Map<String, Double> v = new java.util.HashMap<String, Double>();
	double s = Math.min(w, h);
	String[] base = { "w", "h", "r", "b", "l", "t", "hc", "vc", "wd2", "hd2", "wd4", "hd4", "ss", "ls", "cd2", "cd4", "3cd4", "cd8" };
	double[] value = { w, h, w, h, 0, 0, w / 2, h / 2, w / 2, h / 2, w / 4, h / 4, s, Math.max(w, h), 10800000, 5400000, 16200000, 2700000 };
	for (int i = 0; i < base.length; i++) v.put(base[i], value[i] * (i < 14 ? 9525 : 1));
	for (String list : new String[] { "a:avLst", "a:gdLst" }) if (g.kid(list) != null) for (Node d : g.kid(list).all("a:gd")) v.put(d.get("name"), formula(d.get("fmla"), v));
	StringBuilder r = new StringBuilder();
	if (g.kid("a:pathLst") != null) for (Node p : g.kid("a:pathLst").all("a:path")) {
		double kx = p.num("w", 0) > 0 ? w / p.num("w", 0) : 1 / 9525.0, ky = p.num("h", 0) > 0 ? h / p.num("h", 0) : 1 / 9525.0, x = 0, y = 0;
		for (Node c : p.kids()) {
			java.util.List<Node> pts = c.all("a:pt");
			if (c.name().equals("a:close")) r.append("Z");
			else if (c.name().equals("a:arcTo")) {
				double rx = val(c.get("wR"), v) * kx, ry = val(c.get("hR"), v) * ky, from = val(c.get("stAng"), v), sweep = val(c.get("swAng"), v);
				double t = turn(from, rx, ry), cx = x - rx * Math.cos(t), cy = y - ry * Math.sin(t), e = turn(from + sweep, rx, ry);
				r.append(arc(cx, cy, rx, ry, from, sweep));
				x = cx + rx * Math.cos(e);
				y = cy + ry * Math.sin(e);
			} else {
				r.append(c.name().equals("a:moveTo") ? "M" : c.name().equals("a:lnTo") ? "L" : c.name().equals("a:cubicBezTo") ? "C" : "Q");
				for (Node q : pts) {
					x = val(q.get("x"), v) * kx;
					y = val(q.get("y"), v) * ky;
					r.append(n(x)).append(" ").append(n(y)).append(" ");
				}
			}
		}
	}
	return r.toString();
}

private static double val(String s, java.util.Map<String, Double> v) { return v.containsKey(s) ? v.get(s) : number(s, 0); }

private static double formula(String f, java.util.Map<String, Double> v) {
	String[] p = f.trim().split("\\s+");
	double a = p.length > 1 ? val(p[1], v) : 0, b = p.length > 2 ? val(p[2], v) : 0, c = p.length > 3 ? val(p[3], v) : 0, k = Math.PI / 10800000;
	switch (p[0]) {
		case "*/": return c == 0 ? 0 : a * b / c;
		case "+-": return a + b - c;
		case "+/": return c == 0 ? 0 : (a + b) / c;
		case "?:": return a > 0 ? b : c;
		case "abs": return Math.abs(a);
		case "max": return Math.max(a, b);
		case "min": return Math.min(a, b);
		case "pin": return b < a ? a : b > c ? c : b;
		case "sqrt": return Math.sqrt(a);
		case "mod": return Math.sqrt(a * a + b * b + c * c);
		case "sin": return a * Math.sin(b * k);
		case "cos": return a * Math.cos(b * k);
		case "tan": return a * Math.tan(b * k);
		case "at2": return Math.atan2(b, a) / k;
		case "cat2": return a * Math.cos(Math.atan2(c, b));
		case "sat2": return a * Math.sin(Math.atan2(c, b));
		default: return a;
	}
}

//The fill of an element: something for SVG, with what it needs in defs. Null if nothing is said about it.
private static String paint(Node holder, Look look, String own, String path, double w, double h, StringBuilder defs) throws Exception {
	if (holder == null) return null;
	for (Node f : holder.kids()) {
		String id = "p" + look.pack.shared.ids++;
		switch (f.name()) {
			case "a:noFill": return "none";
			case "a:solidFill": return "#" + look.colour(f, own);
			case "a:pattFill": { String c = look.colour(f.kid("a:bgClr"), own); return "#" + (c == null ? "FFFFFF" : c); }
			case "a:gradFill": {
				Node list = f.kid("a:gsLst"), line = f.kid("a:lin"), round = f.kid("a:path");
				if (list == null) return "none";
				java.util.List<Node> stops = list.all("a:gs");
				java.util.Collections.sort(stops, new java.util.Comparator<Node>() { public int compare(Node x, Node y) { return Double.compare(x.num("pos", 0), y.num("pos", 0)); } });
				if (round != null) defs.append("<radialGradient id=\"").append(id).append("\" cx=\".5\" cy=\".5\" r=\".71\">");
				else {
					double t = (line == null ? 0 : line.num("ang", 0)) / 60000 * Math.PI / 180, x = Math.cos(t), y = Math.sin(t), l = Math.abs(w * x) + Math.abs(h * y);
					defs.append("<linearGradient id=\"").append(id).append("\" gradientUnits=\"userSpaceOnUse\" x1=\"").append(n(w / 2 - x * l / 2)).append("\" y1=\"").append(n(h / 2 - y * l / 2))
						.append("\" x2=\"").append(n(w / 2 + x * l / 2)).append("\" y2=\"").append(n(h / 2 + y * l / 2)).append("\">");
				}
				for (Node s : stops) defs.append("<stop offset=\"").append(n(s.num("pos", 0) / 1000)).append("%\" stop-color=\"#").append(look.colour(s, own)).append("\"/>");
				defs.append(round != null ? "</radialGradient>" : "</linearGradient>");
				return "url(#" + id + ")";
			}
			case "a:blipFill": {
				String img = image(f, look, path, w, h);
				if (img.length() == 0) return "none";
				defs.append("<pattern id=\"").append(id).append("\" patternUnits=\"userSpaceOnUse\" width=\"").append(n(w)).append("\" height=\"").append(n(h)).append("\">").append(img).append("</pattern>");
				return "url(#" + id + ")";
			}
		}
	}
	return null;
}

//Picture with its cuts, for a space of w x h
private static String image(Node fill, Look look, String path, double w, double h) throws Exception {
	Node blip = fill.kid("a:blip");
	if (blip == null) return "";
	String src = "";
	Node vector = blip.deep("asvg:svgBlip");
	if (vector != null) src = look.pack.picture(path, vector.get("r:embed"));
	if (src.length() == 0) src = look.pack.picture(path, blip.get("r:embed"));
	if (src.length() == 0) return "";
	Node cut = fill.kid("a:srcRect"), stretch = fill.kid("a:stretch/a:fillRect");
	double l = 0, t = 0, r = 0, b = 0;
	if (cut != null) { l = cut.num("l", 0) / 100000; t = cut.num("t", 0) / 100000; r = cut.num("r", 0) / 100000; b = cut.num("b", 0) / 100000; }
	double iw = w / Math.max(0.01, 1 - l - r), ih = h / Math.max(0.01, 1 - t - b), x = -l * iw, y = -t * ih;
	if (stretch != null) {
		double sl = stretch.num("l", 0) / 100000, st = stretch.num("t", 0) / 100000, sr = stretch.num("r", 0) / 100000, sb = stretch.num("b", 0) / 100000;
		x = x * (1 - sl - sr) + sl * w; y = y * (1 - st - sb) + st * h;
		iw *= 1 - sl - sr; ih *= 1 - st - sb;
	}
	Node faded = blip.kid("a:alphaModFix");
	return "<image href=\"" + src + "\" x=\"" + n(x) + "\" y=\"" + n(y) + "\" width=\"" + n(iw) + "\" height=\"" + n(ih) + "\" preserveAspectRatio=\"none\""
		+ (faded == null ? "" : " opacity=\"" + n(faded.num("amt", 100000) / 100000) + "\"") + (blip.kid("a:grayscl") == null ? "" : " style=\"filter:grayscale(1)\"") + "/>";
}

//Draws the shape of an element with a:xfrm, geometry, fill and line. Picture: the fill comes from it.
private static String shape(Node pr, Node style, Node picture, Look look, String path, double w, double h) throws Exception {
	java.util.Map<String, Double> adj = new java.util.HashMap<String, Double>();
	String d;
	Node preset = pr == null ? null : pr.kid("a:prstGeom"), free = pr == null ? null : pr.kid("a:custGeom");
	if (free != null) d = freeform(free, w, h);
	else {
		if (preset != null && preset.kid("a:avLst") != null) for (Node g : preset.kid("a:avLst").all("a:gd")) adj.put(g.get("name"), number(g.get("fmla").replace("val ", "").trim(), 0));
		d = outline(preset == null ? "rect" : preset.get("prst"), w, h, adj);
	}
	boolean open = d.startsWith("L");
	if (open) d = d.substring(1);
	StringBuilder defs = new StringBuilder();
	String fill = paint(pr, look, null, path, w, h, defs);
	Node ref = style == null ? null : style.kid("a:fillRef");
	if (fill == null && ref != null && ref.num("idx", 0) > 0 && look.fills != null) fill = styled(look.fills, (int) ref.num("idx", 1), look, look.colour(ref, null), path, w, h, defs);
	if (fill == null || open) fill = "none";

	Node line = pr == null ? null : pr.kid("a:ln"), own = null;
	ref = style == null ? null : style.kid("a:lnRef");
	String stroke = paint(line, look, null, path, w, h, defs);
	if (ref != null && ref.num("idx", 0) > 0 && look.lines != null) {
		java.util.List<Node> l = look.lines.all("a:ln");
		own = l.isEmpty() ? null : l.get(Math.min(l.size(), (int) ref.num("idx", 1)) - 1);
		if (stroke == null) stroke = paint(own, look, look.colour(ref, null), path, w, h, defs);
	}
	double thick = px(line != null && line.has("w") ? line.num("w", 9525) : own != null ? own.num("w", 9525) : 9525);
	StringBuilder s = new StringBuilder("<svg class=\"s\" width=\"" + n(Math.max(1, w)) + "\" height=\"" + n(Math.max(1, h)) + "\">");
	String inside = "";
	if (picture != null) {
		String id = "p" + look.pack.shared.ids++, img = image(picture, look, path, w, h);
		if (img.length() > 0) {
			defs.append("<clipPath id=\"").append(id).append("\"><path d=\"").append(d).append("\"/></clipPath>");
			inside = "<g clip-path=\"url(#" + id + ")\">" + img + "</g>";
		}
	}
	String extra = "";
	if (stroke != null && !stroke.equals("none")) {
		thick = Math.max(thick, 0.5);
		Node dash = line == null ? null : line.kid("a:prstDash");
		String kind = dash == null ? "solid" : dash.get("val");
		extra = " stroke=\"" + stroke + "\" stroke-width=\"" + n(thick) + "\"";
		if (!kind.equals("solid")) {
			double u = thick;
			extra += " stroke-dasharray=\"" + (kind.toLowerCase().contains("dashdotdot") ? n(u * 6) + " " + n(u * 2) + " " + n(u) + " " + n(u * 2) + " " + n(u) + " " + n(u * 2)
				: kind.toLowerCase().contains("dashdot") ? n(u * 4) + " " + n(u * 2) + " " + n(u) + " " + n(u * 2) : kind.toLowerCase().contains("dash") ? n(u * (kind.startsWith("lg") ? 8 : 4)) + " " + n(u * 3) : n(u) + " " + n(u * (kind.equals("sysDot") ? 1 : 2))) + "\"";
		}
		if (line != null) for (String end : new String[] { "a:headEnd", "a:tailEnd" }) {
			Node e = line.kid(end);
			if (e == null || e.get("type", "none").equals("none")) continue;
			String id = "p" + look.pack.shared.ids++;
			defs.append("<marker id=\"").append(id).append("\" viewBox=\"0 0 10 10\" refX=\"8\" refY=\"5\" markerWidth=\"4\" markerHeight=\"4\" orient=\"auto-start-reverse\">")
				.append(e.get("type").equals("oval") ? "<circle cx=\"5\" cy=\"5\" r=\"5\"" : "<path d=\"M0 0L10 5L0 10Z\"").append(" fill=\"").append(stroke).append("\"/></marker>");
			extra += (end.equals("a:headEnd") ? " marker-start" : " marker-end") + "=\"url(#" + id + ")\"";
		}
	}
	if (fill.equals("none") && extra.length() == 0 && inside.length() == 0) return "";
	if (defs.length() > 0) s.append("<defs>").append(defs).append("</defs>");
	String kind = preset == null ? "" : preset.get("prst");
	if (kind.matches("(ellipseR|r)ibbon2?|wedge.*")) {
		//Made of pieces on top of each other. In the balloons, the line goes under the fill so that the pieces look joined.
		boolean balloon = kind.startsWith("wedge");
		if (balloon && extra.length() > 0) s.append("<path d=\"").append(d).append("\" fill=\"none\"").append(extra.replace("stroke-width=\"" + n(thick) + "\"", "stroke-width=\"" + n(thick * 2) + "\"")).append("/>");
		for (String part : d.split("(?<=Z)(?=M)")) s.append("<path d=\"").append(part).append("\" fill=\"").append(fill).append("\"").append(balloon ? "" : extra).append("/>");
		return s.append(inside).append("</svg>").toString();
	}
	if (!fill.equals("none")) s.append("<path d=\"").append(d).append("\" fill=\"").append(fill).append("\" fill-rule=\"evenodd\"/>");
	s.append(inside);
	if (extra.length() > 0) s.append("<path d=\"").append(d).append("\" fill=\"none\"").append(extra).append("/>");
	return s.append("</svg>").toString();
}

private static String styled(Node list, int index, Look look, String own, String path, double w, double h, StringBuilder defs) throws Exception {
	java.util.List<Node> k = list.kids();
	if (k.isEmpty()) return null;
	Node pick = k.get(Math.max(0, Math.min(k.size(), index) - 1));
	org.w3c.dom.Element box = pick.e.getOwnerDocument().createElement("box");
	box.appendChild(pick.e.cloneNode(true));
	return paint(new Node(box), look, own, path, w, h, defs);
}

//Position and size, turned and mirrored
private static String place(double x, double y, double w, double h, Node xfrm) {
	String s = "left:" + n(x) + "px;top:" + n(y) + "px;width:" + n(w) + "px;height:" + n(h) + "px;";
	if (xfrm == null) return s;
	return xfrm.num("rot", 0) == 0 ? s : s + "transform:rotate(" + n(xfrm.num("rot", 0) / 60000) + "deg);";
}

//Only the drawing is mirrored, never the text
private static String mirrored(String svg, Node xfrm) {
	if (xfrm == null) return svg;
	boolean h = xfrm.get("flipH").matches("1|true"), v = xfrm.get("flipV").matches("1|true");
	return h || v ? svg.replaceFirst("<svg class=\"s\"", "<svg class=\"s\" style=\"transform:scale(" + (h ? -1 : 1) + "," + (v ? -1 : 1) + ")\"") : svg;
}

private static String family(String name) {
	String l = name.toLowerCase();
	String other = l.matches(".*(times|cambria|georgia|garamond|serif|roman|book|palatino|constantia|didot|bodoni|minion|baskerville|caslon|century school).*") && !l.contains("sans") ? "serif"
		: l.matches(".*(courier|consolas|mono).*") ? "monospace" : l.matches(".*(script|brush|vivaldi|edwardian|kunstler|palace|hand|chancery|corsiva).*") ? "cursive" : "sans-serif";
	return "'" + name.replace("'", "").replace("\"", "") + "'," + other;
}
//---- PowerPoint
private static final String CSS = "*{box-sizing:border-box}html,body{margin:0;padding:0;background:#fff;-webkit-print-color-adjust:exact;print-color-adjust:exact;-webkit-text-size-adjust:none}"
	+ "p,.p{margin:0;line-height:0;white-space:pre-wrap;overflow-wrap:break-word}svg.s{position:absolute;left:0;top:0;overflow:visible}span{text-decoration-skip-ink:none}.b{position:absolute}.tab{display:inline-block;white-space:pre;overflow:clip;vertical-align:baseline}"
	+ ".page{position:relative;overflow:hidden;break-after:page;break-inside:avoid;z-index:0}table{border-collapse:collapse;border-spacing:0;table-layout:fixed}td{padding:0;position:relative}";

private static class Slides {
	final Pack pack;
	final StringBuilder out = new StringBuilder();
	Look look;
	String path = "";
	Node defaults, master, layout;
	double width, height;

	Slides(Pack p) { pack = p; }

	String draw() throws Exception {
		Node pres = pack.xml("ppt/presentation.xml");
		width = px(pres.kid("p:sldSz").num("cx", 9144000));
		height = px(pres.kid("p:sldSz").num("cy", 6858000));
		defaults = pres.kid("p:defaultTextStyle");
		for (Node s : pres.kid("p:sldIdLst") == null ? new java.util.ArrayList<Node>() : pres.kid("p:sldIdLst").all("p:sldId")) {
			String slide = pack.links("ppt/presentation.xml").get(s.get("r:id"))[0];
			Node x = pack.xml(slide);
			if (x.get("show", "1").matches("0|false")) continue;
			String layoutPath = pack.linked(slide, "slideLayout"), masterPath = pack.linked(layoutPath, "slideMaster");
			layout = pack.xml(layoutPath);
			master = pack.xml(masterPath);
			look = new Look(pack, pack.xml(pack.linked(masterPath, "theme")));
			look.useMap(master.kid("p:clrMap"));
			look.useMap(layout.kid("p:clrMapOvr/a:overrideClrMapping"));
			look.useMap(x.kid("p:clrMapOvr/a:overrideClrMapping"));
			out.append("<div class=\"page\" style=\"width:").append(n(width)).append("px;height:").append(n(height)).append("px\">");
			if (!background(x, slide) && !background(layout, layoutPath)) background(master, masterPath);
			boolean all = !x.get("showMasterSp", "1").matches("0|false");
			if (all && !layout.get("showMasterSp", "1").matches("0|false")) tree(master, masterPath, false);
			if (all) tree(layout, layoutPath, false);
			tree(x, slide, true);
			out.append("</div>");
		}
		return "@page{size:" + n(width) + "px " + n(height) + "px;margin:0}";
	}

	boolean background(Node of, String from) throws Exception {
		Node bg = of.kid("p:cSld/p:bg");
		if (bg == null) return false;
		StringBuilder defs = new StringBuilder();
		String fill = null;
		if (bg.kid("p:bgPr") != null) fill = paint(bg.kid("p:bgPr"), look, null, from, width, height, defs);
		else if (bg.kid("p:bgRef") != null) {
			Node r = bg.kid("p:bgRef");
			int i = (int) r.num("idx", 1001);
			String c = look.colour(r, null);
			fill = i > 1000 && look.backs != null ? styled(look.backs, i - 1000, look, c, pack.linked(from, "theme"), width, height, defs) : c == null ? null : "#" + c;
		}
		if (fill == null || fill.equals("none")) return fill != null;
		out.append("<svg class=\"s\" width=\"").append(n(width)).append("\" height=\"").append(n(height)).append("\"><defs>").append(defs).append("</defs><rect width=\"100%\" height=\"100%\" fill=\"").append(fill).append("\"/></svg>");
		return true;
	}

	void tree(Node of, String from, boolean own) throws Exception {
		path = from;
		Node t = of.kid("p:cSld/p:spTree");
		if (t != null) for (Node k : t.kids()) item(k, own, 0, 0, 1, 1);
	}

	//x, y, kx, ky: where the group that holds the element begins, and how much it is stretched
	void item(Node k, boolean own, double x, double y, double kx, double ky) throws Exception {
		String name = k.name();
		if (!name.matches("p:(sp|pic|cxnSp|grpSp|graphicFrame)")) return;
		Node hidden = k.deep("p:cNvPr");
		if (hidden != null && hidden.get("hidden").matches("1|true")) return;
		Node ph = k.kid("p:nvSpPr/p:nvPr/p:ph", "p:nvPicPr/p:nvPr/p:ph", "p:nvGraphicFramePr/p:nvPr/p:ph");
		if (ph != null && !own) return;
		if (name.equals("p:grpSp")) {
			Node m = k.kid("p:grpSpPr/a:xfrm");
			if (m == null || m.kid("a:chOff") == null) { for (Node c : k.kids()) item(c, own, x, y, kx, ky); return; }
			double w = px(m.kid("a:ext").num("cx", 0)) * kx, h = px(m.kid("a:ext").num("cy", 0)) * ky, cw = px(m.kid("a:chExt").num("cx", 0)), ch = px(m.kid("a:chExt").num("cy", 0));
			double sx = cw == 0 ? kx : w / cw, sy = ch == 0 ? ky : h / ch, left = x + px(m.kid("a:off").num("x", 0)) * kx, top = y + px(m.kid("a:off").num("y", 0)) * ky;
			boolean fh = m.get("flipH").matches("1|true"), fv = m.get("flipV").matches("1|true");
			out.append("<div class=\"b\" style=\"").append(place(left, top, w, h, m)).append(fh || fv ? "scale:" + (fh ? -1 : 1) + " " + (fv ? -1 : 1) + ";" : "").append("\">");
			for (Node c : k.kids()) item(c, own, -px(m.kid("a:chOff").num("x", 0)) * sx, -px(m.kid("a:chOff").num("y", 0)) * sy, sx, sy);
			out.append("</div>");
			return;
		}
		Node pr = k.kid("p:spPr"), inLayout = ph == null ? null : same(layout, ph), inMaster = ph == null ? null : same(master, inLayout == null ? ph : inLayout.deep("p:ph"));
		Node m = pr == null ? k.kid("p:xfrm") : pr.kid("a:xfrm");
		if (m == null && inLayout != null) m = inLayout.kid("p:spPr/a:xfrm");
		if (m == null && inMaster != null) m = inMaster.kid("p:spPr/a:xfrm");
		if (m == null || m.kid("a:ext") == null) return;
		double w = px(m.kid("a:ext").num("cx", 0)) * kx, h = px(m.kid("a:ext").num("cy", 0)) * ky;
		out.append("<div class=\"b\" style=\"").append(place(x + px(m.kid("a:off").num("x", 0)) * kx, y + px(m.kid("a:off").num("y", 0)) * ky, w, h, m)).append("\">");
		if (name.equals("p:graphicFrame")) {
			Node t = k.kid("a:graphic/a:graphicData/a:tbl"), old = k.deep("p:pic");
			if (t != null) table(t, w);
			else if (old != null) out.append(shape(old.kid("p:spPr"), null, old.kid("p:blipFill"), look, path, w, h));
		} else {
			//What the slide does not say about the shape is in its layout
			if (pr != null && ph != null && name.equals("p:sp")) pr = joined(pr, inLayout, inMaster);
			out.append(mirrored(shape(pr, k.kid("p:style"), k.kid("p:blipFill"), look, path, w, h), m));
			Node body = k.kid("p:txBody");
			if (body != null) text(body, ph, inLayout, inMaster, k.kid("p:style/a:fontRef"), pr, w, h);
		}
		out.append("</div>");
	}

	Node joined(Node pr, Node... from) {
		org.w3c.dom.Element r = (org.w3c.dom.Element) pr.e.cloneNode(true);
		for (Node f : from) if (f != null && f.kid("p:spPr") != null) for (Node k : f.kid("p:spPr").kids()) {
			String as = k.name().matches("a:(no|solid|grad|blip|patt)Fill") ? "a:(no|solid|grad|blip|patt)Fill" : k.name().endsWith("Geom") ? "a:(prst|cust)Geom" : k.name();
			boolean has = false;
			for (Node o : new Node(r).kids()) if (o.name().matches(as)) has = true;
			if (!has) r.appendChild(r.getOwnerDocument().importNode(k.e, true));
		}
		return new Node(r);
	}

	//The placeholder of the layout, or of the master, that matches this one
	Node same(Node of, Node ph) {
		if (ph == null || of.kid("p:cSld/p:spTree") == null) return null;
		String type = ph.get("type", "body"), idx = ph.get("idx");
		Node near = null;
		for (Node s : of.kid("p:cSld/p:spTree").kids()) {
			Node o = s.kid("p:nvSpPr/p:nvPr/p:ph", "p:nvPicPr/p:nvPr/p:ph");
			if (o == null) continue;
			if (of == layout && idx.length() > 0 && o.get("idx").equals(idx)) return s;
			String t = o.get("type", "body");
			if (near == null && (t.equals(type) || kind(t).equals(kind(type)))) near = s;
			if (t.equals(type) && !near.deep("p:ph").get("type", "body").equals(type)) near = s;
		}
		return near;
	}

	String kind(String type) {
		return type.matches("title|ctrTitle") ? "title" : type.matches("body|subTitle|obj|pic|chart|tbl|clipArt|dgm|media") ? "body" : type;
	}

	void text(Node body, Node ph, Node inLayout, Node inMaster, Node fontRef, Node pr, double w, double h) throws Exception {
		java.util.List<Node> boxes = new java.util.ArrayList<Node>(), styles = new java.util.ArrayList<Node>();
		boxes.add(body.kid("a:bodyPr"));
		styles.add(body.kid("a:lstStyle"));
		for (Node f : new Node[] { inLayout, inMaster }) if (f != null && f.kid("p:txBody") != null) {
			boxes.add(f.kid("p:txBody/a:bodyPr"));
			styles.add(f.kid("p:txBody/a:lstStyle"));
		}
		if (fontRef != null) styles.add(fontRef);
		String type = ph == null ? "" : kind(ph.get("type", "body"));
		if (master.kid("p:txStyles") != null) styles.add(master.kid(ph == null ? "p:txStyles/p:otherStyle" : type.equals("title") ? "p:txStyles/p:titleStyle" : type.equals("body") ? "p:txStyles/p:bodyStyle" : "p:txStyles/p:otherStyle"));
		styles.add(defaults);
		double l = px(number(first(boxes, "lIns"), 91440)), t = px(number(first(boxes, "tIns"), 45720)), r = px(number(first(boxes, "rIns"), 91440)), b = px(number(first(boxes, "bIns"), 45720));
		Node g = pr == null ? null : pr.kid("a:prstGeom");
		String kind = g == null ? "" : g.get("prst");
		double x = 0, y = 0;
		if (kind.equals("ellipse")) { x = w * 0.1464; y = h * 0.1464; }
		else if (kind.equals("roundRect")) {
			Node a = g.kid("a:avLst/a:gd");
			x = y = Math.min(w, h) * Math.min(0.5, (a == null ? 16667 : number(a.get("fmla").replace("val ", ""), 16667)) / 100000) * 0.29289;
		} else if (kind.equals("diamond")) { x = w / 4; y = h / 4; }
		else if (kind.equals("triangle")) { x = w / 4; y = h / 2; b -= y; }
		else if (kind.matches("ribbon2?|ellipseRibbon2?")) { x = w / 8; if (kind.endsWith("2")) b += h / 6; else t += h / 6; }
		l += x; r += x; t += y; b += y;
		String anchor = first(boxes, "anchor"), vert = first(boxes, "vert"), wrap = first(boxes, "wrap");
		double scale = 1, less = 0;
		boolean fit = false;
		for (Node o : boxes) {
			if (o == null || o.kid("a:normAutofit", "a:spAutoFit", "a:noAutofit") == null) continue;
			fit = o.kid("a:normAutofit") != null;
			if (o == boxes.get(0) && fit) {
				scale = o.kid("a:normAutofit").num("fontScale", 100000) / 100000;
				less = o.kid("a:normAutofit").num("lnSpcReduction", 0) / 100000;
			}
			break;
		}
		boolean turned = vert.startsWith("vert") || vert.equals("eaVert");
		double iw = turned ? h : w, ih = turned ? w : h;
		out.append("<div class=\"b").append(fit ? " fit" : "").append("\" style=\"display:flex;flex-direction:column;justify-content:").append(anchor.equals("ctr") ? "center" : anchor.equals("b") ? "flex-end" : "flex-start")
			.append(";padding:").append(n(t)).append("px ").append(n(r)).append("px ").append(n(b)).append("px ").append(n(l)).append("px;left:").append(n((w - iw) / 2)).append("px;top:").append(n((h - ih) / 2)).append("px;width:").append(n(iw)).append("px;height:").append(n(ih)).append("px")
			.append(turned ? ";transform:rotate(" + (vert.equals("vert270") ? -90 : 90) + "deg)" : "").append("\"><div class=\"t\" style=\"flex:none").append(wrap.equals("none") ? ";white-space:nowrap;align-self:" + side(body, styles) + "\" data-wide=\"1" : "").append("\">");
		paragraphs(body, styles, scale, less);
		out.append("</div></div>");
	}

	//Text that does not wrap grows to both sides when it is centred
	String side(Node body, java.util.List<Node> styles) {
		Node p = body.kid("a:p");
		String a = p == null ? "" : first(levels(p, styles), "algn");
		return a.equals("ctr") ? "center" : a.equals("r") ? "flex-end" : "flex-start";
	}

	String first(java.util.List<Node> of, String attribute) {
		for (Node o : of) if (o != null && o.has(attribute)) return o.get(attribute);
		return "";
	}

	Node firstKid(java.util.List<Node> of, String... names) {
		for (Node o : of) if (o != null) for (Node k : o.kids()) for (String w : names) if (k.name().equals(w)) return k;
		return null;
	}

	java.util.List<Node> levels(Node p, java.util.List<Node> styles) {
		java.util.List<Node> r = new java.util.ArrayList<Node>();
		Node own = p.kid("a:pPr");
		int level = own == null ? 1 : 1 + (int) own.num("lvl", 0);
		if (own != null) r.add(own);
		for (Node s : styles) if (s != null) {
			if (s.name().equals("a:fontRef")) { r.add(s); continue; }
			if (s.kid("a:lvl" + level + "pPr") != null) r.add(s.kid("a:lvl" + level + "pPr"));
			else if (s.kid("a:defPPr") != null) r.add(s.kid("a:defPPr"));
		}
		return r;
	}

	void paragraphs(Node body, java.util.List<Node> styles, double scale, double less) throws Exception {
		java.util.Map<String, Integer> counts = new java.util.HashMap<String, Integer>();
		boolean begin = true;
		for (Node p : body.all("a:p")) {
			java.util.List<Node> at = levels(p, styles), look0 = new java.util.ArrayList<Node>();
			for (Node a : at) {
				if (a.name().equals("a:fontRef")) look0.add(a);
				else if (a.kid("a:defRPr") != null && a != p.kid("a:pPr")) look0.add(a.kid("a:defRPr"));
			}
			Node own = p.kid("a:pPr");
			int level = own == null ? 0 : (int) own.num("lvl", 0);
			double left = px(number(first(at, "marL"), 0)), indent = px(number(first(at, "indent"), 0));
			Node ls = firstKid(at, "a:lnSpc"), before = firstKid(at, "a:spcBef"), after = firstKid(at, "a:spcAft");
			double lines = 1 - less, exact = 0;
			if (ls != null && ls.kid("a:spcPct") != null) lines = ls.kid("a:spcPct").num("val", 100000) / 100000 - less;
			if (ls != null && ls.kid("a:spcPts") != null) exact = ls.kid("a:spcPts").num("val", 0) / 100 * 96 / 72;
			java.util.List<Node> parts = p.all("a:r", "a:br", "a:fld");
			boolean empty = parts.isEmpty();
			java.util.List<Node> one = new java.util.ArrayList<Node>();
			Node rp = empty ? p.kid("a:endParaRPr") : parts.get(0).kid("a:rPr");
			if (rp != null) one.add(rp);
			one.addAll(look0);
			double size = number(first(one, "sz"), 1800) / 100 * 96 / 72 * scale;
			String align = first(at, "algn");
			out.append("<p style=\"text-align:").append(align.equals("ctr") ? "center" : align.equals("r") ? "right" : align.startsWith("just") || align.equals("dist") ? "justify" : "left")
				.append(";padding-left:").append(n(left)).append("px;text-indent:").append(n(indent)).append("px;margin:").append(n(begin ? 0 : gap(before, size, less))).append("px 0 ").append(n(gap(after, size, less))).append("px;font-size:").append(n(size)).append("px\"");
			Node tabs = firstKid(at, "a:tabLst");
			if (tabs != null) {
				out.append(" data-tabs=\"");
				for (Node t : tabs.all("a:tab")) out.append(n(px(t.num("pos", 0)))).append(",").append(t.get("algn", "l")).append(",;");
				out.append("\"");
			}
			out.append(">");
			begin = false;
			Node bullet = firstKid(at, "a:buNone", "a:buChar", "a:buAutoNum", "a:buBlip");
			if (!empty && bullet != null && !bullet.name().equals("a:buNone")) {
				String mark = bullet.name().equals("a:buChar") ? bullet.get("char") : "•";
				if (bullet.name().equals("a:buAutoNum")) {
					String key = level + bullet.get("type");
					int number = counts.containsKey(key) ? counts.get(key) + 1 : (int) bullet.num("startAt", 1);
					counts.put(key, number);
					mark = numbered(bullet.get("type"), number);
				}
				for (java.util.Iterator<String> i = counts.keySet().iterator(); i.hasNext();) if (i.next().charAt(0) - '0' > level) i.remove();
				Node f = firstKid(at, "a:buFont", "a:buFontTx"), c = firstKid(at, "a:buClr"), pct = firstKid(at, "a:buSzPct");
				String face = f == null || !f.has("typeface") || bullet.name().equals("a:buAutoNum") ? look.font(typeface(one)) : look.font(f.get("typeface"));
				String[] plain = symbol(face, mark);
				String colour = c == null ? colour(one) : look.colour(c, null);
				out.append("<span style=\"display:inline-block;text-indent:0;min-width:").append(n(Math.max(0, -indent))).append("px;color:#").append(colour).append(";font-size:").append(n(size * (pct == null ? 1 : pct.num("val", 100000) / 100000))).append("px;")
					.append(line(plain[0], lines, exact)).append("\">").append(safe(plain[1])).append("</span>");
			} else if (!empty && bullet == null || bullet != null && bullet.name().equals("a:buNone")) counts.clear();
			for (Node r : parts) {
				one = new java.util.ArrayList<Node>();
				if (r.kid("a:rPr") != null) one.add(r.kid("a:rPr"));
				one.addAll(look0);
				if (r.name().equals("a:br")) { out.append("<br>"); continue; }
				Node t = r.kid("a:t");
				run(one, t == null ? "" : t.text(), scale, lines, exact);
			}
			if (empty || parts.get(parts.size() - 1).name().equals("a:br")) run(one, "\u200b", scale, lines, exact);
			out.append("</p>");
		}
	}

	double gap(Node g, double size, double less) {
		if (g == null) return 0;
		if (g.kid("a:spcPts") != null) return g.kid("a:spcPts").num("val", 0) / 100 * 96 / 72;
		return g.kid("a:spcPct") == null ? 0 : g.kid("a:spcPct").num("val", 0) / 100000 * size * 1.2 * (1 - less);
	}

	String typeface(java.util.List<Node> one) {
		Node f = firstKid(one, "a:latin");
		if (f != null && f.get("typeface").length() > 0) return f.get("typeface");
		for (Node o : one) if (o.name().equals("a:fontRef")) return o.get("idx").equals("major") ? "+mj-lt" : "+mn-lt";
		return "+mn-lt";
	}

	String colour(java.util.List<Node> one) {
		for (Node o : one) {
			String c = look.colour(o.name().equals("a:fontRef") ? o : o.kid("a:solidFill"), null);
			if (c == null && o.kid("a:gradFill/a:gsLst/a:gs") != null) c = look.colour(o.kid("a:gradFill/a:gsLst/a:gs"), null);
			if (c != null) return c;
		}
		return look.themed("tx1");
	}

	String line(String face, double lines, double exact) {
		return "font-family:" + family(face).replace("\"", "'") + ";line-height:" + (exact > 0 ? n(exact) + "px" : "calc(var(--f" + pack.font(face) + ")*" + n(lines) + ")") + ";";
	}

	void run(java.util.List<Node> one, String text, double scale, double lines, double exact) {
		String face = look.font(typeface(one)), cap = first(one, "cap"), under = first(one, "u"), strike = first(one, "strike");
		double size = number(first(one, "sz"), 1800) / 100 * 96 / 72 * scale, base = number(first(one, "baseline"), 0) / 100000, space = number(first(one, "spc"), 0) / 100 * 96 / 72;
		Node link = firstKid(one.subList(0, Math.min(1, one.size())), "a:hlinkClick"), mark = firstKid(one, "a:highlight"), outline = firstKid(one, "a:ln");
		boolean linked = link != null && link.get("r:id").length() > 0;
		String colour = linked ? look.themed("hlink") : colour(one);
		StringBuilder s = new StringBuilder(line(face, lines, exact)).append("color:#").append(colour).append(";font-size:").append(n(base == 0 ? size : size * 0.66)).append("px;");
		if (yes(first(one, "b")) && first(one, "b").length() > 0) s.append("font-weight:bold;");
		if (yes(first(one, "i")) && first(one, "i").length() > 0) s.append("font-style:italic;");
		String deco = (linked || under.length() > 0 && !under.equals("none") ? "underline " : "") + (strike.length() > 0 && !strike.equals("noStrike") ? "line-through" : "");
		if (deco.length() > 0) s.append("text-decoration:").append(deco.trim()).append(under.equals("dbl") ? " double" : "").append(";");
		if (cap.equals("all")) s.append("text-transform:uppercase;");
		if (cap.equals("small")) s.append("font-variant-caps:small-caps;");
		if (space != 0) s.append("letter-spacing:").append(n(space)).append("px;");
		if (base != 0) s.append("position:relative;top:").append(n(-base * size)).append("px;");
		if (mark != null) s.append("background:#").append(look.colour(mark, null)).append(";");
		if (outline != null && outline.kid("a:solidFill") != null) s.append("-webkit-text-stroke:").append(n(px(outline.num("w", 9525)))).append("px #").append(look.colour(outline.kid("a:solidFill"), null)).append(";");
		out.append("<span style=\"").append(s).append("\">").append(tabbed(symbol(face, text)[1], "")).append("</span>");
	}

	void table(Node t, double w) throws Exception {
		java.util.List<Node> cols = t.kid("a:tblGrid").all("a:gridCol"), rows = t.all("a:tr");
		Node pr = t.kid("a:tblPr");
		boolean head = pr != null && yes(pr.get("firstRow", "0")), bands = pr != null && yes(pr.get("bandRow", "0")), last = pr != null && yes(pr.get("lastRow", "0")), side = pr != null && yes(pr.get("firstCol", "0"));
		String id = pr == null || pr.kid("a:tableStyleId") == null ? "" : pr.kid("a:tableStyleId").text().trim();
		//The usual styles of PowerPoint are not written in the file, only their name
		String accent = null;
		boolean known = false;
		String[] medium = { "{073A0DAA-6AF3-43AB-8588-CEC1D06C72B9}", "dk1", "{5C22544A-7EE6-4342-B048-85BDC9FD1C3A}", "accent1", "{21E4AEA4-8DFA-4A89-87EB-49C32662AFE0}", "accent2", "{F5AB1C69-6EDB-4FF4-983F-18BD219EF322}", "accent3",
			"{00A15C55-8517-42AA-B614-E9B94910E393}", "accent4", "{7DF18680-E054-41AD-8BC1-D1AEF772440D}", "accent5", "{93296810-A885-4BE3-A3E7-6D5BEEA58F35}", "accent6" };
		for (int i = 0; i < medium.length; i += 2) if (medium[i].equalsIgnoreCase(id)) { accent = look.themed(medium[i + 1]); known = true; }
		boolean grid = id.equalsIgnoreCase("{5940675A-B579-460E-94D1-54222C63F5DA}");
		double total = 0;
		for (Node c : cols) total += c.num("w", 0);
		out.append("<table style=\"width:").append(n(w)).append("px\"><colgroup>");
		for (Node c : cols) out.append("<col style=\"width:").append(n(c.num("w", 0) / total * w)).append("px\">");
		out.append("</colgroup>");
		int row = 0;
		for (Node r : rows) {
			out.append("<tr style=\"height:").append(n(px(r.num("h", 0)))).append("px\">");
			int col = 0;
			for (Node c : r.all("a:tc")) {
				boolean top = head && row == 0 || last && row == rows.size() - 1, strong = top || side && col == 0;
				col++;
				if (yes(c.get("hMerge", "0")) || yes(c.get("vMerge", "0"))) continue;
				Node cp = c.kid("a:tcPr");
				StringBuilder defs = new StringBuilder(), css = new StringBuilder();
				String fill = cp == null ? null : paint(cp, look, null, path, 100, 100, defs);
				if (fill == null && known) fill = strong ? "#" + accent : "#" + mix(accent, bands && (row - (head ? 1 : 0)) % 2 == 0 ? 0.4 : 0.2);
				if (fill != null && fill.startsWith("url") && cp.kid("a:gradFill/a:gsLst/a:gs") != null) fill = "#" + look.colour(cp.kid("a:gradFill/a:gsLst/a:gs"), null);
				if (fill != null && fill.startsWith("#")) css.append("background:").append(fill).append(";");
				String[][] sides = { { "a:lnL", "left" }, { "a:lnR", "right" }, { "a:lnT", "top" }, { "a:lnB", "bottom" } };
				for (String[] s : sides) {
					Node l = cp == null ? null : cp.kid(s[0]);
					String c1 = l == null ? null : l.kid("a:noFill") != null ? "none" : look.colour(l.kid("a:solidFill"), null);
					if (c1 == null && known) css.append("border-").append(s[1]).append(":").append(head && row == 0 && s[1].equals("bottom") || head && row == 1 && s[1].equals("top") ? 4 : 1.33).append("px solid #").append(look.themed("lt1")).append(";");
					else if (c1 == null && grid) css.append("border-").append(s[1]).append(":1.33px solid #").append(look.themed("tx1")).append(";");
					else if (c1 != null && !c1.equals("none")) css.append("border-").append(s[1]).append(":").append(n(Math.max(0.6, px(l.num("w", 12700))))).append("px ").append(l.kid("a:prstDash") != null && !l.kid("a:prstDash").get("val").equals("solid") ? "dashed" : "solid").append(" #").append(c1).append(";");
				}
				String anchor = cp == null ? "" : cp.get("anchor");
				css.append("vertical-align:").append(anchor.equals("ctr") ? "middle" : anchor.equals("b") ? "bottom" : "top").append(";padding:").append(n(px(cp == null ? 45720 : cp.num("marT", 45720)))).append("px ").append(n(px(cp == null ? 91440 : cp.num("marR", 91440))))
					.append("px ").append(n(px(cp == null ? 45720 : cp.num("marB", 45720)))).append("px ").append(n(px(cp == null ? 91440 : cp.num("marL", 91440)))).append("px;");
				out.append("<td colspan=\"").append((int) c.num("gridSpan", 1)).append("\" rowspan=\"").append((int) c.num("rowSpan", 1)).append("\" style=\"").append(css).append("\">");
				java.util.List<Node> styles = new java.util.ArrayList<Node>();
				if (known && strong) styles.add(light());
				if (master.kid("p:txStyles/p:otherStyle") != null) styles.add(master.kid("p:txStyles/p:otherStyle"));
				styles.add(defaults);
				if (c.kid("a:txBody") != null) paragraphs(c.kid("a:txBody"), styles, 1, 0);
				out.append("</td>");
			}
			out.append("</tr>");
			row++;
		}
		out.append("</table>");
	}

	//White and bold, for the first row of a table
	Node light() throws Exception {
		StringBuilder s = new StringBuilder("<a:lstStyle xmlns:a=\"a\">");
		for (int i = 1; i < 10; i++) s.append("<a:lvl").append(i).append("pPr><a:defRPr b=\"1\"><a:solidFill><a:srgbClr val=\"").append(look.themed("lt1")).append("\"/></a:solidFill></a:defRPr></a:lvl").append(i).append("pPr>");
		return new Node(javax.xml.parsers.DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(new java.io.ByteArrayInputStream(s.append("</a:lstStyle>").toString().getBytes("UTF-8"))).getDocumentElement());
	}

	static String mix(String c, double k) {
		double[] v = Look.parse(c);
		for (int i = 0; i < 3; i++) v[i] = Look.gamma(Look.linear(v[i]) * k + 1 - k);
		return Look.hex(v);
	}
}

private static String numbered(String type, int v) {
	String k = type.startsWith("alphaLc") ? letters(v).toLowerCase() : type.startsWith("alphaUc") ? letters(v) : type.startsWith("romanLc") ? roman(v).toLowerCase() : type.startsWith("romanUc") ? roman(v) : "" + v;
	return type.endsWith("ParenBoth") ? "(" + k + ")" : type.endsWith("ParenR") ? k + ")" : type.endsWith("Plain") ? k : k + ".";
}

private static String letters(int v) {
	StringBuilder s = new StringBuilder();
	for (int i = 0; i <= (v - 1) / 26; i++) s.append((char) ('A' + (v - 1) % 26));
	return s.toString();
}

private static String roman(int v) {
	int[] k = { 1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1 };
	String[] r = { "M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I" };
	StringBuilder s = new StringBuilder();
	for (int i = 0; i < k.length; i++) while (v >= k[i]) { s.append(r[i]); v -= k[i]; }
	return s.toString();
}

//Symbol and Wingdings keep signs where other fonts keep letters. The usual ones are changed to the real sign.
private static String[] symbol(String face, String text) {
	String l = face.toLowerCase(), from = "", to = "";
	if (l.equals("wingdings")) { from = "§Øüvqnlwuà¨þoûðJ*(+"; to = "▪➢✔❖❑■●◆◆→□☑□✘⇨☺✉☎✉"; }
	else if (l.equals("symbol")) { from = "·®abgdDpSWmÞ"; to = "•→αβγδΔπΣΩμ⇒"; }
	else return new String[] { face, text };
	StringBuilder s = new StringBuilder();
	for (char c : text.toCharArray()) {
		char k = c >= 0xF000 && c <= 0xF0FF ? (char) (c - 0xF000) : c;
		int i = from.indexOf(k);
		s.append(i < 0 ? k : to.charAt(i));
	}
	return new String[] { "Segoe UI Symbol", s.toString() };
}

private static String tabbed(String text, String more) {
	String s = safe(text).replace("\u000b", "<br>");
	return s.indexOf('\t') < 0 ? s : s.replace("\t", "<span class=\"tab\"" + more + ">\u200b</span>");
}

//---- What the page does by itself before it is printed
private static String script(Shared p) {
	StringBuilder f = new StringBuilder("[");
	for (java.util.Map.Entry<String, Integer> e : p.fonts.entrySet()) f.append("\"").append(family(e.getKey())).append("\",");
	return "var R=document.documentElement,T=document.createElement('span');T.style.cssText='position:absolute;visibility:hidden;line-height:normal;font-size:200px;white-space:pre';T.textContent='Hg';document.body.appendChild(T);"
		+ f + "].forEach(function(f,i){T.style.fontFamily=f;R.style.setProperty('--f'+i,T.offsetHeight/200)});T.remove();\n"
		//Tabs: each one ends at the next position marked in the paragraph
		+ "function tabs(p){var t=p.querySelectorAll('.tab');if(!t.length||p.dataset.done)return;p.dataset.done=1;var b=p.getBoundingClientRect(),c=getComputedStyle(p),o=b.left,k=p.offsetWidth?b.width/p.offsetWidth:1,"
		+ "s=(p.dataset.tabs||'').split(';').filter(Boolean).map(function(x){x=x.split(',');return[+x[0],x[1],x[2]]}),d=+p.dataset.step||96;"
		//Word lets the text go past the margin to reach its tab
		+ "var far=s.length?s[s.length-1][0]:0;if(far>p.clientWidth&&far<p.clientWidth*1.6&&c.textAlign=='left')p.style.marginRight=(parseFloat(c.marginRight)-far+p.clientWidth-2)+'px';"
		+ "t.forEach(function(e,i){e.style.width='0';var x=(e.getBoundingClientRect().left-o)/k,g=parseFloat(c.paddingLeft),n=s.find(function(a){return a[0]>x+.5});if(!n&&g>x+.5)n=[g,'l',''];if(!n)n=[(Math.floor((x+.5)/d)+1)*d,'l',''];"
		+ "var w=n[0]-x;if(n[1]!='l'&&n[1]!='left'){var r=document.createRange();r.setStartAfter(e);if(t[i+1])r.setEndBefore(t[i+1]);else r.setEndAfter(p.lastChild);var a=r.getClientRects(),q=0;for(var j=0;j<a.length;j++)q=Math.max(q,a[j].right-e.getBoundingClientRect().right);"
		+ "q/=k;w-=n[1][0]=='c'?q/2:q}e.style.width=Math.max(0,w-.05)+'px';if(n[2]&&w>4){e.textContent=n[2].repeat(300);e.style.textIndent='0'}})}\n"
		//Text that shrinks to stay inside its box
		+ "function fit(e){var t=e.firstElementChild,c=getComputedStyle(e),h=e.clientHeight-parseFloat(c.paddingTop)-parseFloat(c.paddingBottom),k=1;while(t.offsetHeight*(t.style.zoom||1)>h+1&&k>.3){k-=.03;t.style.zoom=k}}\n";
}
//---- Word
private static final java.util.Set<String> PARTS = new java.util.HashSet<String>(java.util.Arrays.asList("w:rFonts", "w:spacing", "w:ind"));

//What the styles and the text itself say about a paragraph or a piece of text; the last one wins
private static class Props {
	final java.util.Map<String, java.util.Map<String, String>> a = new java.util.HashMap<String, java.util.Map<String, String>>();
	final java.util.Map<String, Node> nodes = new java.util.HashMap<String, Node>();
	final java.util.TreeMap<Double, String> tabs = new java.util.TreeMap<Double, String>();

	Props with(Props o) {
		if (o == null) return this;
		a.putAll(o.a);
		nodes.putAll(o.nodes);
		tabs.putAll(o.tabs);
		return this;
	}

	Props add(Node pr) {
		if (pr == null) return this;
		for (Node k : pr.kids()) {
			java.util.Map<String, String> v = new java.util.HashMap<String, String>(), old = a.get(k.name());
			org.w3c.dom.NamedNodeMap l = k.e.getAttributes();
			for (int i = 0; i < l.getLength(); i++) v.put(l.item(i).getNodeName(), l.item(i).getNodeValue());
			if (k.name().equals("w:tabs")) {
				for (Node t : k.all("w:tab")) {
					double at = t.num("w:pos", 0) / 15;
					if (t.get("w:val").equals("clear")) tabs.remove(at);
					else tabs.put(at, t.get("w:val") + "," + (t.get("w:leader").matches("dot|middleDot") ? "." : t.get("w:leader").matches("hyphen") ? "-" : t.get("w:leader").matches("underscore|heavy") ? "_" : ""));
				}
				continue;
			}
			if (old != null && PARTS.contains(k.name())) {
				java.util.Map<String, String> m = new java.util.HashMap<String, String>(old);
				if (v.containsKey("w:ascii")) m.remove("w:asciiTheme");
				if (v.containsKey("w:asciiTheme")) m.remove("w:ascii");
				if (v.containsKey("w:firstLine")) m.remove("w:hanging");
				if (v.containsKey("w:hanging")) m.remove("w:firstLine");
				if (v.containsKey("w:start")) m.remove("w:left");
				m.putAll(v);
				v = m;
			}
			a.put(k.name(), v);
			nodes.put(k.name(), k);
		}
		return this;
	}

	String get(String name, String attribute) {
		java.util.Map<String, String> m = a.get(name);
		return m == null || !m.containsKey(attribute) ? "" : m.get(attribute);
	}

	String val(String name) { return get(name, "w:val"); }
	boolean on(String name) { return a.containsKey(name) && yes(val(name).length() == 0 ? "1" : val(name)); }
}

private static class Pages {
	final Pack pack;
	StringBuilder out = new StringBuilder();
	Look look;
	String path = "word/document.xml";
	final java.util.Map<String, Node> styles = new java.util.HashMap<String, Node>(), numbers = new java.util.HashMap<String, Node>(), lists = new java.util.HashMap<String, Node>();
	final java.util.Map<String, int[]> counts = new java.util.HashMap<String, int[]>();
	final java.util.Set<String> restarted = new java.util.HashSet<String>();
	Props basePara = new Props(), baseRun = new Props();
	String normal = "", normalTable = "";
	double step = 48;
	boolean modern, sum;
	//Fields such as the page number: what was read, and if the saved result is being skipped
	java.util.ArrayDeque<String> fields = new java.util.ArrayDeque<String>();
	int skipping;

	Pages(Pack p) { pack = p; }

	String draw() throws Exception {
		look = new Look(pack, pack.xml(pack.linked(path, "theme")));
		Node s = pack.xml(pack.linked(path, "styles")), n = pack.xml(pack.linked(path, "numbering")), set = pack.xml(pack.linked(path, "settings"));
		if (s != null) {
			basePara.add(s.kid("w:docDefaults/w:pPrDefault/w:pPr"));
			baseRun.add(s.kid("w:docDefaults/w:rPrDefault/w:rPr"));
			for (Node k : s.all("w:style")) {
				styles.put(k.get("w:styleId"), k);
				if (k.get("w:default").matches("1|true")) {
					if (k.get("w:type").equals("paragraph")) normal = k.get("w:styleId");
					if (k.get("w:type").equals("table")) normalTable = k.get("w:styleId");
				}
			}
		}
		if (n != null) {
			for (Node k : n.all("w:abstractNum")) lists.put(k.get("w:abstractNumId"), k);
			for (Node k : n.all("w:num")) numbers.put(k.get("w:numId"), k);
		}
		if (set != null) {
			if (set.kid("w:defaultTabStop") != null) step = set.kid("w:defaultTabStop").num("w:val", 720) / 15;
			//Between two paragraphs Word leaves only the larger space, unless the document asks for the old way
			sum = set.kid("w:compat/w:doNotUseHTMLParagraphAutoSpacing") != null;
			if (set.kid("w:compat") != null) for (Node c : set.kid("w:compat").all("w:compatSetting")) if (c.get("w:name").equals("compatibilityMode")) modern = c.num("w:val", 0) >= 15;
		}
		//Each section has its own page
		java.util.List<Node> all = pack.xml(path).kid("w:body").kids(), part = new java.util.ArrayList<Node>();
		java.util.Map<String, String> papers = new java.util.HashMap<String, String>();
		StringBuilder css = new StringBuilder();
		int count = pack.shared.sections;
		for (int i = 0; i < all.size(); i++) {
			Node k = all.get(i), sect = k.name().equals("w:sectPr") ? k : k.kid("w:pPr/w:sectPr");
			if (!k.name().equals("w:sectPr")) part.add(k);
			if (sect == null && i < all.size() - 1) continue;
			section(sect, part, css, count++, papers);
			part.clear();
		}
		pack.shared.sections = count;
		return css.toString();
	}

	static final String CSS = ".sec,.hf{display:none}.body,.c,.h,.f,.t{display:flex;flex-direction:column}"
			+ ".body,.h,.f{position:absolute}.body>*,.c>*,.h>*,.f>*,.t>*{flex:none;min-width:0}.p{position:relative}.an{position:absolute;display:block;text-indent:0;text-align:left}.in{position:relative;display:inline-block;text-indent:0;text-align:left;vertical-align:baseline}td{overflow-wrap:break-word}";

	void section(Node s, java.util.List<Node> part, StringBuilder css, int number, java.util.Map<String, String> papers) throws Exception {
		Node size = s == null ? null : s.kid("w:pgSz"), mar = s == null ? null : s.kid("w:pgMar"), cols = s == null ? null : s.kid("w:cols"), edge = s == null ? null : s.kid("w:pgBorders");
		double w = size == null ? 794 : size.num("w:w", 11906) / 15, h = size == null ? 1123 : size.num("w:h", 16838) / 15;
		double top = mar == null ? 96 : mar.num("w:top", 1440) / 15, bottom = mar == null ? 96 : mar.num("w:bottom", 1440) / 15, left = mar == null ? 96 : (mar.num("w:left", 1440) + mar.num("w:gutter", 0)) / 15, right = mar == null ? 96 : mar.num("w:right", 1440) / 15;
		css.append("@page s").append(number).append("{size:").append(n(w)).append("px ").append(n(h)).append("px;margin:0}");
		String kind = s == null || s.kid("w:type") == null ? "nextPage" : s.kid("w:type").get("w:val"), align = s == null || s.kid("w:vAlign") == null ? "" : s.kid("w:vAlign").get("w:val");
		int columns = cols == null ? 1 : (int) cols.num("w:num", 1);
		out.append("<div class=\"sec\" data-n=\"").append(number).append("\" data-box=\"").append(n(w)).append(",").append(n(h)).append(",").append(n(Math.abs(top))).append(",").append(n(right)).append(",").append(n(Math.abs(bottom))).append(",").append(n(left)).append(",")
			.append(n(mar == null ? 48 : mar.num("w:header", 720) / 15)).append(",").append(n(mar == null ? 48 : mar.num("w:footer", 720) / 15)).append(",").append(top < 0 ? 1 : 0).append("\" data-kind=\"").append(kind).append("\" data-first=\"").append(s != null && s.kid("w:titlePg") != null && yes(s.kid("w:titlePg").get("w:val", "1")) ? 1 : "")
			.append("\" data-align=\"").append(align).append("\" data-cols=\"").append(columns > 1 ? columns + "," + n(cols.num("w:space", 720) / 15) : "").append("\"");
		if (edge != null) {
			boolean page = edge.get("w:offsetFrom").equals("page");
			StringBuilder b = new StringBuilder("position:absolute;z-index:" + (edge.get("w:zOrder").equals("back") ? -1 : 1) + ";");
			String[] names = { "top", "right", "bottom", "left" };
			double[] m = { Math.abs(top), right, Math.abs(bottom), left };
			for (int i = 0; i < 4; i++) {
				Node e = edge.kid("w:" + names[i]);
				double space = e == null ? 0 : e.num("w:space", 0) * 96 / 72, thick = e == null ? 0 : thick(e);
				b.append(names[i]).append(":").append(n(e == null ? m[i] : page ? space : m[i] - space - thick)).append("px;");
				if (e != null) b.append("border-").append(names[i]).append(":").append(border(e)).append(";");
			}
			out.append(" data-edge=\"").append(b).append("\"");
		}
		out.append(">");
		blocks(part, null, null);
		out.append("</div>");
		//Without its own header, a section keeps the one before
		if (s != null) for (Node r : s.all("w:headerReference", "w:footerReference")) {
			String[] l = pack.links("word/document.xml").get(r.get("r:id"));
			Node x = l == null ? null : pack.xml(l[0]);
			if (x == null) continue;
			path = l[0];
			out.append("<div class=\"hf\" data-of=\"").append(number).append("\" data-what=\"").append(r.name().equals("w:headerReference") ? "h" : "f").append(r.get("w:type", "default")).append("\">");
			blocks(x.kids(), null, null);
			out.append("</div>");
			path = "word/document.xml";
		}
	}

	java.util.List<Node> chain(String id) {
		java.util.LinkedList<Node> r = new java.util.LinkedList<Node>();
		Node s = styles.get(id);
		while (s != null && r.size() < 20) {
			r.addFirst(s);
			s = s.kid("w:basedOn") == null ? null : styles.get(s.kid("w:basedOn").get("w:val"));
		}
		return r;
	}

	//Paragraphs and tables, also the ones inside controls
	void blocks(java.util.List<Node> list, Props tablePara, Props tableRun) throws Exception {
		java.util.List<Node> all = new java.util.ArrayList<Node>();
		flat(list, all);
		for (int i = 0; i < all.size(); i++) {
			Node k = all.get(i);
			if (k.name().equals("w:tbl")) table(k);
			else paragraph(k, i == 0 ? null : all.get(i - 1), i == all.size() - 1 ? null : all.get(i + 1), tablePara, tableRun);
		}
	}

	void flat(java.util.List<Node> from, java.util.List<Node> to) {
		for (Node k : from) {
			if (k.name().matches("w:(p|tbl)")) to.add(k);
			else if (k.name().equals("w:sdt") && k.kid("w:sdtContent") != null) flat(k.kid("w:sdtContent").kids(), to);
			else if (k.name().matches("w:(ins|customXml|moveTo)")) flat(k.kids(), to);
		}
	}

	String styleOf(Node p) {
		if (p == null || !p.name().equals("w:p")) return "-";
		Node s = p.kid("w:pPr/w:pStyle");
		return s == null || !styles.containsKey(s.get("w:val")) ? normal : s.get("w:val");
	}

	Props paraProps(Node p, Props table) {
		Props r = new Props().with(basePara).with(table), own = new Props().add(p.kid("w:pPr"));
		for (Node s : chain(styleOf(p))) r.add(s.kid("w:pPr"));
		Node level = level(own.nodes.get("w:numPr") != null ? own : r, styleOf(p));
		if (level != null) {
			if (own.nodes.get("w:numPr") != null || !r.a.containsKey("w:ind")) r.add(level.kid("w:pPr"));
			else { Props l = new Props().add(level.kid("w:pPr")); l.with(r); r = l; }
		}
		return r.add(p.kid("w:pPr"));
	}

	//Level of the list a paragraph belongs to, or null
	Node level(Props p, String style) {
		Node np = p.nodes.get("w:numPr");
		if (np == null || np.kid("w:numId") == null) return null;
		Node num = numbers.get(np.kid("w:numId").get("w:val"));
		if (num == null || num.kid("w:abstractNumId") == null) return null;
		Node list = lists.get(num.kid("w:abstractNumId").get("w:val"));
		if (list == null) return null;
		if (list.kid("w:numStyleLink") != null) {
			Node s = styles.get(list.kid("w:numStyleLink").get("w:val")), other = s == null ? null : s.kid("w:pPr/w:numPr/w:numId"), on = other == null ? null : numbers.get(other.get("w:val"));
			if (on != null && lists.containsKey(on.kid("w:abstractNumId").get("w:val"))) list = lists.get(on.kid("w:abstractNumId").get("w:val"));
		}
		String at = np.kid("w:ilvl") == null ? null : np.kid("w:ilvl").get("w:val");
		if (at == null) for (Node l : list.all("w:lvl")) if (l.kid("w:pStyle") != null && l.kid("w:pStyle").get("w:val").equals(style)) at = l.get("w:ilvl");
		if (at == null) at = "0";
		for (Node o : num.all("w:lvlOverride")) if (o.get("w:ilvl").equals(at) && o.kid("w:lvl") != null) return o.kid("w:lvl");
		for (Node l : list.all("w:lvl")) if (l.get("w:ilvl").equals(at)) return l;
		return null;
	}

	String label(Props p, Node level) {
		Node np = p.nodes.get("w:numPr"), num = numbers.get(np.kid("w:numId").get("w:val"));
		String key = num.kid("w:abstractNumId").get("w:val");
		int at = (int) level.num("w:ilvl", 0);
		int[] c = counts.get(key);
		if (c == null) counts.put(key, c = new int[9]);
		java.util.List<Node> siblings = new Node((org.w3c.dom.Element) level.e.getParentNode()).all("w:lvl");
		int[] start = new int[9];
		java.util.Arrays.fill(start, 1);
		String[] format = new String[9];
		for (Node l : siblings) {
			int i = (int) l.num("w:ilvl", 0);
			if (i > 8) continue;
			if (l.kid("w:start") != null) start[i] = (int) l.kid("w:start").num("w:val", 1);
			format[i] = l.kid("w:numFmt") == null ? "decimal" : l.kid("w:numFmt").get("w:val");
		}
		for (Node o : num.all("w:lvlOverride")) if (o.kid("w:startOverride") != null && restarted.add(num.get("w:numId") + "/" + o.get("w:ilvl"))) {
			int i = (int) o.num("w:ilvl", 0);
			c[i] = 0;
			start[i] = (int) o.kid("w:startOverride").num("w:val", 1);
		}
		c[at] = c[at] == 0 ? Math.max(1, start[at]) : c[at] + 1;
		for (int i = at + 1; i < 9; i++) c[i] = 0;
		String t = level.kid("w:lvlText") == null ? "" : level.kid("w:lvlText").get("w:val");
		if ("bullet".equals(format[at])) return t;
		for (int i = 0; i <= at; i++) {
			int v = c[i] == 0 ? start[i] : c[i];
			String f = format[i] == null ? "decimal" : format[i];
			String s = f.equals("lowerLetter") ? letters(v).toLowerCase() : f.equals("upperLetter") ? letters(v) : f.equals("lowerRoman") ? roman(v).toLowerCase() : f.equals("upperRoman") ? roman(v)
				: f.equals("decimalZero") ? (v < 10 ? "0" : "") + v : f.startsWith("ordinal") ? v + ".º" : f.equals("none") ? "" : "" + v;
			t = t.replace("%" + (i + 1), s);
		}
		return t;
	}

	double line, exact, least;

	void paragraph(Node p, Node before, Node after, Props tablePara, Props tableRun) throws Exception {
		Props pp = paraProps(p, tablePara), mark = new Props().with(baseRun).with(tableRun);
		String style = styleOf(p);
		for (Node s : chain(style)) mark.add(s.kid("w:rPr"));
		Props base = new Props().with(mark);
		mark.add(p.kid("w:pPr/w:rPr"));
		double oldLine = line, oldExact = exact, oldLeast = least;
		String rule = pp.get("w:spacing", "w:lineRule");
		double v = number(pp.get("w:spacing", "w:line"), 240);
		line = 1; exact = 0; least = 0;
		if (rule.equals("exact")) exact = v / 15;
		else if (rule.equals("atLeast")) least = v / 15;
		else line = v / 240;
		double up = pp.get("w:spacing", "w:beforeAutospacing").matches("1|true") ? 18.67 : number(pp.get("w:spacing", "w:before"), 0) / 15, down = pp.get("w:spacing", "w:afterAutospacing").matches("1|true") ? 18.67 : number(pp.get("w:spacing", "w:after"), 0) / 15;
		if (pp.on("w:contextualSpacing")) {
			if (styleOf(before).equals(style)) up = 0;
			if (styleOf(after).equals(style)) down = 0;
		}
		if (!sum && after != null && after.name().equals("w:p")) {
			Props o = paraProps(after, tablePara);
			double next = o.get("w:spacing", "w:beforeAutospacing").matches("1|true") ? 18.67 : number(o.get("w:spacing", "w:before"), 0) / 15;
			if (o.on("w:contextualSpacing") && styleOf(after).equals(style)) next = 0;
			down = Math.max(0, down - next);
		}
		double left = number(pp.get("w:ind", pp.get("w:ind", "w:start").length() > 0 ? "w:start" : "w:left"), 0) / 15, right = number(pp.get("w:ind", pp.get("w:ind", "w:end").length() > 0 ? "w:end" : "w:right"), 0) / 15;
		double first = pp.get("w:ind", "w:hanging").length() > 0 ? -number(pp.get("w:ind", "w:hanging"), 0) / 15 : number(pp.get("w:ind", "w:firstLine"), 0) / 15;
		String jc = pp.val("w:jc");
		StringBuilder css = new StringBuilder("text-align:" + (jc.equals("center") ? "center" : jc.matches("right|end") ? "right" : jc.matches("both|distribute|thaiDistribute") ? "justify" : "left"));
		css.append(";text-indent:").append(n(first)).append("px;font-size:").append(n(size(mark))).append("px;margin:").append(n(up)).append("px 0 ").append(n(down)).append("px;");
		if (least > 0) css.append("line-height:").append(n(least)).append("px;");
		String shade = shade(pp.nodes.get("w:shd"));
		//Borders stay outside the text
		Node edges = pp.nodes.get("w:pBdr");
		double[] pad = { left, right };
		if (edges != null) {
			boolean joinUp = before != null && before.name().equals("w:p") && same(edges, paraProps(before, tablePara).nodes.get("w:pBdr")), joinDown = after != null && after.name().equals("w:p") && same(edges, paraProps(after, tablePara).nodes.get("w:pBdr"));
			for (String s : new String[] { "top", "bottom", "left", "right" }) {
				Node e = edges.kid("w:" + s);
				if (e == null || e.get("w:val").matches("nil|none") || s.equals("top") && joinUp || s.equals("bottom") && joinDown) continue;
				double space = e.num("w:space", 0) * 96 / 72, thick = thick(e);
				css.append("border-").append(s).append(":").append(border(e)).append(";");
				if (s.equals("left")) { css.append("margin-left:").append(n(left - space - thick)).append("px;"); pad[0] = space; }
				else if (s.equals("right")) { css.append("margin-right:").append(n(right - space - thick)).append("px;"); pad[1] = space; }
				else css.append("padding-").append(s).append(":").append(n(space)).append("px;");
			}
			if (edges.kid("w:left") == null && left != 0) { css.append("margin-left:").append(n(left)).append("px;"); pad[0] = 0; }
			if (edges.kid("w:right") == null && right != 0) { css.append("margin-right:").append(n(right)).append("px;"); pad[1] = 0; }
		} else if (shade != null) {
			css.append("margin-left:").append(n(left)).append("px;margin-right:").append(n(right)).append("px;");
			pad[0] = pad[1] = 0;
		}
		if (pad[0] < 0) { css.append("margin-left:").append(n(pad[0])).append("px;"); pad[0] = 0; }
		if (pad[1] < 0) { css.append("margin-right:").append(n(pad[1])).append("px;"); pad[1] = 0; }
		css.append("padding-left:").append(n(pad[0])).append("px;padding-right:").append(n(pad[1])).append("px;");
		if (shade != null) css.append("background:").append(shade).append(";");
		StringBuilder open = new StringBuilder("<div class=\"p\" data-step=\"" + n(step) + "\"");
		if (!pp.tabs.isEmpty()) {
			open.append(" data-tabs=\"");
			for (java.util.Map.Entry<Double, String> t : pp.tabs.entrySet()) open.append(n(t.getKey() - left + pad[0])).append(",").append(t.getValue()).append(";");
			open.append("\"");
		}
		if (pp.on("w:keepNext")) open.append(" data-keep=\"1\"");
		if (pp.on("w:keepLines")) open.append(" data-whole=\"1\"");
		String start = open + (pp.on("w:pageBreakBefore") ? " data-new=\"1\"" : "") + " style=\"" + css + "\">";
		StringBuilder outside = out;
		out = new StringBuilder();
		cut = open + " style=\"" + css + "text-indent:0;margin-top:0\">";
		written = false;
		Node level = level(pp, style);
		if (level != null && !level.name().isEmpty() && !pp.nodes.get("w:numPr").kid("w:numId").get("w:val").equals("0")) {
			String text = label(pp, level);
			Props r = new Props().with(mark).add(level.kid("w:rPr"));
			r.a.remove("w:u");
			String suff = level.kid("w:suff") == null ? "tab" : level.kid("w:suff").get("w:val");
			if (text.length() > 0) {
				String face = face(r);
				String[] plain = symbol(face, text);
				out.append("<span style=\"display:inline-block;text-indent:0;text-align:left;").append(suff.equals("tab") && first < 0 ? "min-width:" + n(-first) + "px;" : "").append(css(r, plain[0])).append("\">").append(safe(plain[1])).append(suff.equals("space") ? " " : "").append("</span>");
				if (suff.equals("tab") && first >= 0) out.append("<span class=\"tab\">\u200b</span>");
			}
		}
		pieces(p.kids(), base);
		if (!written) out.append("<span style=\"").append(css(mark, face(mark))).append("\">\u200b</span>");
		outside.append(start).append(out).append("</div>");
		out = outside;
		line = oldLine; exact = oldExact; least = oldLeast;
	}

	String cut;
	boolean written;

	boolean same(Node a, Node b) { return b != null && a.e.isEqualNode(b.e); }

	double size(Props r) { return number(r.val("w:sz"), 20) / 2 * 96 / 72; }

	String face(Props r) {
		String t = r.get("w:rFonts", "w:asciiTheme"), f = r.get("w:rFonts", "w:ascii");
		if (t.length() > 0) return t.startsWith("major") ? look.major : look.minor;
		return f.length() > 0 ? f : "Times New Roman";
	}

	String css(Props r, String face) {
		double size = size(r);
		String va = r.val("w:vertAlign");
		boolean small = va.matches("superscript|subscript");
		StringBuilder s = new StringBuilder("font-family:" + family(face).replace("\"", "'") + ";line-height:" + (exact > 0 ? n(exact) + "px" : "calc(var(--f" + pack.font(face) + ")*" + n(line) + ")") + ";font-size:" + n(small ? size * 0.65 : size) + "px;");
		String c = r.val("w:color");
		s.append("color:#").append(c.matches("[0-9A-Fa-f]{6}") ? c : "000000").append(";");
		if (r.on("w:b")) s.append("font-weight:bold;");
		if (r.on("w:i")) s.append("font-style:italic;");
		String u = r.val("w:u"), deco = (u.length() > 0 && !u.equals("none") ? "underline " : "") + (r.on("w:strike") || r.on("w:dstrike") ? "line-through" : "");
		if (deco.length() > 0) s.append("text-decoration:").append(deco.trim()).append(u.equals("double") ? " double" : u.matches("dotted.*") ? " dotted" : u.matches("dash.*|dot.*") ? " dashed" : u.matches("wav.*") ? " wavy" : "").append(";");
		if (r.on("w:caps")) s.append("text-transform:uppercase;");
		else if (r.on("w:smallCaps")) s.append("font-variant-caps:small-caps;");
		double space = number(r.get("w:spacing", "w:val"), 0) / 15, up = number(r.val("w:position"), 0) / 2 * 96 / 72 + (va.equals("superscript") ? size * 0.35 : va.equals("subscript") ? -size * 0.14 : 0);
		if (space != 0) s.append("letter-spacing:").append(n(space)).append("px;");
		if (up != 0) s.append("position:relative;top:").append(n(-up)).append("px;");
		String mark = r.val("w:highlight"), shade = shade(r.nodes.get("w:shd"));
		if (mark.length() > 0 && !mark.equals("none")) shade = "#" + lit(mark);
		if (shade != null) s.append("background:").append(shade).append(";");
		return s.toString();
	}

	static String lit(String v) {
		String[] all = "yellow FFFF00 green 00FF00 cyan 00FFFF magenta FF00FF blue 0000FF red FF0000 darkBlue 000080 darkCyan 008080 darkGreen 008000 darkMagenta 800080 darkRed 800000 darkYellow 808000 darkGray 808080 lightGray C0C0C0 white FFFFFF".split(" ");
		for (int i = 0; i < all.length; i += 2) if (all[i].equals(v)) return all[i + 1];
		return "000000";
	}

	static String shade(Node s) {
		if (s == null) return null;
		String fill = s.get("w:fill"), v = s.get("w:val"), c = s.get("w:color");
		boolean has = fill.matches("[0-9A-Fa-f]{6}");
		if (v.equals("solid")) return "#" + (c.matches("[0-9A-Fa-f]{6}") ? c : "000000");
		if (v.matches("pct\\d+")) {
			double k = Integer.parseInt(v.substring(3)) / 100.0;
			double[] a = Look.parse(has ? fill : "FFFFFF"), b = Look.parse(c.matches("[0-9A-Fa-f]{6}") ? c : "000000");
			for (int i = 0; i < 3; i++) a[i] = a[i] * (1 - k) + b[i] * k;
			return "#" + Look.hex(a);
		}
		return has ? "#" + fill : null;
	}

	//Width of a border: the double ones have two lines and a space
	static double thick(Node e) {
		String v = e.get("w:val");
		if (v.matches("nil|none")) return 0;
		double t = Math.max(2, e.num("w:sz", 4)) / 8 * 96 / 72;
		if (v.matches("double|triple|double.*|.*Gap.*|thin.*|thick(Thin|ThinThick).*") && !v.startsWith("dash")) t = Math.max(3, t * 3);
		else if (!v.matches("single|thick|dotted|dash.*|dot.*|wave|inset|outset|threeD.*")) t = e.num("w:sz", 12) * 96 / 72;
		return t;
	}

	static String border(Node e) {
		String v = e.get("w:val"), c = e.get("w:color");
		if (v.matches("nil|none|")) return "none";
		return n(thick(e)) + "px " + (v.startsWith("dash") || v.startsWith("dotDash") || v.startsWith("dotDotDash") ? "dashed" : v.equals("dotted") ? "dotted" : thick(e) >= 3 && v.matches("double.*|triple|.*Gap|thin.*") ? "double" : "solid") + " #" + (c.matches("[0-9A-Fa-f]{6}") ? c : "000000");
	}

	void pieces(java.util.List<Node> kids, Props base) throws Exception {
		for (Node k : kids) {
			String name = k.name();
			if (name.equals("w:r")) run(k, base);
			else if (name.matches("w:(hyperlink|ins|smartTag|moveTo|customXml|dir|bdo)")) pieces(k.kids(), base);
			else if (name.equals("w:sdt") && k.kid("w:sdtContent") != null) pieces(k.kid("w:sdtContent").kids(), base);
			else if (name.equals("w:fldSimple")) {
				String f = field(k.get("w:instr"));
				if (f == null) pieces(k.kids(), base);
				else {
					Node r = k.deep("w:r");
					Props p = new Props().with(base).add(r == null ? null : r.kid("w:rPr"));
					out.append("<span class=\"").append(f).append("\" style=\"").append(css(p, face(p))).append("\">1</span>");
					written = true;
				}
			} else if (name.matches("m:oMath(Para)?")) {
				out.append("<span style=\"").append(css(base, "Cambria Math")).append("\">").append(safe(k.text())).append("</span>");
				written = true;
			}
		}
	}

	static String field(String s) {
		String f = s.trim().split("\\s+")[0].toUpperCase();
		return f.equals("PAGE") ? "pg" : f.matches("NUMPAGES|SECTIONPAGES") ? "np" : null;
	}

	void run(Node r, Props base) throws Exception {
		Props p = new Props().with(base);
		Node own = r.kid("w:rPr");
		if (own != null && own.kid("w:rStyle") != null) for (Node s : chain(own.kid("w:rStyle").get("w:val"))) p.add(s.kid("w:rPr"));
		p.add(own);
		if (p.on("w:vanish")) return;
		String face = face(p), css = css(p, face);
		for (Node k : r.kids()) {
			String name = k.name(), text = null;
			if (name.equals("w:fldChar")) {
				String t = k.get("w:fldCharType");
				if (t.equals("begin")) fields.push("");
				else if (!fields.isEmpty() && t.equals("separate")) {
					String f = field(fields.peek());
					if (f != null && skipping == 0) {
						out.append("<span class=\"").append(f).append("\" style=\"").append(css).append("\">1</span>");
						written = true;
						skipping = fields.size();
					}
				} else if (!fields.isEmpty() && t.equals("end")) {
					String f = field(fields.peek());
					if (f != null && skipping == 0) out.append("<span class=\"").append(f).append("\" style=\"").append(css).append("\">1</span>");
					if (skipping == fields.size()) skipping = 0;
					fields.pop();
				}
				continue;
			}
			if (name.equals("w:instrText")) { if (!fields.isEmpty()) fields.push(fields.pop() + k.text()); continue; }
			if (skipping > 0) continue;
			if (name.equals("w:t")) text = safe(symbol(face, k.get("xml:space").equals("preserve") ? k.text() : k.text().trim())[1]);
			else if (name.equals("w:tab")) text = "<span class=\"tab\">\u200b</span>";
			else if (name.equals("w:ptab")) text = "<span class=\"tab\">\u200b</span>";
			else if (name.equals("w:noBreakHyphen")) text = "\u2011";
			else if (name.equals("w:softHyphen")) text = "\u00ad";
			else if (name.equals("w:cr")) text = "<br>";
			else if (name.equals("w:sym")) {
				int c = 0x2022;
				try { c = Integer.parseInt(k.get("w:char"), 16); } catch (NumberFormatException e) { }
				String[] s = symbol(k.get("w:font"), "" + (char) c);
				if (c >= 0xF000 && s[1].charAt(0) >= 0xF000) s[1] = "" + (char) (c - 0xF000);
				text = "<span style=\"font-family:" + family(s[0]) + "\">" + safe(s[1]) + "</span>";
			} else if (name.equals("w:br")) {
				if (k.get("w:type").equals("page")) {
					if (!written) out.append("<span style=\"").append(css).append("\">\u200b</span>");
					out.append("</div><div class=\"pb\"></div>").append(cut);
					written = false;
					continue;
				}
				text = "<br>";
			} else if (name.equals("w:drawing")) {
				for (Node d : k.all("wp:inline", "wp:anchor")) drawing(d);
				continue;
			} else if (name.matches("w:(pict|object)")) { old(k); continue; }
			if (text == null) continue;
			out.append("<span style=\"").append(css).append("\">").append(text).append("</span>");
			written = true;
		}
	}

	void drawing(Node d) throws Exception {
		Node ext = d.kid("wp:extent"), data = d.kid("a:graphic/a:graphicData");
		if (ext == null || data == null) return;
		double w = px(ext.num("cx", 0)), h = px(ext.num("cy", 0));
		boolean anchor = d.name().equals("wp:anchor");
		StringBuilder more = new StringBuilder(), outside = out;
		if (anchor) {
			String wrap = "none";
			for (Node k : d.kids()) if (k.name().startsWith("wp:wrap")) wrap = k.name().substring(7);
			more.append(" data-h=\"").append(position(d.kid("wp:positionH"), "column")).append("\" data-v=\"").append(position(d.kid("wp:positionV"), "paragraph")).append("\" data-back=\"").append(yes(d.get("behindDoc", "0")) ? 1 : "").append("\" data-wrap=\"").append(wrap)
				.append("\" data-gap=\"").append(n(px(d.num("distT", 0)))).append(",").append(n(px(d.num("distR", 0)))).append(",").append(n(px(d.num("distB", 0)))).append(",").append(n(px(d.num("distL", 0)))).append("\"");
		}
		outside.append("<div class=\"").append(anchor ? "an" : "in").append("\"").append(more).append(" style=\"width:").append(n(w)).append("px;height:").append(n(h)).append("px\">");
		boolean was = written;
		for (Node k : data.kids()) object(k, 0, 0, 1, 1, w, h, true);
		written = was || !anchor;
		out.append("</div>");
	}

	static String position(Node p, String other) {
		if (p == null) return other + ",0";
		Node a = p.kid("wp:align"), o = p.kid("wp:posOffset");
		return p.get("relativeFrom", other) + "," + (a != null ? a.text().trim() : o != null ? n(px(number(o.text().trim(), 0))) : "0");
	}

	//Picture, shape or group. Whole: fills the space of the drawing.
	void object(Node k, double x, double y, double kx, double ky, double w, double h, boolean whole) throws Exception {
		String name = k.name();
		boolean group = name.matches("wpg:(wgp|grpSp)");
		if (!group && !name.matches("pic:pic|wps:wsp")) return;
		Node pr = k.kid(group ? "wpg:grpSpPr" : name.equals("pic:pic") ? "pic:spPr" : "wps:spPr"), m = pr == null ? null : pr.kid("a:xfrm");
		double left = 0, top = 0;
		if (!whole && m != null && m.kid("a:ext") != null) {
			w = px(m.kid("a:ext").num("cx", 0)) * kx;
			h = px(m.kid("a:ext").num("cy", 0)) * ky;
			left = x + px(m.kid("a:off").num("x", 0)) * kx;
			top = y + px(m.kid("a:off").num("y", 0)) * ky;
		} else if (m != null && m.kid("a:ext") != null && Math.abs(m.num("rot", 0) % 10800000) > 2700000 && Math.abs(m.num("rot", 0) % 10800000) < 8100000) {
			//Word gives the space already turned
			left = (w - h) / 2; top = (h - w) / 2;
			double t = w; w = h; h = t;
		}
		out.append("<div class=\"b\" style=\"").append(place(left, top, w, h, m)).append("\">");
		if (group) {
			double cw = m == null || m.kid("a:chExt") == null ? 0 : px(m.kid("a:chExt").num("cx", 0)), ch = m == null || m.kid("a:chExt") == null ? 0 : px(m.kid("a:chExt").num("cy", 0)), sx = cw == 0 ? 1 : w / cw, sy = ch == 0 ? 1 : h / ch;
			double ox = m == null || m.kid("a:chOff") == null ? 0 : -px(m.kid("a:chOff").num("x", 0)) * sx, oy = m == null || m.kid("a:chOff") == null ? 0 : -px(m.kid("a:chOff").num("y", 0)) * sy;
			for (Node c : k.kids()) object(c, ox, oy, sx, sy, 0, 0, false);
		} else {
			out.append(mirrored(shape(pr, k.kid("wps:style"), k.kid("pic:blipFill"), look, path, w, h), m));
			Node t = k.kid("wps:txbx/w:txbxContent"), b = k.kid("wps:bodyPr");
			if (t != null) box(t, w, h, b == null ? "" : b.get("anchor"), px(b == null ? 91440 : b.num("lIns", 91440)), px(b == null ? 45720 : b.num("tIns", 45720)), px(b == null ? 91440 : b.num("rIns", 91440)), px(b == null ? 45720 : b.num("bIns", 45720)), b == null ? "" : b.get("vert"));
		}
		out.append("</div>");
	}

	void box(Node text, double w, double h, String anchor, double l, double t, double r, double b, String vert) throws Exception {
		boolean turned = vert.startsWith("vert") && !vert.equals("vert") || vert.equals("vert");
		double iw = turned ? h : w, ih = turned ? w : h;
		String keep = cut;
		out.append("<div class=\"b t\" style=\"justify-content:").append(anchor.equals("ctr") ? "center" : anchor.equals("b") ? "flex-end" : "flex-start").append(";padding:").append(n(t)).append("px ").append(n(r)).append("px ").append(n(b)).append("px ").append(n(l))
			.append("px;left:").append(n((w - iw) / 2)).append("px;top:").append(n((h - ih) / 2)).append("px;width:").append(n(iw)).append("px;height:").append(n(ih)).append("px").append(turned ? ";transform:rotate(" + (vert.equals("vert270") ? -90 : 90) + "deg)" : "").append("\">");
		blocks(text.kids(), null, null);
		out.append("</div>");
		cut = keep;
	}

	//Pictures and text boxes of older versions of Word
	void old(Node k) throws Exception {
		for (Node s : k.kids()) {
			if (!s.name().matches("v:(shape|rect|roundrect|oval|group)")) continue;
			java.util.Map<String, String> css = new java.util.HashMap<String, String>();
			for (String part : s.get("style").split(";")) if (part.indexOf(':') > 0) css.put(part.substring(0, part.indexOf(':')).trim(), part.substring(part.indexOf(':') + 1).trim());
			double w = points(css.get("width")), h = points(css.get("height"));
			if (w <= 0 || h <= 0) continue;
			boolean loose = "absolute".equals(css.get("position"));
			String ha = css.containsKey("mso-position-horizontal") && !css.get("mso-position-horizontal").equals("absolute") ? css.get("mso-position-horizontal") : n(points(css.get("margin-left"))), va = css.containsKey("mso-position-vertical") && !css.get("mso-position-vertical").equals("absolute") ? css.get("mso-position-vertical") : n(points(css.get("margin-top")));
			String hr = css.containsKey("mso-position-horizontal-relative") ? css.get("mso-position-horizontal-relative") : "column", vr = css.containsKey("mso-position-vertical-relative") ? css.get("mso-position-vertical-relative") : "paragraph";
			out.append("<div class=\"").append(loose ? "an" : "in").append("\" data-h=\"").append(hr.equals("text") ? "column" : hr).append(",").append(ha).append("\" data-v=\"").append(vr.equals("text") ? "paragraph" : vr).append(",").append(va).append("\" data-back=\"").append(css.containsKey("z-index") && css.get("z-index").startsWith("-") ? 1 : "")
				.append("\" data-wrap=\"none\" data-gap=\"0,0,0,0\" style=\"width:").append(n(w)).append("px;height:").append(n(h)).append("px;");
			if (!s.name().equals("v:shape") || s.kid("v:textbox") != null) {
				if (!s.get("filled", "t").matches("f|false")) out.append("background:").append(safe(s.get("fillcolor", "#fff").replaceAll("\\s*\\[.*", ""))).append(";");
				if (!s.get("stroked", "t").matches("f|false")) out.append("border:1px solid ").append(safe(s.get("strokecolor", "#000").replaceAll("\\s*\\[.*", ""))).append(";");
			}
			out.append("\">");
			Node i = s.kid("v:imagedata"), t = s.kid("v:textbox/w:txbxContent");
			String src = i == null ? "" : pack.picture(path, i.get("r:id"));
			if (src.length() > 0) out.append("<img src=\"").append(src).append("\" style=\"width:100%;height:100%;display:block\">");
			if (t != null) { boolean was = written; box(t, w, h, "", 9.6, 4.8, 9.6, 4.8, ""); written = was; }
			out.append("</div>");
			if (!loose) written = true;
		}
	}

	static double points(String v) {
		if (v == null) return 0;
		java.util.regex.Matcher m = java.util.regex.Pattern.compile("(-?[\\d.]+)(pt|in|cm|mm|px)?").matcher(v);
		if (!m.find()) return 0;
		String u = m.group(2);
		return Double.parseDouble(m.group(1)) * (u == null || u.equals("px") ? 1 : u.equals("pt") ? 96 / 72.0 : u.equals("in") ? 96 : u.equals("cm") ? 96 / 2.54 : 96 / 25.4);
	}

	void table(Node t) throws Exception {
		Node pr = t.kid("w:tblPr"), lk = pr == null ? null : pr.kid("w:tblLook");
		String id = pr == null || pr.kid("w:tblStyle") == null ? normalTable : pr.kid("w:tblStyle").get("w:val");
		java.util.List<Node> chain = chain(id);
		Props tp = new Props();
		for (Node s : chain) tp.add(s.kid("w:tblPr"));
		tp.add(pr);
		int flags = lk == null ? 0 : (int) Long.parseLong(lk.get("w:val", "0").matches("[0-9A-Fa-f]+") ? lk.get("w:val", "0") : "0", 16);
		boolean head = lk != null && (lk.has("w:firstRow") ? yes(lk.get("w:firstRow")) : (flags & 0x20) != 0), foot = lk != null && (lk.has("w:lastRow") ? yes(lk.get("w:lastRow")) : (flags & 0x40) != 0);
		boolean firstCol = lk != null && (lk.has("w:firstColumn") ? yes(lk.get("w:firstColumn")) : (flags & 0x80) != 0), lastCol = lk != null && (lk.has("w:lastColumn") ? yes(lk.get("w:lastColumn")) : (flags & 0x100) != 0);
		boolean rows = lk == null || !(lk.has("w:noHBand") ? yes(lk.get("w:noHBand")) : (flags & 0x200) != 0), columns = lk == null || !(lk.has("w:noVBand") ? yes(lk.get("w:noVBand")) : (flags & 0x400) != 0);
		java.util.List<Double> grid = new java.util.ArrayList<Double>();
		double total = 0;
		if (t.kid("w:tblGrid") != null) for (Node g : t.kid("w:tblGrid").all("w:gridCol")) { grid.add(g.num("w:w", 0) / 15); total += g.num("w:w", 0) / 15; }
		java.util.List<Node> lines = new java.util.ArrayList<Node>();
		for (Node r : t.kids()) {
			if (r.name().equals("w:tr")) lines.add(r);
			else if (r.name().equals("w:sdt") && r.kid("w:sdtContent") != null) lines.addAll(r.kid("w:sdtContent").all("w:tr"));
		}
		//First, where each cell is: the vertical joins need it
		java.util.List<java.util.List<Object[]>> cells = new java.util.ArrayList<java.util.List<Object[]>>();
		for (Node r : lines) {
			java.util.List<Object[]> l = new java.util.ArrayList<Object[]>();
			int at = r.kid("w:trPr/w:gridBefore") == null ? 0 : (int) r.kid("w:trPr/w:gridBefore").num("w:val", 0);
			if (at > 0) l.add(new Object[] { null, 0, at, 1 });
			java.util.List<Node> tcs = new java.util.ArrayList<Node>();
			for (Node c : r.kids()) {
				if (c.name().equals("w:tc")) tcs.add(c);
				else if (c.name().equals("w:sdt") && c.kid("w:sdtContent") != null) tcs.addAll(c.kid("w:sdtContent").all("w:tc"));
			}
			for (Node c : tcs) {
				int span = c.kid("w:tcPr/w:gridSpan") == null ? 1 : Math.max(1, (int) c.kid("w:tcPr/w:gridSpan").num("w:val", 1));
				Node v = c.kid("w:tcPr/w:vMerge");
				if (v != null && !v.get("w:val").equals("restart")) {
					for (int i = cells.size() - 1; i >= 0; i--) {
						Object[] up = null;
						for (Object[] o : cells.get(i)) if ((Integer) o[1] == at) up = o;
						if (up == null) break;
						if ((Integer) up[3] > 0) { up[3] = (Integer) up[3] + 1; break; }
					}
					l.add(new Object[] { c, at, span, 0 });
				} else l.add(new Object[] { c, at, span, 1 });
				at += span;
			}
			while (grid.size() < at) { grid.add(96.0); total += 96; }
			cells.add(l);
		}
		double[] pad = margins(tp.nodes.get("w:tblCellMar"), new double[] { 0, 7.2, 0, 7.2 });
		String width = n(total) + "px";
		if (tp.get("w:tblW", "w:type").equals("pct")) width = n(number(tp.get("w:tblW", "w:w").replace("%", ""), 5000) / (tp.get("w:tblW", "w:w").endsWith("%") ? 1 : 50)) + "%";
		else if (tp.get("w:tblW", "w:type").equals("dxa") && number(tp.get("w:tblW", "w:w"), 0) > 0) width = n(number(tp.get("w:tblW", "w:w"), 0) / 15) + "px";
		String jc = tp.val("w:jc");
		double shift = number(tp.get("w:tblInd", "w:w"), 0) / 15 - (modern ? 0 : pad[3]);
		out.append("<table style=\"width:").append(width).append(";").append(jc.equals("center") ? "align-self:center" : jc.matches("right|end") ? "align-self:flex-end" : "margin-left:" + n(shift) + "px").append("\"><colgroup>");
		for (double g : grid) out.append("<col style=\"width:").append(n(total == 0 ? 0 : g / total * 100)).append("%\">");
		out.append("</colgroup>");
		boolean heads = true;
		for (int i = 0; i < lines.size(); i++) {
			Node r = lines.get(i), high = r.kid("w:trPr/w:trHeight");
			heads = heads && r.kid("w:trPr/w:tblHeader") != null;
			double min = high == null ? 0 : high.num("w:val", 0) / 15;
			boolean fixed = high != null && high.get("w:hRule").equals("exact");
			out.append("<tr").append(heads ? " data-head=\"1\"" : "").append(min > 0 ? " style=\"height:" + n(min) + "px\"" : "").append(">");
			for (Object[] o : cells.get(i)) {
				Node c = (Node) o[0];
				int at = (Integer) o[1], span = (Integer) o[2], down = (Integer) o[3];
				if (down == 0) continue;
				if (c == null) { out.append("<td colspan=\"").append(span).append("\"></td>"); continue; }
				boolean top = i == 0, bottom = i + down >= lines.size(), left = at == 0, right = at + span >= grid.size();
				//The parts of the table style that apply to this cell, from the weakest to the strongest
				java.util.List<String> parts = new java.util.ArrayList<String>();
				int band = i - (head ? 1 : 0), side = at - (firstCol ? 1 : 0);
				if (columns && side >= 0) parts.add(side % 2 == 0 ? "band1Vert" : "band2Vert");
				if (rows && band >= 0) parts.add(band % 2 == 0 ? "band1Horz" : "band2Horz");
				if (lastCol && right) parts.add("lastCol");
				if (firstCol && left) parts.add("firstCol");
				if (foot && bottom) parts.add("lastRow");
				if (head && top) parts.add("firstRow");
				if (head && top && firstCol && left) parts.add("nwCell");
				if (head && top && lastCol && right) parts.add("neCell");
				Props cp = new Props(), rp = new Props(), para = new Props();
				String[] edges = { side(tp.nodes.get("w:tblBorders"), top ? "top" : "insideH"), side(tp.nodes.get("w:tblBorders"), right ? "right" : "insideV"), side(tp.nodes.get("w:tblBorders"), bottom ? "bottom" : "insideH"), side(tp.nodes.get("w:tblBorders"), left ? "left" : "insideV") };
				for (Node s : chain) {
					rp.add(s.kid("w:rPr"));
					para.add(s.kid("w:pPr"));
					cp.add(s.kid("w:tcPr"));
				}
				for (String want : parts) for (Node s : chain) for (Node x : s.all("w:tblStylePr")) if (x.get("w:type").equals(want)) {
					rp.add(x.kid("w:rPr"));
					para.add(x.kid("w:pPr"));
					cp.add(x.kid("w:tcPr"));
					Node b = x.kid("w:tcPr/w:tcBorders");
					boolean row = want.endsWith("Row") || want.endsWith("Horz"), col = want.endsWith("Col") || want.endsWith("Vert");
					edges[0] = over(edges[0], side(b, row || top ? "top" : "insideH"));
					edges[1] = over(edges[1], side(b, col || right ? "right" : "insideV"));
					edges[2] = over(edges[2], side(b, row || bottom ? "bottom" : "insideH"));
					edges[3] = over(edges[3], side(b, col || left ? "left" : "insideV"));
				}
				Node own = c.kid("w:tcPr"), mine = own == null ? null : own.kid("w:tcBorders");
				cp.add(own);
				String[] names = { "top", "right", "bottom", "left" };
				StringBuilder css = new StringBuilder();
				for (int s = 0; s < 4; s++) {
					edges[s] = over(edges[s], side(mine, names[s]));
					if (edges[s] != null && !edges[s].equals("none")) css.append("border-").append(names[s]).append(":").append(edges[s]).append(";");
				}
				double[] in = margins(cp.nodes.get("w:tcMar"), pad);
				String shade = shade(cp.nodes.get("w:shd")), va = cp.val("w:vAlign"), turn = cp.val("w:textDirection");
				css.append("padding:").append(n(in[0])).append("px ").append(n(in[1])).append("px ").append(n(in[2])).append("px ").append(n(in[3])).append("px;vertical-align:").append(va.equals("center") ? "middle" : va.equals("bottom") ? "bottom" : "top").append(";");
				if (shade != null) css.append("background:").append(shade).append(";");
				if (turn.equals("btLr")) css.append("writing-mode:vertical-rl;transform:rotate(180deg);");
				else if (turn.startsWith("tbRl")) css.append("writing-mode:vertical-rl;");
				out.append("<td colspan=\"").append(span).append("\" rowspan=\"").append(down).append("\" style=\"").append(css).append("\"><div class=\"c\"").append(fixed ? " style=\"max-height:" + n(min) + "px;overflow:hidden\"" : "").append(">");
				blocks(c.kids(), para, rp);
				out.append("</div></td>");
			}
			out.append("</tr>");
		}
		out.append("</table>");
	}

	static double[] margins(Node m, double[] other) {
		double[] r = other.clone();
		String[][] names = { { "w:top" }, { "w:right", "w:end" }, { "w:bottom" }, { "w:left", "w:start" } };
		if (m != null) for (int i = 0; i < 4; i++) if (m.kid(names[i]) != null) r[i] = m.kid(names[i]).num("w:w", 0) / 15;
		return r;
	}

	static String side(Node b, String name) {
		if (b == null) return null;
		Node e = b.kid("w:" + name);
		if (e == null) e = name.equals("left") ? b.kid("w:start") : name.equals("right") ? b.kid("w:end") : null;
		return e == null ? null : border(e);
	}

	static String over(String old, String now) { return now == null ? old : now; }
}

//Breaks the text into pages, with their headers and footers
private static final String PAGES = "document.querySelectorAll('.doc').forEach(function(D){function hf(s,w){for(var n=+s.dataset.n;n>=0;n--){var e=D.querySelector('.hf[data-of=\"'+n+'\"][data-what=\"'+w+'\"]');if(e)return e}return null}\n"
	+ "var pages=[],cur=null,sec=null,own=0;\n"
	+ "function open(){own++;var b=sec.dataset.box.split(',').map(Number),g=document.createElement('div');g.className='page';g.style.cssText='width:'+b[0]+'px;height:'+b[1]+'px;page:s'+sec.dataset.n;D.appendChild(g);"
	+ "var first=own==1&&sec.dataset.first,t=b[2],m=b[4];['h','f'].forEach(function(k){var e=hf(sec,k+(first?'first':'default'));if(!e)return;var d=document.createElement('div');d.className=k;d.innerHTML=e.innerHTML;d.style.cssText='left:'+b[5]+'px;width:'+(b[0]-b[5]-b[3])+'px;'+(k=='h'?'top:'+b[6]:'bottom:'+b[7])+'px';g.appendChild(d);"
	+ "d.querySelectorAll('.p').forEach(tabs);if(k=='h'){if(!b[8])t=Math.max(t,b[6]+d.offsetHeight)}else m=Math.max(m,b[7]+d.offsetHeight);d.box=b});"
	+ "if(sec.dataset.edge){var x=document.createElement('div');x.style.cssText=sec.dataset.edge;g.appendChild(x)}"
	+ "var y=document.createElement('div');y.className='body';y.style.cssText='left:'+b[5]+'px;top:'+t+'px;width:'+(b[0]-b[5]-b[3])+'px;height:'+(b[1]-t-m)+'px;'+(sec.dataset.align=='center'?'justify-content:center':sec.dataset.align=='bottom'?'justify-content:flex-end':'');g.appendChild(y);cur=y;pages.push(g);g.box=b;return y}\n"
	+ "function used(){var l=cur.lastElementChild,f=cur.firstElementChild;return l?l.offsetTop+l.offsetHeight-Math.min(f.offsetTop-parseFloat(getComputedStyle(f).marginTop),0):0}\n"
	+ "function fits(){return used()<=cur.clientHeight+1}\n"
	//The part of a paragraph that does not fit goes to the next page, never leaving a single line behind
	+ "function split(p){if(p.dataset.whole)return null;var end=cur.getBoundingClientRect().top+cur.clientHeight+1,w=document.createTreeWalker(p,4),x,lines=[],spots=[];while(x=w.nextNode()){if(x.parentNode.closest('.an,.in'))continue;for(var i=0;i<x.length;i++){var r=document.createRange();r.setStart(x,i);r.setEnd(x,i+1);"
	+ "var a=r.getClientRects()[0];if(!a||!a.height)continue;var l=lines[lines.length-1];if(l===undefined||a.top>=l-2&&a.bottom>l+a.height*.5){lines.push(a.bottom);spots.push([x,i])}else lines[lines.length-1]=Math.max(l,a.bottom)}}"
	+ "var k=0;while(k<lines.length&&lines[k]<=end)k++;if(lines.length-k<2)k=lines.length-2;if(k<2)return null;var g=document.createRange();g.setStart(spots[k][0],spots[k][1]);g.setEndAfter(p.lastChild);var rest=p.cloneNode(false);rest.appendChild(g.extractContents());rest.style.textIndent='0';rest.style.marginTop='0';rest.style.borderTop='none';p.style.marginBottom='0';p.style.borderBottom='none';"
	+ "if(getComputedStyle(p).textAlign=='justify')p.style.textAlignLast='justify';return rest}\n"
	+ "function rows(t){var end=cur.clientHeight+1-t.offsetTop,r=[].slice.call(t.rows),k=0,h=0;while(k<r.length&&r[k].offsetTop+r[k].offsetHeight<=end)k++;while(h<r.length&&r[h].dataset.head)h++;for(var i=0;i<k;i++)for(var j=0;j<r[i].cells.length;j++)if(i+r[i].cells[j].rowSpan>k&&i>h){k=i}if(k<=h||k>=r.length)return null;"
	+ "var n=t.cloneNode(false),b=document.createElement('tbody');n.appendChild(t.querySelector('colgroup').cloneNode(true));n.appendChild(b);for(i=0;i<h;i++)b.appendChild(r[i].cloneNode(true));for(i=k;i<r.length;i++)b.appendChild(r[i]);return n}\n"
	+ "function put(e){if(e.className=='pb'){open();cur.fresh=1;return}if(e.dataset.new&&cur.lastElementChild)open();cur.appendChild(e);if(e.matches('.p'))tabs(e);e.querySelectorAll('.p').forEach(tabs);floats(e);if(fits())return;"
	+ "var rest=e.tagName=='TABLE'?rows(e):e.matches('.p')?split(e):null;if(rest){open();put(rest);return}if(e.previousElementSibling){var move=[e],b=e.previousElementSibling;while(b&&b.dataset.keep&&b.previousElementSibling){move.unshift(b);b=b.previousElementSibling}open();move.forEach(function(m,i){cur.appendChild(m);if(i==0&&!m.dataset.new)m.style.marginTop='0'});if(!fits()){rest=e.tagName=='TABLE'?rows(e):e.matches('.p')?split(e):null;if(rest){open();put(rest)}}}}\n"
	//Pictures with text beside them, or between the lines
	+ "function floats(e){e.querySelectorAll('.an').forEach(function(a){if(a.closest('.p')!=e||a.dataset.ok)return;var w=a.dataset.wrap,v=a.dataset.v.split(','),h=a.dataset.h.split(','),g=a.dataset.gap.split(',').map(Number),y=parseFloat(v[1])||0;if(v[0]!='paragraph'&&v[0]!='line'||a.dataset.back)return;"
	+ "if(w=='TopAndBottom'){if(y<e.offsetHeight/2+4){a.dataset.ok=1;e.style.paddingTop=(parseFloat(getComputedStyle(e).paddingTop)+Math.max(0,y)+a.offsetHeight+g[2])+'px'}else e.style.marginBottom=Math.max(parseFloat(getComputedStyle(e).marginBottom),y+a.offsetHeight+g[2]-e.offsetHeight)+'px'}"
	+ "else if(/Square|Tight|Through/.test(w)&&a.offsetWidth<cur.clientWidth*.8){var x=h[1]=='right'||h[1]=='center'?1e6:parseFloat(h[1])||0,r=h[1]=='right'||x+a.offsetWidth/2>cur.clientWidth/2,f=document.createElement('div');a.dataset.ok=1;f.style.cssText='float:'+(r?'right':'left')+';width:'+(a.offsetWidth+(r?g[3]:g[1]))+'px;height:'+Math.max(0,y+a.offsetHeight+g[2])+'px';e.insertBefore(f,e.firstChild)}})}\n"
	+ "function where(v,rel,b,vert,w,at,g,c){var s=vert?b[1]:b[0],a=vert?b[2]:b[5],z=vert?b[4]:b[3],o=0,l=s;if(/^(margin|column|character)$/.test(rel)&&!(vert&&rel!='margin')){o=a;l=s-a-z}else if(rel=='leftMargin'||rel=='topMargin'||rel=='insideMargin'&&!vert){l=a}else if(rel=='rightMargin'||rel=='bottomMargin'){o=s-z;l=z}else if(rel!='page'){o=at;l=0}"
	+ "if(v=='left'||v=='top'||v=='inside')return o;if(v=='center')return o+(l-w)/2;if(v=='right'||v=='bottom'||v=='outside')return o+l-w;return o+(parseFloat(v)||0)}\n"
	+ "function anchors(g){var q=g.getBoundingClientRect();[].slice.call(g.querySelectorAll('.an')).forEach(function(a){if(a.parentNode.closest('.an,.in'))return;var p=a.closest('.p'),r=p.getBoundingClientRect(),c=p.closest('td'),h=a.dataset.h.split(','),v=a.dataset.v.split(','),b=g.box,"
	+ "x=where(h[1],h[0],b,false,a.offsetWidth,r.left-q.left),y=where(v[1],v[0],b,true,a.offsetHeight,r.top-q.top);if(c&&!/page|margin/i.test(h[0])){var k=c.getBoundingClientRect();x=h[1]=='center'?k.left-q.left+(k.width-a.offsetWidth)/2:h[1]=='right'?k.right-q.left-a.offsetWidth:r.left-q.left+(parseFloat(h[1])||0)}"
	+ "a.style.left=x+'px';a.style.top=y+'px';a.style.zIndex=a.dataset.back?-1:1;a.at=[x,y]});[].slice.call(g.querySelectorAll('.an')).forEach(function(a){if(a.at)g.appendChild(a)})}\n"
	+ "D.querySelectorAll('.sec').forEach(function(s,i){var old=sec;sec=s;own=0;var same=old&&old.dataset.box.split(',').slice(0,2)+''==s.dataset.box.split(',').slice(0,2)+'';if(!cur||s.dataset.kind!='continuous'||!same)open();else own=1;var k=[].slice.call(s.children);"
	+ "if(s.dataset.cols){var c=s.dataset.cols.split(','),d=document.createElement('div');d.style.cssText='column-count:'+c[0]+';column-gap:'+c[1]+'px';k.forEach(function(e){d.appendChild(e)});k=[d]}k.forEach(put)});\n"
	+ "var end=pages[pages.length-1];if(pages.length>1&&!cur.fresh&&!cur.textContent.replace(/[\\u200b\\s]/g,'')&&!cur.querySelector('svg,img,table')){end.remove();pages.pop()}\n"
	+ "pages.forEach(function(g,i){g.querySelectorAll('.pg').forEach(function(e){e.textContent=i+1});g.querySelectorAll('.np').forEach(function(e){e.textContent=pages.length});anchors(g)});D.querySelectorAll('.sec,.hf').forEach(function(e){e.remove()})});\n";

//Writes the pages of PowerPoint or Word files, one after the other, as HTML, which Edge or Chrome turns into PDF or into a picture.
//The title of the page says how many pages each file has. Returns the size of the first page in pixels.
public static int[] write(java.util.List<String> from, String to) throws Exception {
	Shared all = new Shared();
	StringBuilder body = new StringBuilder();
	String css = "";
	boolean word = false;
	for (String f : from) {
		Pack p = new Pack(new java.io.File(f), all);
		body.append("<div class=\"doc\">");
		if (p.files.containsKey("ppt/presentation.xml")) {
			Slides s = new Slides(p);
			css = s.draw();
			body.append(s.out);
		} else {
			Pages s = new Pages(p);
			css += s.draw();
			body.append(s.out);
			word = true;
		}
		body.append("</div>");
	}
	String html = "<!DOCTYPE html><html><head><meta charset=\"utf-8\"><title>-</title><style>" + fontCss + CSS + (word ? Pages.CSS : "") + css + "</style></head><body>" + body + "<script>" + (fontCss.length() > 0 ? "Promise.all(Array.from(document.fonts).map(function(f){return f.load().catch(function(){})})).then(function(){" : "") + script(all)
		+ (word ? PAGES : "document.querySelectorAll('p').forEach(tabs);document.querySelectorAll('.fit').forEach(fit);")
		+ "var g=document.querySelectorAll('.page');if(g.length)g[g.length-1].style.breakAfter='auto';document.title=[].map.call(document.querySelectorAll('.doc'),function(d){return d.querySelectorAll('.page').length}).join(' ');" + (fontCss.length() > 0 ? "})" : "") + "</script></body></html>";
	java.nio.file.Files.write(java.nio.file.Paths.get(to), html.getBytes("UTF-8"));
	java.util.regex.Matcher m = java.util.regex.Pattern.compile("@page[^{]*\\{size:([\\d.]+)px ([\\d.]+)px").matcher(css);
	return m.find() ? new int[] { (int) Math.round(Double.parseDouble(m.group(1))), (int) Math.round(Double.parseDouble(m.group(2))) } : new int[] { 794, 1123 };
}
#End If
