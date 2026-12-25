B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'PC only: window without the Windows frame, with its own buttons, and file dropping.
Sub Class_Globals
	Private mPage As Object
	Private native As JavaObject
End Sub

'The page receives Drag_State(True/False), Drag_Files(paths, one per line) and Ask_Close(""),
'also when Windows closes the window, as with Alt+F4 or from the taskbar.
Public Sub Initialize (MainForm As Form, Page As Object)
	mPage = Page
	MainForm.Stylesheets.Add(File.GetUri(File.DirAssets, "lotedoc.css"))
	native = Me
	native.RunMethod("setup", Array(MainForm))
	native.RunMethod("setIcons", Array(File.GetUri(File.DirAssets, "lotedoc.png")))
End Sub

'Lets the user move the window from this area. Double click maximizes.
Public Sub MakeDraggable (Host As B4XView)
	native.RunMethod("makeDraggable", Array(Host))
End Sub

'Blurs the views behind a dialog. Views is a list of B4XView.
Public Sub Blur (Views As List, Active As Boolean)
	native.RunMethod("blur", Array(Views, Active))
End Sub

Public Sub Minimize
	native.RunMethod("minimize", Null)
End Sub

Public Sub ToggleMaximize
	native.RunMethod("toggleMaximize", Null)
End Sub

'Closes without asking.
Public Sub CloseWindow
	native.RunMethod("closeWindow", Null)
End Sub

'Field that hides what is typed. The page receives Secret_Enter("") when Enter is pressed.
Public Sub CreateSecretField As Object
	Return native.RunMethod("secretField", Null)
End Sub

Private Sub Secret_Enter
	CallSub2(mPage, "Secret_Enter", "")
End Sub

Private Sub Window_Closing
	CallSub2(mPage, "Ask_Close", "")
End Sub

Private Sub Window_Drag (Inside As Boolean)
	CallSub2(mPage, "Drag_State", Inside)
End Sub

Private Sub Window_Drop (Paths As String)
	CallSub2(mPage, "Drag_Files", Paths)
End Sub

#If Java
private javafx.stage.Stage stage;
private javafx.scene.shape.Rectangle clip;
private boolean maximized;
private double oldX, oldY, oldW, oldH;
private double dx, dy;
private int edge;
private boolean closing;
private javafx.scene.robot.Robot robot;
private double startX, startY, startW, startH, mouseX, mouseY;

public Object secretField() {
	javafx.scene.control.PasswordField f = new javafx.scene.control.PasswordField();
	f.setOnAction(e -> ba.raiseEventFromUI(this, "secret_enter"));
	return f;
}

private static final double EDGE = 6, RADIUS = 28, MIN_W = 980, MIN_H = 640;

