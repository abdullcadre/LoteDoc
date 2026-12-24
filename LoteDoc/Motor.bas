B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Motor de geração: lê o Excel e preenche os marcadores em PPTX, DOCX e HTML.
'O trabalho pesado está em Java, igual no PC e no Android.
Sub Class_Globals
	Private nativo As JavaObject
End Sub

Public Sub Initialize
	nativo = Me
End Sub

'Lista de linhas; cada linha é um Array As String. A primeira tem os títulos.
Public Sub LerExcel (Caminho As String) As List
	Dim linhas As List = nativo.RunMethod("lerExcel", Array(Caminho))
	Return linhas
End Sub

Public Sub LerMarcadores (Caminho As String, Formato As String) As List
	Dim nomes As List = nativo.RunMethod("marcadores", Array(Caminho, Formato))
	Return nomes
End Sub

'Chamar uma vez antes de Preencher.
Public Sub CarregarModelo (Caminho As String, Formato As String)
	nativo.RunMethod("carregarModelo", Array(Caminho, Formato))
End Sub

Public Sub Preencher (Valores As Map, Destino As String)
	nativo.RunMethod("preencher", Array(Valores, Destino))
End Sub

'"Carga horária" passa a "carga_horaria".
Public Sub Normalizar (Texto As String) As String
	Return nativo.RunMethod("normalizar", Array(Texto))
End Sub

Public Sub NomeSeguro (Texto As String) As String
	Return nativo.RunMethod("nomeSeguro", Array(Texto))
End Sub

Public Sub ParaJson (Valores As Map) As String
	Return nativo.RunMethod("paraJson", Array(Valores))
End Sub

'Por exemplo: 24 de Dezembro de 2026
Public Sub DataPorExtenso (Quando As Long) As String
	Return nativo.RunMethod("dataPorExtenso", Array(Quando))
End Sub

#If Java
//---- Ficheiros ZIP (DOCX, PPTX e XLSX são ZIP com XML dentro)
private static byte[] lerTudo(java.io.InputStream in) throws java.io.IOException {
	java.io.ByteArrayOutputStream o = new java.io.ByteArrayOutputStream();
	byte[] b = new byte[16384];
	int n;
	while ((n = in.read(b)) > 0) o.write(b, 0, n);
	return o.toByteArray();
}

private static java.util.LinkedHashMap<String, byte[]> abrirZip(String caminho) throws java.io.IOException {
	java.util.LinkedHashMap<String, byte[]> m = new java.util.LinkedHashMap<String, byte[]>();
	java.util.zip.ZipInputStream z = new java.util.zip.ZipInputStream(new java.io.BufferedInputStream(new java.io.FileInputStream(caminho)));
	try {
		java.util.zip.ZipEntry e;
		while ((e = z.getNextEntry()) != null) {
			if (!e.isDirectory()) m.put(e.getName(), lerTudo(z));
		}
	} finally {
		z.close();
	}
	if (m.isEmpty()) throw new java.io.IOException("O ficheiro está danificado ou protegido com palavra-passe.");
	return m;
}

private static boolean temTexto(String nome, String formato) {
	if (formato.equals("DOCX")) return nome.matches("word/(document|header\\d*|footer\\d*|footnotes|endnotes)\\.xml");
	return nome.matches("ppt/slides/slide\\d+\\.xml");
}

//---- Marcadores
private static final java.util.regex.Pattern MARCA = java.util.regex.Pattern.compile("\\{\\{\\s*([^{}]{1,60}?)\\s*\\}\\}");
private static final java.util.regex.Pattern PECA = java.util.regex.Pattern.compile("</?(?:w|a):p[ >/]|<(w|a):t(?: [^>]*)?>([^<]*)</\\1:t>");

//"Carga horária" e "carga_horaria" passam a ser o mesmo nome
public static String normalizar(String s) {
	s = java.text.Normalizer.normalize(s.trim(), java.text.Normalizer.Form.NFD).replaceAll("\\p{M}+", "");
	return s.toLowerCase(java.util.Locale.ROOT).replaceAll("[^a-z0-9]+", "_").replaceAll("^_+|_+$", "");
}

private static String semEntidades(String s) {
	return s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&apos;", "'").replace("&#160;", "\u00a0").replace("&amp;", "&");
}

