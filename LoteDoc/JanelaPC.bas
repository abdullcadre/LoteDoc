B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Só no PC: janela sem moldura do Windows, com botões próprios, e largar ficheiros.
Sub Class_Globals
	Private mPagina As Object
	Private nativo As JavaObject
End Sub

'A página recebe Arrasto_Estado(True/False) e Arrasto_Ficheiros(caminhos separados por linha).
Public Sub Initialize (Formulario As Form, Pagina As Object)
	mPagina = Pagina
	Formulario.Stylesheets.Add(File.GetUri(File.DirAssets, "lotedoc.css"))
	nativo = Me
	nativo.RunMethod("preparar", Array(Formulario))
End Sub

'Permite mover a janela a partir deste painel. Duplo clique maximiza.
Public Sub TornarArrastavel (Painel As B4XView)
	nativo.RunMethod("tornarArrastavel", Array(Painel))
End Sub

Public Sub Minimizar
	nativo.RunMethod("minimizar", Null)
End Sub

Public Sub AlternarMaximizar
	nativo.RunMethod("alternarMaximizar", Null)
End Sub

Public Sub Fechar
	nativo.RunMethod("fechar", Null)
End Sub

Public Sub EstaMaximizada As Boolean
	Return nativo.RunMethod("estaMaximizada", Null)
End Sub

Private Sub Janela_Arrasto (Dentro As Boolean)
	CallSub2(mPagina, "Arrasto_Estado", Dentro)
End Sub

Private Sub Janela_Largada (Caminhos As String)
	CallSub2(mPagina, "Arrasto_Ficheiros", Caminhos)
End Sub

#If Java
private javafx.stage.Stage palco;
private javafx.scene.shape.Rectangle recorte;
private boolean maximizada;
private double antesX, antesY, antesL, antesA;
private double dx, dy;
private int borda;
private javafx.scene.robot.Robot robo;
private double inicioX, inicioY, inicioL, inicioA, ratoX, ratoY;
private static final double MARGEM = 6, RAIO = 28, MIN_L = 980, MIN_A = 640;

public void preparar(Object formulario) {
	anywheresoftware.b4j.objects.Form f = (anywheresoftware.b4j.objects.Form) formulario;
	palco = f.stage;
	robo = new javafx.scene.robot.Robot();
	final javafx.scene.Scene cena = f.scene;
	cena.setFill(javafx.scene.paint.Color.TRANSPARENT);
	javafx.scene.Parent raiz = cena.getRoot();
	recorte = new javafx.scene.shape.Rectangle();
	recorte.setArcWidth(RAIO);
	recorte.setArcHeight(RAIO);
	recorte.widthProperty().bind(cena.widthProperty());
	recorte.heightProperty().bind(cena.heightProperty());
	raiz.setClip(recorte);
	palco.setMinWidth(MIN_L);
	palco.setMinHeight(MIN_A);
	//Fixar as duas medidas, para depois se poder mudar só uma
	palco.setWidth(palco.getWidth());
	palco.setHeight(palco.getHeight());

	cena.addEventFilter(javafx.scene.input.MouseEvent.MOUSE_MOVED, e -> {
		borda = maximizada ? 0 : qualBorda(e.getSceneX(), e.getSceneY(), cena.getWidth(), cena.getHeight());
		cena.setCursor(cursorDe(borda));
	});
	cena.addEventFilter(javafx.scene.input.MouseEvent.MOUSE_PRESSED, e -> {
		borda = maximizada ? 0 : qualBorda(e.getSceneX(), e.getSceneY(), cena.getWidth(), cena.getHeight());
		if (borda != 0) {
			inicioX = palco.getX(); inicioY = palco.getY(); inicioL = palco.getWidth(); inicioA = palco.getHeight();
			ratoX = e.getScreenX(); ratoY = e.getScreenY();
			e.consume();
		}
	});
	cena.addEventFilter(javafx.scene.input.MouseEvent.MOUSE_DRAGGED, e -> {
		if (borda != 0) {
			//A posição do evento atrasa-se quando a janela muda de sítio; a do rato não
			javafx.geometry.Point2D p = robo.getMousePosition();
			redimensionar(p.getX() - ratoX, p.getY() - ratoY);
			e.consume();
		}
	});

	cena.setOnDragOver(e -> {
		if (e.getDragboard().hasFiles()) e.acceptTransferModes(javafx.scene.input.TransferMode.COPY);
		e.consume();
	});
	cena.setOnDragEntered(e -> {
		if (e.getDragboard().hasFiles()) ba.raiseEventFromUI(this, "janela_arrasto", true);
	});
	cena.setOnDragExited(e -> ba.raiseEventFromUI(this, "janela_arrasto", false));
	cena.setOnDragDropped(e -> {
		StringBuilder sb = new StringBuilder();
		for (java.io.File x : e.getDragboard().getFiles()) {
			if (sb.length() > 0) sb.append("\n");
			sb.append(x.getAbsolutePath());
		}
		e.setDropCompleted(true);
		e.consume();
		ba.raiseEventFromUI(this, "janela_largada", sb.toString());
	});
}

