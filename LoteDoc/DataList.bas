B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=Class
Version=9.85
@EndOfDesignText@
'Table used by every list of the app: search, filters, selection and actions.
'Target receives:
'  List_Open(key)              click on a row
'  List_Button(action, key)    button at the end of a row, as Array(action, key)
'  List_Link(key)              click on the second line of a row
'  List_Action(action)         action over the ticked rows (see PickedKeys)
'  List_Changed("")            the ticked rows changed
'  List_Redraw("")             only with InWindow: draw the list again
Sub Class_Globals
	Private kit As UIKit
	Private page As B4XMainPage
	Private mTarget As Object
	Private Items As List
	Private Shown As List
	Private Picked As Map
	Private SearchText As String
	Private CurrentFilter As String
	Private Limit As Int = 150
	Private LastRow As Int = -1
	Private RowHeight As Int = 52dip
	Private pnlHead As B4XView
	Private pnlBody As B4XView
	Private Marks As List

	'Array As String(title, weight), or Array As String(title, weight, "wide") to leave the column out on narrow screens
	Public Columns As List
	'Array As String(value, text). The first one shows everything.
	Public Filters As List
	'Array As String(action, icon, tip). The action "menu" also opens with the right button.
	Public Buttons As List
	'Array As String(action, text, icon)
	Public Actions As List
	'True when the list is in a dialog, which the page does not redraw
	Public InWindow As Boolean
	'What appears when there is nothing: see SetEmpty, SetEmptyButton and AddFilterEmpty
	Private EmptyIcon As Int
	Private EmptyTitle As String
	Private EmptyText As String
	Private EmptyButtons As List
	Private FilterEmpty As Map
	Private HeadHeight As Int
	Private AreaHeight As Int
	'True: a click on the row ticks it instead of opening it
	Public ClickPicks As Boolean
	Public CanPick As Boolean = True
	'Cards instead of rows, for templates
	Public AsCards As Boolean
	Private cards As TemplateCards
End Sub

Public Sub Initialize (mKit As UIKit, mPage As B4XMainPage, Target As Object)
	kit = mKit
	page = mPage
	mTarget = Target
	Items.Initialize
	Shown.Initialize
	Picked.Initialize
	Marks.Initialize
	Columns.Initialize
	Filters.Initialize
	Buttons.Initialize
	Actions.Initialize
	EmptyButtons.Initialize
	FilterEmpty.Initialize
End Sub

Public Sub UseCards (mCards As TemplateCards)
	cards = mCards
End Sub

#Region Empty states
'For a list without anything. Forgets the button and the texts of the filters.
Public Sub SetEmpty (Icon As Int, Title As String, Text As String)
	EmptyIcon = Icon
	EmptyTitle = Title
	EmptyText = Text
	EmptyButtons.Clear
	FilterEmpty.Clear
End Sub

'Main button of the empty list.
Public Sub SetEmptyButton (Target As Object, Action As String, Value As Object, Text As String, Icon As Int)
	EmptyButtons.Clear
	EmptyButtons.Add(Array As Object(Target, Action, Value, Text, Icon, "primary"))
End Sub

'For a filter without results. The filter "" means that everything is hidden.
Public Sub AddFilterEmpty (Filter As String, Icon As Int, Title As String, Text As String)
	FilterEmpty.Put(Filter, Array As Object(Icon, Title, Text))
End Sub

Private Sub FilterName As String
	For i = 0 To Filters.Size - 1
		Dim f() As String = Filters.Get(i)
		If f(0) = CurrentFilter Then Return f(1)
	Next
	Return ""
End Sub