private static String comEntidades(String s) {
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

//O Office parte muitas vezes {{nome}} em vários pedaços. Aqui juntam-se os textos de cada
//parágrafo, trocam-se os marcadores e o valor fica no pedaço onde o marcador começa,
//para manter a formatação. Com valores = null, só recolhe os nomes.
private static String tratarXml(String xml, java.util.Map<String, String> valores, java.util.Set<String> nomes) {
	java.util.List<int[]> pos = new java.util.ArrayList<int[]>();
	java.util.List<String> textos = new java.util.ArrayList<String>();
	java.util.Map<Integer, String> novos = new java.util.TreeMap<Integer, String>();
	java.util.List<int[]> todos = new java.util.ArrayList<int[]>();
	java.util.regex.Matcher m = PECA.matcher(xml);
	while (m.find()) {
		if (m.group(1) == null) {
			tratarParagrafo(textos, todos.size() - textos.size(), valores, nomes, novos);
			textos.clear();
		} else {
			todos.add(new int[] { m.start(), m.end(), m.start(2), m.end(2) });
			textos.add(semEntidades(m.group(2)));
		}
	}
	tratarParagrafo(textos, todos.size() - textos.size(), valores, nomes, novos);
	if (valores == null || novos.isEmpty()) return xml;
	StringBuilder r = new StringBuilder(xml.length() + 256);
	int ultimo = 0;
	for (java.util.Map.Entry<Integer, String> n : novos.entrySet()) {
		int[] p = todos.get(n.getKey());
		boolean word = xml.charAt(p[0] + 1) == 'w';
		String t = comEntidades(n.getValue());
		r.append(xml, ultimo, p[0]);
		if (word) {
			t = t.replace("\n", "</w:t><w:br/><w:t xml:space=\"preserve\">");
			r.append("<w:t xml:space=\"preserve\">").append(t).append("</w:t>");
		} else {
			r.append("<a:t>").append(t.replace("\n", " ")).append("</a:t>");
		}
		ultimo = p[1];
	}
	return r.append(xml, ultimo, xml.length()).toString();
}

private static void tratarParagrafo(java.util.List<String> textos, int base, java.util.Map<String, String> valores,
		java.util.Set<String> nomes, java.util.Map<Integer, String> novos) {
	if (textos.isEmpty()) return;
	StringBuilder junto = new StringBuilder();
	int[] inicio = new int[textos.size() + 1];
	for (int i = 0; i < textos.size(); i++) {
		inicio[i] = junto.length();
		junto.append(textos.get(i));
	}
	inicio[textos.size()] = junto.length();
	java.util.regex.Matcher m = MARCA.matcher(junto);
	StringBuilder[] saida = null;
	int feito = 0;
	while (m.find()) {
		String nome = normalizar(m.group(1));
		if (nome.length() == 0) continue;
		if (valores == null) { nomes.add(nome); continue; }
		String valor = valores.get(nome);
		if (valor == null) continue;
		if (saida == null) {
			saida = new StringBuilder[textos.size()];
			for (int i = 0; i < saida.length; i++) saida[i] = new StringBuilder();
		}
		copiar(junto, inicio, saida, feito, m.start());
		saida[pedaco(inicio, m.start())].append(valor);
		feito = m.end();
	}
	if (saida == null) return;
	copiar(junto, inicio, saida, feito, junto.length());
	for (int i = 0; i < saida.length; i++) {
		if (!saida[i].toString().equals(textos.get(i))) novos.put(base + i, saida[i].toString());
	}
}

private static int pedaco(int[] inicio, int p) {
	for (int i = 0; i < inicio.length - 1; i++) if (p < inicio[i + 1]) return i;
	return inicio.length - 2;
}

private static void copiar(CharSequence junto, int[] inicio, StringBuilder[] saida, int de, int ate) {
	for (int p = de; p < ate; p++) saida[pedaco(inicio, p)].append(junto.charAt(p));
}

private static String lerHtml(String caminho) throws java.io.IOException {
	java.io.InputStream in = new java.io.FileInputStream(caminho);
	byte[] b;
	try { b = lerTudo(in); } finally { in.close(); }
	String s;
	try {
		s = java.nio.charset.Charset.forName("UTF-8").newDecoder().decode(java.nio.ByteBuffer.wrap(b)).toString();
	} catch (java.nio.charset.CharacterCodingException e) {
		s = new String(b, "windows-1252").replaceAll("(?i)charset=(\"?)(windows-1252|iso-8859-1)", "charset=$1utf-8");
	}
	return s.startsWith("\ufeff") ? s.substring(1) : s;
}

//Nomes dos marcadores do modelo, sem repetições e pela ordem em que aparecem.
public java.util.List<Object> marcadores(String caminho, String formato) throws Exception {
	java.util.LinkedHashSet<String> nomes = new java.util.LinkedHashSet<String>();
	if (formato.equals("HTML")) {
		java.util.regex.Matcher m = MARCA.matcher(semEntidades(lerHtml(caminho)));
		while (m.find()) { String n = normalizar(m.group(1)); if (n.length() > 0) nomes.add(n); }
	} else {
		for (java.util.Map.Entry<String, byte[]> e : abrirZip(caminho).entrySet()) {
			if (temTexto(e.getKey(), formato)) tratarXml(new String(e.getValue(), "UTF-8"), null, nomes);
		}
	}
	return new java.util.ArrayList<Object>(nomes);
}

//O modelo fica em memória, para não se ler do disco uma vez por pessoa.
private java.util.LinkedHashMap<String, byte[]> modeloZip;
private String modeloHtml, modeloFormato;

public void carregarModelo(String caminho, String formato) throws Exception {
	modeloFormato = formato;
	modeloZip = null;
	modeloHtml = null;
	if (formato.equals("HTML")) {
		//Um modelo não precisa de scripts; retirá-los evita surpresas com ficheiros de terceiros
		modeloHtml = lerHtml(caminho).replaceAll("(?is)<script\\b.*?</script\\s*>", "").replaceAll("(?i)\\son[a-z]+\\s*=\\s*(\"[^\"]*\"|'[^']*')", "");
	} else {
		modeloZip = abrirZip(caminho);
	}
}

public void preencher(java.util.Map<Object, Object> dados, String destino) throws Exception {
	java.util.Map<String, String> valores = new java.util.HashMap<String, String>();
	for (java.util.Map.Entry<Object, Object> e : dados.entrySet())
		valores.put(String.valueOf(e.getKey()), e.getValue() == null ? "" : String.valueOf(e.getValue()).replace("\r\n", "\n").replace('\r', '\n'));
	java.io.OutputStream f = new java.io.BufferedOutputStream(new java.io.FileOutputStream(destino));
	try {
		if (modeloHtml != null) {
			java.util.regex.Matcher m = MARCA.matcher(modeloHtml);
			StringBuilder r = new StringBuilder();
			int ultimo = 0;
			while (m.find()) {
				String v = valores.get(normalizar(m.group(1)));
				if (v == null) continue;
				r.append(modeloHtml, ultimo, m.start()).append(comEntidades(v).replace("\"", "&quot;").replace("\n", "<br>"));
				ultimo = m.end();
			}
			f.write(r.append(modeloHtml, ultimo, modeloHtml.length()).toString().getBytes("UTF-8"));
		} else {
			java.util.zip.ZipOutputStream z = new java.util.zip.ZipOutputStream(f);
			for (java.util.Map.Entry<String, byte[]> e : modeloZip.entrySet()) {
				z.putNextEntry(new java.util.zip.ZipEntry(e.getKey()));
				byte[] b = e.getValue();
				if (temTexto(e.getKey(), modeloFormato)) b = tratarXml(new String(b, "UTF-8"), valores, null).getBytes("UTF-8");
				z.write(b);
				z.closeEntry();
			}
			z.finish();
		}
	} finally {
		f.close();
	}
}

//---- Excel
private static org.w3c.dom.Element raizXml(byte[] b) throws Exception {
	javax.xml.parsers.DocumentBuilderFactory f = javax.xml.parsers.DocumentBuilderFactory.newInstance();
	f.setNamespaceAware(false);
	javax.xml.parsers.DocumentBuilder d = f.newDocumentBuilder();
	//Não ir buscar nada fora do ficheiro
	d.setEntityResolver(new org.xml.sax.EntityResolver() {
		public org.xml.sax.InputSource resolveEntity(String a, String s) { return new org.xml.sax.InputSource(new java.io.StringReader("")); }
	});
	return d.parse(new java.io.ByteArrayInputStream(b)).getDocumentElement();
}

private static java.util.List<org.w3c.dom.Element> filhos(org.w3c.dom.Node pai, String nome) {
	java.util.List<org.w3c.dom.Element> l = new java.util.ArrayList<org.w3c.dom.Element>();
	for (org.w3c.dom.Node n = pai.getFirstChild(); n != null; n = n.getNextSibling()) {
		if (n.getNodeType() != 1) continue;
		String t = n.getNodeName();
		if (t.substring(t.indexOf(':') + 1).equals(nome)) l.add((org.w3c.dom.Element) n);
	}
	return l;
}

private static org.w3c.dom.Element filho(org.w3c.dom.Node pai, String nome) {
	java.util.List<org.w3c.dom.Element> l = filhos(pai, nome);
	return l.isEmpty() ? null : l.get(0);
}

private static String textoRico(org.w3c.dom.Element si) {
	StringBuilder b = new StringBuilder();
	for (org.w3c.dom.Element t : filhos(si, "t")) b.append(t.getTextContent());
	for (org.w3c.dom.Element r : filhos(si, "r")) for (org.w3c.dom.Element t : filhos(r, "t")) b.append(t.getTextContent());
	return b.toString();
}

private static final String[] MESES = { "Janeiro", "Fevereiro", "Março", "Abril", "Maio", "Junho", "Julho", "Agosto", "Setembro", "Outubro", "Novembro", "Dezembro" };

public static String dataPorExtenso(long quando) {
	java.util.Calendar c = java.util.Calendar.getInstance();
	c.setTimeInMillis(quando);
	return c.get(java.util.Calendar.DAY_OF_MONTH) + " de " + MESES[c.get(java.util.Calendar.MONTH)] + " de " + c.get(java.util.Calendar.YEAR);
}

//0 = número, 1 = data, 2 = hora
private static int tipoFormato(int id, String codigo) {
	if (id >= 14 && id <= 17 || id == 22) return 1;
	if (id >= 18 && id <= 21 || id >= 45 && id <= 47) return 2;
	if (codigo == null) return 0;
	String s = codigo.toLowerCase(java.util.Locale.ROOT).replaceAll("\"[^\"]*\"|\\\\.|\\[[^\\]]*\\]", "");
	if (s.indexOf('d') >= 0 || s.indexOf('y') >= 0 || s.indexOf('a') >= 0 && s.indexOf('m') >= 0 && s.indexOf('h') < 0) return 1;
	return s.indexOf('h') >= 0 || s.indexOf(":ss") >= 0 ? 2 : 0;
}

private static String numero(String v, int tipo, boolean de1904) {
	double d;
	try { d = Double.parseDouble(v); } catch (NumberFormatException e) { return v; }
	if (tipo == 1) {
		java.util.Calendar c = java.util.Calendar.getInstance();
		c.clear();
		if (de1904) c.set(1904, 0, 1); else c.set(1899, 11, 30);
		c.add(java.util.Calendar.DAY_OF_MONTH, (int) Math.floor(d));
		return dataPorExtenso(c.getTimeInMillis());
	}
	if (tipo == 2) {
		int min = (int) Math.round((d - Math.floor(d)) * 1440) % 1440;
		return String.format(java.util.Locale.ROOT, "%02d:%02d", min / 60, min % 60);
	}
	return new java.math.BigDecimal(d).round(new java.math.MathContext(15)).stripTrailingZeros().toPlainString().replace('.', ',');
}

//Primeira folha visível. A primeira linha da lista são os títulos; as linhas vazias ficam de fora.
public java.util.List<Object> lerExcel(String caminho) throws Exception {
	java.util.Map<String, byte[]> z = abrirZip(caminho);
	if (!z.containsKey("xl/workbook.xml")) throw new java.io.IOException("Este ficheiro não é um Excel (.xlsx) válido.");
	org.w3c.dom.Element livro = raizXml(z.get("xl/workbook.xml"));
	org.w3c.dom.Element pr = filho(livro, "workbookPr");
	boolean de1904 = pr != null && (pr.getAttribute("date1904").equals("1") || pr.getAttribute("date1904").equals("true"));
	String rid = null;
	for (org.w3c.dom.Element s : filhos(filho(livro, "sheets"), "sheet")) {
		if (s.getAttribute("state").startsWith("hidden") || s.getAttribute("state").startsWith("very")) continue;
		rid = s.getAttribute("r:id");
		break;
	}
	String folha = null;
	for (org.w3c.dom.Element r : filhos(raizXml(z.get("xl/_rels/workbook.xml.rels")), "Relationship")) {
		if (r.getAttribute("Id").equals(rid)) folha = r.getAttribute("Target");
	}
	if (folha == null) throw new java.io.IOException("O Excel não tem nenhuma folha visível.");
	folha = folha.startsWith("/") ? folha.substring(1) : "xl/" + folha;

	java.util.List<String> textos = new java.util.ArrayList<String>();
	if (z.containsKey("xl/sharedStrings.xml"))
		for (org.w3c.dom.Element si : filhos(raizXml(z.get("xl/sharedStrings.xml")), "si")) textos.add(textoRico(si));

	java.util.List<Integer> tipos = new java.util.ArrayList<Integer>();
	if (z.containsKey("xl/styles.xml")) {
		org.w3c.dom.Element est = raizXml(z.get("xl/styles.xml"));
		java.util.Map<Integer, String> codigos = new java.util.HashMap<Integer, String>();
		org.w3c.dom.Element nf = filho(est, "numFmts");
		if (nf != null) for (org.w3c.dom.Element n : filhos(nf, "numFmt")) codigos.put(Integer.valueOf(n.getAttribute("numFmtId")), n.getAttribute("formatCode"));
		org.w3c.dom.Element xfs = filho(est, "cellXfs");
		if (xfs != null) for (org.w3c.dom.Element x : filhos(xfs, "xf")) {
			int id = x.getAttribute("numFmtId").length() == 0 ? 0 : Integer.parseInt(x.getAttribute("numFmtId"));
			tipos.add(tipoFormato(id, codigos.get(id)));
		}
	}

	java.util.List<java.util.TreeMap<Integer, String>> linhas = new java.util.ArrayList<java.util.TreeMap<Integer, String>>();
	int colunas = 0;
	for (org.w3c.dom.Element row : filhos(filho(raizXml(z.get(folha)), "sheetData"), "row")) {
		java.util.TreeMap<Integer, String> l = new java.util.TreeMap<Integer, String>();
		int col = -1;
		for (org.w3c.dom.Element c : filhos(row, "c")) {
			String ref = c.getAttribute("r");
			if (ref.length() > 0) {
				col = 0;
				for (int i = 0; i < ref.length() && Character.isLetter(ref.charAt(i)); i++) col = col * 26 + (ref.charAt(i) - 'A' + 1);
				col--;
			} else col++;
			String t = c.getAttribute("t"), v = "";
			org.w3c.dom.Element ev = filho(c, "v");
			if (t.equals("inlineStr")) { if (filho(c, "is") != null) v = textoRico(filho(c, "is")); }
			else if (ev != null) {
				v = ev.getTextContent();
				if (t.equals("s")) v = textos.get(Integer.parseInt(v.trim()));
				else if (t.equals("b")) v = v.equals("1") ? "Sim" : "Não";
				else if (t.equals("e")) v = "";
				else if (t.length() == 0 || t.equals("n")) {
					String e = c.getAttribute("s");
					int i = e.length() == 0 ? 0 : Integer.parseInt(e);
					v = numero(v, i < tipos.size() ? tipos.get(i) : 0, de1904);
				}
			}
			v = v.replace('\u00a0', ' ').trim();
			if (v.length() > 0) l.put(col, v);
		}
		if (l.isEmpty()) continue;
		colunas = Math.max(colunas, l.lastKey() + 1);
		linhas.add(l);
	}
	java.util.List<Object> r = new java.util.ArrayList<Object>();
	for (java.util.TreeMap<Integer, String> l : linhas) {
		String[] s = new String[colunas];
		for (int i = 0; i < colunas; i++) s[i] = l.containsKey(i) ? l.get(i) : "";
		r.add(s);
	}
	return r;
}

//---- Outros
public static String paraJson(java.util.Map<Object, Object> m) {
	StringBuilder b = new StringBuilder("{");
	for (java.util.Map.Entry<Object, Object> e : m.entrySet()) {
		if (b.length() > 1) b.append(",");
		aspas(b, String.valueOf(e.getKey()));
		b.append(":");
		aspas(b, String.valueOf(e.getValue()));
	}
	return b.append("}").toString();
}

private static void aspas(StringBuilder b, String s) {
	b.append('"');
	for (int i = 0; i < s.length(); i++) {
		char c = s.charAt(i);
		if (c == '"' || c == '\\') b.append('\\').append(c);
		else if (c < 32) b.append(String.format("\\u%04x", (int) c));
		else b.append(c);
	}
	b.append('"');
}

//Retira o que o Windows não aceita em nomes de ficheiro e limita o tamanho.
public static String nomeSeguro(String s) {
	s = s.replaceAll("[\\\\/:*?\"<>|\\x00-\\x1f]", " ").trim().replaceAll("\\s+", "_");
	if (s.length() > 100) s = s.substring(0, 100);
	return s.replaceAll("[._]+$", "");
}
#End If