//1 = esquerda, 2 = direita, 4 = cima, 8 = baixo; os cantos somam dois valores
private int qualBorda(double x, double y, double l, double a) {
	int b = 0;
	if (x < MARGEM) b += 1; else if (x > l - MARGEM) b += 2;
	if (y < MARGEM) b += 4; else if (y > a - MARGEM) b += 8;
	return b;
}

private javafx.scene.Cursor cursorDe(int b) {
	switch (b) {
		case 1: return javafx.scene.Cursor.W_RESIZE;
		case 2: return javafx.scene.Cursor.E_RESIZE;
		case 4: return javafx.scene.Cursor.N_RESIZE;
		case 8: return javafx.scene.Cursor.S_RESIZE;
		case 5: return javafx.scene.Cursor.NW_RESIZE;
		case 6: return javafx.scene.Cursor.NE_RESIZE;
		case 9: return javafx.scene.Cursor.SW_RESIZE;
		case 10: return javafx.scene.Cursor.SE_RESIZE;
		default: return javafx.scene.Cursor.DEFAULT;
	}
}

private void redimensionar(double x, double y) {
	if ((borda & 2) != 0) palco.setWidth(Math.max(MIN_L, inicioL + x));
	if ((borda & 8) != 0) palco.setHeight(Math.max(MIN_A, inicioA + y));
	if ((borda & 1) != 0) {
		double l = Math.max(MIN_L, inicioL - x);
		palco.setX(inicioX + inicioL - l);
		palco.setWidth(l);
	}
	if ((borda & 4) != 0) {
		double a = Math.max(MIN_A, inicioA - y);
		palco.setY(inicioY + inicioA - a);
		palco.setHeight(a);
	}
}

public void tornarArrastavel(Object no) {
	final javafx.scene.Node n = (javafx.scene.Node) no;
	n.setPickOnBounds(true);
	n.setOnMousePressed(e -> { dx = e.getSceneX(); dy = e.getSceneY(); });
	n.setOnMouseDragged(e -> {
		if (borda != 0) return;
		if (maximizada) {
			double parte = dx / palco.getWidth();
			alternarMaximizar();
			dx = parte * palco.getWidth();
		}
		palco.setX(e.getScreenX() - dx);
		palco.setY(e.getScreenY() - dy);
	});
	n.setOnMouseReleased(e -> {
		//Largar no topo do ecrã maximiza, como no Windows
		if (borda == 0 && !maximizada && !e.isStillSincePress() && e.getScreenY() <= areaDoEcra().getMinY() + 2) alternarMaximizar();
	});
	n.setOnMouseClicked(e -> {
		if (e.getClickCount() == 2 && e.isStillSincePress()) alternarMaximizar();
	});
}

//Área útil do ecrã onde a janela está, sem a barra de tarefas
private javafx.geometry.Rectangle2D areaDoEcra() {
	java.util.List<javafx.stage.Screen> l = javafx.stage.Screen.getScreensForRectangle(
		palco.getX() + palco.getWidth() / 2, palco.getY() + 20, 1, 1);
	javafx.stage.Screen s = l.isEmpty() ? javafx.stage.Screen.getPrimary() : l.get(0);
	return s.getVisualBounds();
}

public void alternarMaximizar() {
	if (maximizada) {
		maximizada = false;
		palco.setX(antesX); palco.setY(antesY); palco.setWidth(antesL); palco.setHeight(antesA);
	} else {
		antesX = palco.getX(); antesY = palco.getY(); antesL = palco.getWidth(); antesA = palco.getHeight();
		javafx.geometry.Rectangle2D r = areaDoEcra();
		maximizada = true;
		palco.setX(r.getMinX()); palco.setY(r.getMinY()); palco.setWidth(r.getWidth()); palco.setHeight(r.getHeight());
	}
	recorte.setArcWidth(maximizada ? 0 : RAIO);
	recorte.setArcHeight(maximizada ? 0 : RAIO);
}

public boolean estaMaximizada() { return maximizada; }

public void minimizar() { palco.setIconified(true); }

public void fechar() {
	palco.fireEvent(new javafx.stage.WindowEvent(palco, javafx.stage.WindowEvent.WINDOW_CLOSE_REQUEST));
}
#End If