Private Sub DrawEmpty (Width As Int, Height As Int)
	Dim buttons1 As List
	buttons1.Initialize
	Dim wanted As String = SearchText.Trim
	If wanted.Length > 30 Then wanted = wanted.SubString2(0, 30) & "..."
	If Items.Size = 0 Then
		kit.AddEmptyState(pnlBody, Width, Height, EmptyIcon, EmptyTitle, EmptyText, EmptyButtons)
	Else If wanted <> "" Then
		Dim text As String = Lang.F("Your search “{1}” did not find anything. Check the spelling or try another word.", wanted)
		buttons1.Add(Array As Object(Me, "Clear_Search", "", Lang.T("Clear search"), Theme.IC_CLOSE, "outline"))
		If CurrentFilter <> "" Then
			text = Lang.F2("Your search “{1}” did not find anything in {2}.", wanted, FilterName)
			buttons1.Add(Array As Object(Me, "Choose_Filter", "", Lang.T("Search in all"), Theme.IC_SEARCH, "primary"))
		Else
			buttons1.AddAll(EmptyButtons)
		End If
		kit.AddEmptyState(pnlBody, Width, Height, Theme.IC_SEARCH, Lang.T("Nothing found"), text, buttons1)
	Else
		Dim icon As Int = Theme.IC_FILTER
		Dim title As String = Lang.T("Nothing here")
		Dim text As String = Lang.F("There is nothing in {1}.", FilterName)
		If FilterEmpty.ContainsKey(CurrentFilter) Then
			Dim own() As Object = FilterEmpty.Get(CurrentFilter)
			icon = own(0)
			title = own(1)
			text = own(2)
		End If
		If CurrentFilter <> "" Then
			buttons1.Add(Array As Object(Me, "Choose_Filter", "", Lang.T("Show all"), Theme.IC_LIST, "outline"))
		Else
			buttons1.Add(Array As Object(Me, "Choose_Filter", "hidden", Lang.T("Show hidden"), Theme.IC_VIEW, "outline"))
		End If
		kit.AddEmptyState(pnlBody, Width, Height, icon, title, text, buttons1)
	End If
End Sub

Private Sub Clear_Search (Value As Object)
	SearchText = ""
	RedrawAll
End Sub

Private Sub RedrawAll
	Limit = 150
	LastRow = -1
	If InWindow Then
		CallSub2(mTarget, "List_Redraw", "")
	Else
		page.Redraw
	End If
End Sub
#End Region

#Region Data
'Each item is a Map: key, cells (Array As String), tags ("|a|b|"), format (icon, optional),
'sub (second line, which calls List_Link; optional) and sub_tip, locked (cannot be ticked), tone (colour of the last cell: ok or warn), data (template, for cards), star.
Public Sub SetItems (NewItems As List)
	Items = NewItems
	Dim kept As Map
	kept.Initialize
	For i = 0 To Items.Size - 1
		Dim m As Map = Items.Get(i)
		If Picked.ContainsKey(m.Get("key")) Then kept.Put(m.Get("key"), True)
	Next
	Picked = kept
End Sub

Public Sub CreateItem (Key As String, Cells() As String, Tags As String, Format As String) As Map
	Dim m As Map
	m.Initialize
	m.Put("key", Key)
	m.Put("cells", Cells)
	m.Put("tags", Tags)
	m.Put("format", Format)
	m.Put("locked", False)
	Return m
End Sub

Public Sub PickedKeys As List
	Dim result As List
	result.Initialize
	For i = 0 To Items.Size - 1
		Dim m As Map = Items.Get(i)
		If Picked.ContainsKey(m.Get("key")) Then result.Add(m.Get("key"))
	Next
	Return result
End Sub

Public Sub SetPicked (Keys As List)
	Picked.Clear
	For i = 0 To Keys.Size - 1
		Picked.Put(Keys.Get(i), True)
	Next
End Sub

Public Sub ClearPicked
	Picked.Clear
	LastRow = -1
End Sub

'Forgets the search and the filter.
Public Sub ResetView
	SearchText = ""
	CurrentFilter = ""
	Limit = 150
	ClearPicked
End Sub