public void setup(Object form) {
	anywheresoftware.b4j.objects.Form f = (anywheresoftware.b4j.objects.Form) form;
	stage = f.stage;
	robot = new javafx.scene.robot.Robot();
	final javafx.scene.Scene scene = f.scene;
	scene.setFill(javafx.scene.paint.Color.TRANSPARENT);
	javafx.scene.Parent root = scene.getRoot();
	clip = new javafx.scene.shape.Rectangle();
	clip.setArcWidth(RADIUS);
	clip.setArcHeight(RADIUS);
	clip.widthProperty().bind(scene.widthProperty());
	clip.heightProperty().bind(scene.heightProperty());
	root.setClip(clip);
	stage.setMinWidth(MIN_W);
	stage.setMinHeight(MIN_H);
	//Fix both sizes, so that later only one can be changed
	stage.setWidth(stage.getWidth());
	stage.setHeight(stage.getHeight());

	stage.addEventFilter(javafx.stage.WindowEvent.WINDOW_CLOSE_REQUEST, e -> {
		if (closing) return;
		e.consume();
		stage.setIconified(false);
		ba.raiseEventFromUI(this, "window_closing");
	});
	scene.addEventFilter(javafx.scene.input.MouseEvent.MOUSE_MOVED, e -> {
		edge = maximized ? 0 : edgeAt(e.getSceneX(), e.getSceneY(), scene.getWidth(), scene.getHeight());
		scene.setCursor(cursorFor(edge));
	});
	scene.addEventFilter(javafx.scene.input.MouseEvent.MOUSE_PRESSED, e -> {
		edge = maximized ? 0 : edgeAt(e.getSceneX(), e.getSceneY(), scene.getWidth(), scene.getHeight());
		if (edge != 0) {
			startX = stage.getX(); startY = stage.getY(); startW = stage.getWidth(); startH = stage.getHeight();
			mouseX = e.getScreenX(); mouseY = e.getScreenY();
			e.consume();
		}
	});
	scene.addEventFilter(javafx.scene.input.MouseEvent.MOUSE_DRAGGED, e -> {
		if (edge != 0) {
			//The event position lags when the window moves; the mouse position does not
			javafx.geometry.Point2D p = robot.getMousePosition();
			resize(p.getX() - mouseX, p.getY() - mouseY);
			e.consume();
		}
	});

	scene.addEventFilter(javafx.scene.input.ScrollEvent.SCROLL, e -> {
		if (e.getDeltaY() != 0 && wheel(e.getTarget(), e.getDeltaY())) e.consume();
	});

	scene.setOnDragOver(e -> {
		if (e.getDragboard().hasFiles()) e.acceptTransferModes(javafx.scene.input.TransferMode.COPY);
		e.consume();
	});
	scene.setOnDragEntered(e -> {
		if (e.getDragboard().hasFiles()) ba.raiseEventFromUI(this, "window_drag", true);
	});
	scene.setOnDragExited(e -> ba.raiseEventFromUI(this, "window_drag", false));
	scene.setOnDragDropped(e -> {
		StringBuilder sb = new StringBuilder();
		for (java.io.File x : e.getDragboard().getFiles()) {
			if (sb.length() > 0) sb.append("\n");
			sb.append(x.getAbsolutePath());
		}
		e.setDropCompleted(true);
		e.consume();
		ba.raiseEventFromUI(this, "window_drop", sb.toString());
	});
}

//One picture for each size that Windows uses: title, taskbar and Alt+Tab. The icon of the program
//file itself is set by B4J/brand-exe.ps1 after the package is built.
public void setIcons(String address) {
	java.util.List<javafx.scene.image.Image> icons = new java.util.ArrayList<javafx.scene.image.Image>();
	for (int side : new int[] { 16, 24, 32, 48, 64, 128, 192 }) {
		javafx.scene.image.Image i = new javafx.scene.image.Image(address, side, side, true, true);
		if (!i.isError()) icons.add(i);
	}
	if (!icons.isEmpty()) stage.getIcons().setAll(icons);
}

public void blur(java.util.List<?> views, boolean active) {
	for (Object v : views) ((javafx.scene.Node) v).setEffect(active ? new javafx.scene.effect.GaussianBlur(9) : null);
}

//Mouse wheel: three times faster than JavaFX, and smooth.
private javafx.scene.control.ScrollPane scrolling;
private double goal;
private javafx.animation.Timeline glide;

private boolean wheel(Object target, double delta) {
	javafx.scene.Node n = target instanceof javafx.scene.Node ? (javafx.scene.Node) target : null;
	for (; n != null; n = n.getParent()) {
		if (!(n instanceof javafx.scene.control.ScrollPane)) continue;
		javafx.scene.control.ScrollPane s = (javafx.scene.control.ScrollPane) n;
		if (s.getContent() == null) continue;
		double hidden = s.getContent().getBoundsInLocal().getHeight() - s.getViewportBounds().getHeight();
		if (hidden < 2) continue;
		boolean moving = glide != null && glide.getStatus() == javafx.animation.Animation.Status.RUNNING && scrolling == s;
		double from = moving ? goal : s.getVvalue();
		goal = Math.max(0, Math.min(1, from - delta * 3 / hidden));
		if (glide != null) glide.stop();
		scrolling = s;
		glide = new javafx.animation.Timeline(new javafx.animation.KeyFrame(javafx.util.Duration.millis(160),
			new javafx.animation.KeyValue(s.vvalueProperty(), goal, javafx.animation.Interpolator.EASE_OUT)));
		glide.play();
		return true;
	}
	return false;
}