Private Sub Find
	Shown.Clear
	Dim wanted As String = SearchText.ToLowerCase.Trim
	For i = 0 To Items.Size - 1
		Dim m As Map = Items.Get(i)
		Dim tags As String = m.Get("tags")
		Dim ok As Boolean = tags.Contains("|" & CurrentFilter & "|")
		'Hidden things only appear when that filter is chosen
		If CurrentFilter = "" Then ok = Not(tags.Contains("|hidden|"))
		If ok And wanted <> "" Then
			Dim all As String = ""
			If m.ContainsKey("sub") Then all = m.Get("sub") & " "
			Dim cells() As String = m.Get("cells")
			For c = 0 To cells.Length - 1
				all = all & cells(c) & " "
			Next
			ok = all.ToLowerCase.Contains(wanted)
		End If
		If ok Then Shown.Add(m)
	Next
End Sub
#End Region

#Region Drawing
'LeftUsed and RightUsed: space in the first line that the caller fills in.
'Pills: filters always visible, in the second line if they do not fit; otherwise a drop-down button.
Public Sub Draw (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int, LeftUsed As Int, RightUsed As Int, Pills As Boolean)
	Find
	'On a phone the filters open from one button
	Dim showPills As Boolean = (Pills And page.IsCompact = False)
	Dim barHeight As Int = 48dip
	If Items.Size = 0 Then
		'Nothing to search or filter
		If LeftUsed + RightUsed = 0 Then barHeight = 0
		DrawTable(Host, Left, Top + barHeight, Width, Height - barHeight)
		Return
	End If
	Dim free As Int = Width - LeftUsed - RightUsed
	Dim x As Int = Left + LeftUsed
	Dim pillWidth As Int = 98dip
	Dim pillsWidth As Int = Filters.Size * (pillWidth + 8dip)
	Dim filterWidth As Int = 0
	If Filters.Size > 0 And showPills = False Then filterWidth = 158dip
	If showPills And free - pillsWidth >= 200dip Then filterWidth = pillsWidth
	Dim searchWidth As Int = Min(300dip, free - filterWidth - 8dip)
	DrawSearch(Host, x, Top, searchWidth)
	If showPills = False Then
		If Filters.Size > 0 Then
			Dim text As String = Lang.T("Filter")
			For i = 0 To Filters.Size - 1
				Dim f() As String = Filters.Get(i)
				If f(0) = CurrentFilter And i > 0 Then text = f(1)
			Next
			Host.AddView(kit.CreateDropDown(Me, "Open_Filter", "", text, Theme.IC_FILTER, 150dip, 38dip), x + searchWidth + 8dip, Top, 150dip, 38dip)
		End If
	Else If filterWidth > 0 Then
		kit.AddPills(Host, Me, "Choose_Filter", Filters, CurrentFilter, x + searchWidth + 12dip, Top + 1dip, pillWidth)
	Else
		kit.AddPills(Host, Me, "Choose_Filter", Filters, CurrentFilter, Left, Top + 46dip, Min(pillWidth, Width / Filters.Size - 8dip))
		barHeight = 92dip
	End If
	DrawTable(Host, Left, Top + barHeight, Width, Height - barHeight)
End Sub

Private Sub DrawTable (Host As B4XView, Left As Int, Top As Int, Width As Int, Height As Int)
	Dim c As B4XView
	If AsCards Then
		c = kit.CreatePanel(Theme.CLEAR)
	Else
		c = kit.CreateCard(Theme.Surface, Theme.Line, 14dip)
	End If
	Host.AddView(c, Left, Top, Width, Height)
	pnlHead = kit.CreatePanel(Theme.CLEAR)
	HeadHeight = 46dip
	If AsCards And CanPick = False Then HeadHeight = 0
	AreaHeight = Height - 4dip
	c.AddView(pnlHead, 1dip, 2dip, Width - 2dip, HeadHeight)
	pnlBody = kit.CreatePanel(Theme.CLEAR)
	c.AddView(pnlBody, 1dip, HeadHeight + 2dip, Width - 2dip, AreaHeight - HeadHeight)
	DrawBody
	DrawHead
End Sub

Private Sub DrawSearch (Host As B4XView, Left As Int, Top As Int, Width As Int)
	Dim x As B4XView = kit.CreateField(Me, "Search_Changed", "", SearchText, False)
	#If B4J
	Dim jo As JavaObject = x
	jo.RunMethod("setPadding", Array(kit.Insets(0, 10, 0, 36)))
	#End If
	#If B4A
	kit.PadField(x, 36dip)
	#End If
	x.EditTextHint = Lang.T("Search")
	Host.AddView(x, Left, Top, Width, 38dip)
	Host.AddView(kit.CreateIcon(Theme.IC_SEARCH, Theme.ROW_GREY, 16dip), Left + 12dip, Top + 11dip, 16dip, 16dip)
End Sub

Private Sub Search_Changed (Value As Object, Text As String)
	If Text = SearchText Then Return
	SearchText = Text
	Limit = 150
	LastRow = -1
	Refresh
End Sub

Private Sub Open_Filter (Value As Object)
	Dim menu As List
	menu.Initialize
	For i = 0 To Filters.Size - 1
		Dim f() As String = Filters.Get(i)
		Dim icon As Int = Theme.IC_FILTER
		If f(0) = CurrentFilter Then icon = Theme.IC_SAVE
		menu.Add(kit.MenuItem("Choose_Filter", f(0), f(1), icon))
	Next
	kit.ShowMenu(Me, menu)
End Sub

Private Sub Choose_Filter (Value As Object)
	CurrentFilter = Value
	RedrawAll
End Sub

'Only the table, so the search field keeps the cursor.
Private Sub Refresh
	Find
	DrawBody
	DrawHead
End Sub

Private Sub DrawBody
	pnlBody.RemoveAllViews
	Marks.Clear
	Dim width As Int = pnlBody.Width
	If Shown.Size = 0 Then
		'Without rows there are no headings: the message takes the whole area
		pnlBody.SetLayoutAnimated(0, 1dip, 2dip, width, AreaHeight)
		If AsCards Then
			pnlBody.SetColorAndBorder(Theme.Surface, 1dip, Theme.Line, 14dip)
		End If
		DrawEmpty(width, AreaHeight)
		Return
	End If
	pnlBody.Color = Theme.CLEAR
	Dim height As Int = AreaHeight - HeadHeight
	pnlBody.SetLayoutAnimated(0, 1dip, HeadHeight + 2dip, width, height)
	Dim content As B4XView = kit.CreatePanel(Theme.CLEAR)
	Dim total As Int
	Dim count As Int = Min(Limit, Shown.Size)
	If AsCards Then
		Dim perRow As Int = Max(1, Floor((width + 4dip) / 206dip))
		Dim cardWidth As Int = (width - 12dip - (perRow - 1) * 14dip) / perRow
		For i = 0 To count - 1
			Dim m As Map = Shown.Get(i)
			Dim x As Int = (i Mod perRow) * (cardWidth + 14dip)
			Dim y As Int = Floor(i / perRow) * (cards.CARD_HEIGHT + 14dip)
			cards.DrawCard(content, m.Get("data"), x, y, cardWidth, CanPick)
			If CanPick Then
				Dim back As B4XView = kit.CreateCard(Theme.Surface, Theme.Surface, 8dip)
				content.AddView(back, x + 14dip, y + 14dip, 30dip, 30dip)
				DrawMark(content, i, m, x + 14dip, y + 14dip, 30dip)
			End If
		Next
		total = Ceil(count / perRow) * (cards.CARD_HEIGHT + 14dip)
	Else
		Dim one As Map = Shown.Get(0)
		RowHeight = 52dip
		If one.ContainsKey("sub") Or page.IsCompact Then RowHeight = 64dip
		For i = 0 To count - 1
			DrawRow(content, i, Shown.Get(i), i * RowHeight, width)
		Next
		total = count * RowHeight
	End If
	If Shown.Size > count Then
		content.AddView(kit.CreateButton(Me, "Show_More", "", Lang.F("Show more ({1})", Shown.Size - count), -1, "soft", 170dip, 38dip), (width - 170dip) / 2, total + 8dip, 170dip, 38dip)
		total = total + 56dip
	End If
	pnlBody.AddView(kit.CreateScroll(content, width, total), 0, 0, width, height)