//1 = left, 2 = right, 4 = top, 8 = bottom; corners add two values
private int edgeAt(double x, double y, double w, double h) {
	int b = 0;
	if (x < EDGE) b += 1; else if (x > w - EDGE) b += 2;
	if (y < EDGE) b += 4; else if (y > h - EDGE) b += 8;
	return b;
}

private javafx.scene.Cursor cursorFor(int b) {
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

private void resize(double x, double y) {
	if ((edge & 2) != 0) stage.setWidth(Math.max(MIN_W, startW + x));
	if ((edge & 8) != 0) stage.setHeight(Math.max(MIN_H, startH + y));
	if ((edge & 1) != 0) {
		double w = Math.max(MIN_W, startW - x);
		stage.setX(startX + startW - w);
		stage.setWidth(w);
	}
	if ((edge & 4) != 0) {
		double h = Math.max(MIN_H, startH - y);
		stage.setY(startY + startH - h);
		stage.setHeight(h);
	}
}

public void makeDraggable(Object node) {
	final javafx.scene.Node n = (javafx.scene.Node) node;
	n.setPickOnBounds(true);
	n.setOnMousePressed(e -> { dx = e.getSceneX(); dy = e.getSceneY(); });
	n.setOnMouseDragged(e -> {
		if (edge != 0) return;
		if (maximized) {
			double ratio = dx / stage.getWidth();
			toggleMaximize();
			dx = ratio * stage.getWidth();
		}
		stage.setX(e.getScreenX() - dx);
		stage.setY(e.getScreenY() - dy);
	});
	n.setOnMouseReleased(e -> {
		//Dropping at the top of the screen maximizes, as Windows does
		if (edge == 0 && !maximized && !e.isStillSincePress() && e.getScreenY() <= screenArea().getMinY() + 2) toggleMaximize();
	});
	n.setOnMouseClicked(e -> {
		if (e.getClickCount() == 2 && e.isStillSincePress()) toggleMaximize();
	});
}

//Usable area of the screen the window is on, without the taskbar
private javafx.geometry.Rectangle2D screenArea() {
	java.util.List<javafx.stage.Screen> w = javafx.stage.Screen.getScreensForRectangle(
		stage.getX() + stage.getWidth() / 2, stage.getY() + 20, 1, 1);
	javafx.stage.Screen s = w.isEmpty() ? javafx.stage.Screen.getPrimary() : w.get(0);
	return s.getVisualBounds();
}

public void toggleMaximize() {
	if (maximized) {
		maximized = false;
		stage.setX(oldX); stage.setY(oldY); stage.setWidth(oldW); stage.setHeight(oldH);
	} else {
		oldX = stage.getX(); oldY = stage.getY(); oldW = stage.getWidth(); oldH = stage.getHeight();
		javafx.geometry.Rectangle2D r = screenArea();
		maximized = true;
		stage.setX(r.getMinX()); stage.setY(r.getMinY()); stage.setWidth(r.getWidth()); stage.setHeight(r.getHeight());
	}
	clip.setArcWidth(maximized ? 0 : RADIUS);
	clip.setArcHeight(maximized ? 0 : RADIUS);
}

public void minimize() { stage.setIconified(true); }

public void closeWindow() {
	closing = true;
	stage.fireEvent(new javafx.stage.WindowEvent(stage, javafx.stage.WindowEvent.WINDOW_CLOSE_REQUEST));
}
#End If