End Sub

Private Sub Show_More (Value As Object)
	Limit = Limit + 300
	Refresh
End Sub

'The parts of a row are side by side over it, not inside it, so a click does not reach two of them.
Private Sub DrawRow (Content As B4XView, Index As Int, Item As Map, Top As Int, Width As Int)
	Dim key As String = Item.Get("key")
	Dim row As B4XView = kit.CreateClickable(Me, "Click_Row", Index, Theme.Surface, Theme.SurfaceSoft, Theme.CLEAR, 8dip)
	Content.AddView(row, 6dip, Top + 2dip, Width - 22dip, RowHeight - 4dip)
	kit.SetRightClick(row, "Right_Click")
	If Index > 0 Then Content.AddView(kit.CreatePanel(Theme.Line), 16dip, Top, Width - 42dip, 1dip)
	If CanPick Then DrawMark(Content, Index, Item, 12dip, Top + RowHeight / 2 - 16dip, 32dip)

	Dim places() As Int = ColumnPlaces(Width)
	Dim cells() As String = Item.Get("cells")
	Dim format As String = Item.Get("format")
	For c = 0 To Columns.Size - 1
		Dim x As Int = places(c * 2)
		Dim w As Int = places(c * 2 + 1)
		Dim color As Int = Theme.TextMuted
		If c = 0 Then
			color = Theme.TextMain
			If format <> "" Then
				Content.AddView(kit.CreateFormatIcon(format, 28dip), x, Top + RowHeight / 2 - 14dip, 28dip, 28dip)
				x = x + 38dip
				w = w - 38dip
			End If
		End If
		If c = Columns.Size - 1 Then
			Select Item.GetDefault("tone", "")
				Case "ok"
					color = Theme.Success
				Case "warn"
					color = Theme.Warning
			End Select
		End If
		'Added to the row, so a click on the text is a click on the row
		Dim hasSub As Boolean = (c = 0 And Item.ContainsKey("sub"))
		If w = 0 Then
			If c = Columns.Size - 1 And Item.ContainsKey("sub") = False Then
				Dim below As B4XView = OneLine(cells(c), color, False)
				below.TextSize = 13
				Dim start As Int = places(0)
				If format <> "" Then start = start + 38dip
				row.AddView(below, start - 6dip, 31dip, places(0) + places(1) - start - 8dip, 22dip)
			End If
		Else If hasSub Then
			row.AddView(OneLine(cells(c), color, True), x - 6dip, 7dip, w - 8dip, 24dip)
			DrawSub(Content, Item, x, Top + 32dip, w)
		Else If page.IsCompact Then
			row.AddView(OneLine(cells(c), color, True), x - 6dip, 7dip, w - 8dip, 24dip)
		Else
			row.AddView(OneLine(cells(c), color, c = 0), x - 6dip, 0, w - 8dip, RowHeight - 4dip)
		End If
	Next

	For b = 0 To Buttons.Size - 1
		Dim spec() As String = Buttons.Get(b)
		Dim icon As Int = spec(1)
		Dim iconRow As Int = Theme.RowText
		If spec(0) = "delete" Or spec(0) = "purge" Then
			icon = Theme.COLOR_TRASH
			iconRow = Theme.ROW_COLOR
		End If
		Dim starred As Boolean = Item.GetDefault("star", False)
		If spec(0) = "star" And starred Then
			icon = Theme.COLOR_STAR
			iconRow = Theme.ROW_COLOR
		End If
		Dim p As B4XView = kit.CreateIconButton(Me, "Click_Button", Array As String(spec(0), key), icon, iconRow, Theme.SurfaceHover, 34dip, 34dip)
		Content.AddView(kit.Tip(p, spec(2)), Width - 22dip - (Buttons.Size - b) * 38dip, Top + RowHeight / 2 - 17dip, 34dip, 34dip)
	Next
End Sub

'Second line of a row: only as wide as its text, so the rest of the row still opens it.
Private Sub DrawSub (Content As B4XView, Item As Map, Left As Int, Top As Int, Width As Int)
	Dim text As String = Item.Get("sub")
	Dim w As Int = Min(Width - 8dip, 34dip + text.Length * 7.4dip)
	Dim link As B4XView = kit.CreateClickable(Me, "Click_Link", Item.Get("key"), Theme.CLEAR, Theme.AccentSoft, Theme.CLEAR, 6dip)
	Content.AddView(link, Left - 6dip, Top, w, 24dip)
	link.AddView(kit.CreateIcon(Theme.IC_FOLDER, Theme.RowAccent, 14dip), 6dip, 5dip, 14dip, 14dip)
	Dim x As B4XView = OneLine(text, Theme.Accent, False)
	x.TextSize = 13
	link.AddView(x, 26dip, 0, w - 28dip, 24dip)
	kit.Tip(link, Item.GetDefault("sub_tip", text))
End Sub

'Text that ends in "..." when it does not fit, with the whole text in the tip.
Private Sub OneLine (Text As String, Color As Int, Strong As Boolean) As B4XView
	Dim x As B4XView = kit.CreateLabel(Text, 14, Color, Strong, "CENTER", "LEFT")
	#If B4J
	Dim jo As JavaObject = x
	jo.RunMethod("setWrapText", Array(False))
	If Text.Length > 26 Then kit.Tip(x, Text)
	#Else
	Dim jo As JavaObject = x
	'Here the end of a long text is left out, so the letters keep their size
	jo.RunMethod("setAutoSizeTextTypeWithDefaults", Array(0))
	jo.RunMethod("setSingleLine", Array(True))
	Dim cut As JavaObject
	cut.InitializeStatic("android.text.TextUtils$TruncateAt")
	jo.RunMethod("setEllipsize", Array(cut.GetField("END")))
	#End If
	Return x
End Sub

'Left and width of each column.
Private Sub ColumnPlaces (Width As Int) As Int()
	Dim result(Columns.Size * 2) As Int
	Dim x As Int = 18dip
	If CanPick Then x = 54dip
	Dim free As Int = Width - x - 26dip - Buttons.Size * 38dip
	Dim total As Double = 0
	For c = 0 To Columns.Size - 1
		total = total + WeightOf(c)
	Next
	For c = 0 To Columns.Size - 1
		Dim weight As Double = WeightOf(c) * 100 / total
		result(c * 2) = x
		result(c * 2 + 1) = free * weight / 100
		x = x + free * weight / 100
	Next
	Return result
End Sub

'0 if the column is not shown. On narrow screens only the first one is, with the last one below it.
Private Sub WeightOf (Index As Int) As Double
	Dim column() As String = Columns.Get(Index)
	If Index > 0 And page.IsCompact Then Return 0
	Return column(1)
End Sub

Private Sub DrawMark (Content As B4XView, Index As Int, Item As Map, Left As Int, Top As Int, Side As Int)
	Dim gap As Int = (Side - 20dip) / 2
	Dim locked As Boolean = Item.Get("locked")
	If locked Then
		Dim w As B4XView = kit.CreateClickable(Me, "Ignore_Row", Index, Theme.CLEAR, Theme.CLEAR, Theme.CLEAR, 8dip)
		Content.AddView(w, Left, Top, Side, Side)
		w.AddView(kit.CreateIcon(Theme.IC_WARNING, Theme.ROW_GREY, 20dip), gap, gap, 20dip, 20dip)
		kit.Tip(w, Item.GetDefault("lock_tip", ""))
		Return
	End If
	Dim p As B4XView = kit.CreateClickable(Me, "Click_Mark", Index, Theme.CLEAR, Theme.SurfaceHover, Theme.CLEAR, 8dip)
	Content.AddView(p, Left, Top, Side, Side)
	Dim ticked As B4XView = kit.CreateIcon(Theme.IC_CHECKED, Theme.RowAccent, 20dip)
	Dim empty As B4XView = kit.CreateIcon(Theme.IC_SQUARE, Theme.ROW_GREY, 20dip)
	p.AddView(ticked, gap, gap, 20dip, 20dip)
	p.AddView(empty, gap, gap, 20dip, 20dip)
	Dim on As Boolean = Picked.ContainsKey(Item.Get("key"))
	ticked.Visible = on
	empty.Visible = Not(on)
	Dim m As Map
	m.Initialize
	m.Put("key", Item.Get("key"))
	m.Put("ticked", ticked)
	m.Put("empty", empty)
	Marks.Add(m)
End Sub

'Column titles; or, with something ticked, what can be done with it.
Private Sub DrawHead
	pnlHead.RemoveAllViews
	If Shown.Size = 0 Then Return
	Dim width As Int = pnlHead.Width
	Dim available As Int = CountAvailable
	Dim n As Int = CountPicked
	If CanPick And available > 0 Then
		Dim icon As Int = Theme.IC_SQUARE
		Dim row As Int = Theme.ROW_GREY
		Dim text As String = Lang.T("Tick all")
		If n > 0 Then
			icon = Theme.IC_PARTIAL
			row = Theme.RowAccent
		End If
		If n = available Then
			icon = Theme.IC_CHECKED
			text = Lang.T("Untick all")
		End If
		Dim box As B4XView = kit.CreateIconButton(Me, "Toggle_All", "", icon, row, Theme.SurfaceHover, 32dip, 32dip)
		pnlHead.AddView(kit.Tip(box, text), 12dip, 7dip, 32dip, 32dip)
	End If
	If n = 0 Then
		If AsCards = False Then
			Dim places() As Int = ColumnPlaces(width)
			For c = 0 To Columns.Size - 1
				Dim column() As String = Columns.Get(c)
				If places(c * 2 + 1) > 0 Then pnlHead.AddView(kit.CreateLabel(column(0), 13, Theme.TextMuted, True, "CENTER", "LEFT"), places(c * 2), 0, places(c * 2 + 1) - 8dip, 46dip)
			Next
		Else If CanPick And available > 0 Then
			pnlHead.AddView(kit.CreateLabel(Lang.T("Tick all"), 13, Theme.TextMuted, True, "CENTER", "LEFT"), 50dip, 0, 200dip, 46dip)
		End If
		Return
	End If

	Dim countText As String = Lang.F2("{1} of {2} ticked", n, available)
	If page.IsCompact Then countText = n & "/" & available
	pnlHead.AddView(kit.CreateLabel(countText, 13, Theme.TextMain, True, "CENTER", "LEFT"), 52dip, 0, 150dip, 46dip)
	Dim right As Int = width - 10dip
	For a = Actions.Size - 1 To 0 Step -1
		Dim item() As String = Actions.Get(a)
		Dim w As Int = 62dip + item(1).Length * 7.4dip
		right = right - w
		pnlHead.AddView(kit.CreateButton(Me, "Run_Action", item(0), item(1), item(2), "soft", w, 34dip), right, 6dip, w, 34dip)
		right = right - 8dip
	Next
	'As in Windows: inverting only makes sense with part of the list ticked
	If n < available And page.IsCompact = False Then
		right = right - 104dip
		pnlHead.AddView(kit.CreateButton(Me, "Invert_All", "", Lang.T("Invert"), Theme.IC_INVERT, "outline", 104dip, 34dip), right, 6dip, 104dip, 34dip)
	End If
End Sub

Private Sub CountAvailable As Int
	Dim n As Int = 0
	For i = 0 To Shown.Size - 1
		Dim m As Map = Shown.Get(i)
		Dim locked As Boolean = m.Get("locked")
		If locked = False Then n = n + 1
	Next
	Return n
End Sub

'Only what the search and the filter show.
Private Sub CountPicked As Int
	Dim n As Int = 0
	For i = 0 To Shown.Size - 1
		Dim m As Map = Shown.Get(i)
		If Picked.ContainsKey(m.Get("key")) Then n = n + 1
	Next
	Return n
End Sub
#End Region

#Region Clicks
Private Sub Click_Row (Index As Object)
	Dim i As Int = Index
	Dim m As Map = Shown.Get(i)
	If CanPick And (ClickPicks Or kit.ShiftDown) Then
		PickRow(i)
	Else
		CallSub2(mTarget, "List_Open", m.Get("key"))
	End If
End Sub

Private Sub Click_Mark (Index As Object)
	PickRow(Index)
End Sub

Private Sub Ignore_Row (Index As Object)
End Sub

'With Shift, does the same from the last row clicked to this one, as in Windows.
Private Sub PickRow (Index As Int)
	Dim m As Map = Shown.Get(Index)
	Dim locked As Boolean = m.Get("locked")
	If locked Then Return
	Dim on As Boolean = Not(Picked.ContainsKey(m.Get("key")))
	Dim first As Int = Index
	Dim last As Int = Index
	If kit.ShiftDown And LastRow >= 0 And LastRow < Shown.Size Then
		on = True
		first = Min(Index, LastRow)
		last = Max(Index, LastRow)
	End If
	For i = first To last
		SetRow(Shown.Get(i), on)
	Next
	LastRow = Index
	AfterPicking
End Sub

Private Sub SetRow (Item As Map, Yes As Boolean)
	Dim locked As Boolean = Item.Get("locked")
	If locked Then Return
	If Yes Then
		Picked.Put(Item.Get("key"), True)
	Else
		Picked.Remove(Item.Get("key"))
	End If
End Sub

Private Sub AfterPicking
	For i = 0 To Marks.Size - 1
		Dim m As Map = Marks.Get(i)
		Dim on As Boolean = Picked.ContainsKey(m.Get("key"))
		Dim ticked As B4XView = m.Get("ticked")
		Dim empty As B4XView = m.Get("empty")
		ticked.Visible = on
		empty.Visible = Not(on)
	Next
	DrawHead
	CallSub2(mTarget, "List_Changed", "")
End Sub

Private Sub Toggle_All (Value As Object)
	Dim on As Boolean = (CountPicked < CountAvailable)
	For i = 0 To Shown.Size - 1
		SetRow(Shown.Get(i), on)
	Next
	AfterPicking
End Sub

Private Sub Invert_All (Value As Object)
	For i = 0 To Shown.Size - 1
		Dim m As Map = Shown.Get(i)
		SetRow(m, Not(Picked.ContainsKey(m.Get("key"))))
	Next
	AfterPicking
End Sub

Private Sub Click_Link (Key As Object)
	CallSub2(mTarget, "List_Link", Key)
End Sub

Private Sub Click_Button (Value As Object)
	CallSub2(mTarget, "List_Button", Value)
End Sub

Private Sub Right_Click (Index As Object)
	Dim i As Int = Index
	Dim m As Map = Shown.Get(i)
	For b = 0 To Buttons.Size - 1
		Dim spec() As String = Buttons.Get(b)
		If spec(0) = "menu" Then CallSub2(mTarget, "List_Button", Array As String("menu", m.Get("key")))
	Next
End Sub

Private Sub Run_Action (Value As Object)
	CallSub2(mTarget, "List_Action", Value)
End Sub
#End Region
