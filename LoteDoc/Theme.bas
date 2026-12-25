B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Colours, icon positions and fixed data. Change them here and the whole app follows.
Sub Process_Globals
	Public Const APP_VERSION As String = "1.1.1"

	'Set by Apply; different in the light and dark themes
	Public Dark As Boolean
	Public Background As Int
	Public SideBack As Int
	Public Surface As Int
	Public SurfaceSoft As Int
	Public SurfaceHover As Int
	Public Line As Int
	Public TextMain As Int
	Public TextMuted As Int
	Public Accent As Int
	Public AccentSoft As Int
	Public AccentSoftHover As Int
	Public Success As Int
	Public Warning As Int
	Public DangerSoft As Int
	Public RowText As Int
	Public RowAccent As Int

	'The same in both themes
	Public Const PRIMARY As Int = 0xFFDE3A1F
	Public Const PRIMARY_HOVER As Int = 0xFFC73119
	Public Const WHITE As Int = 0xFFFFFFFF
	Public Const SHADE As Int = 0x59101418
	Public Const CLEAR As Int = 0x00FFFFFF
	Public Const TOAST As Int = 0xFF2A2D33

	'Column of each icon in icons.png (96 x 96 each)
	Public Const IC_HOME As Int = 0
	Public Const IC_BATCH As Int = 1
	Public Const IC_TEMPLATES As Int = 2
	Public Const IC_DRAFTS As Int = 3
	Public Const IC_HISTORY As Int = 4
	Public Const IC_TRASH As Int = 5
	Public Const IC_SETTINGS As Int = 6
	Public Const IC_ABOUT As Int = 7
	Public Const IC_MENU As Int = 8
	Public Const IC_PLUS As Int = 9
	Public Const IC_MINIMIZE As Int = 10
	Public Const IC_SQUARE As Int = 11
	Public Const IC_CLOSE As Int = 13
	Public Const IC_UPLOAD As Int = 14
	Public Const IC_STAR As Int = 15
	Public Const IC_EXTERNAL As Int = 16
	Public Const IC_MAIL As Int = 17
	Public Const IC_CHECKED As Int = 19
	Public Const IC_OK As Int = 20
	Public Const IC_WARNING As Int = 21
	Public Const IC_FOLDER As Int = 22
	Public Const IC_GENERATE As Int = 23
	Public Const IC_MORE As Int = 24
	Public Const IC_GRID As Int = 25
	Public Const IC_LIST As Int = 26
	Public Const IC_EDIT As Int = 27
	Public Const IC_DUPLICATE As Int = 28
	Public Const IC_RESTORE As Int = 29
	Public Const IC_LANGUAGE As Int = 30
	Public Const IC_SUN As Int = 31
	Public Const IC_MOON As Int = 32
	Public Const IC_BACK As Int = 33
	Public Const IC_PLAY As Int = 34
	Public Const IC_SAVE As Int = 35
	Public Const IC_PRINT As Int = 36
	Public Const IC_ZIP As Int = 37
	Public Const IC_DOWN As Int = 38
	Public Const IC_ADD_PERSON As Int = 39
	Public Const IC_INVERT As Int = 40
	Public Const IC_VIEW As Int = 41
	Public Const IC_WEB As Int = 42
	Public Const IC_CODE As Int = 43
	Public Const IC_NEXT As Int = 18
	Public Const IC_SEARCH As Int = 45
	Public Const IC_PARTIAL As Int = 46
	Public Const IC_FILTER As Int = 47
	Public Const IC_HIDE As Int = 48
	Public Const IC_FILES As Int = 49
	Public Const IC_COPY As Int = 50
	Public Const IC_REFRESH As Int = 51
	Public Const IC_UNDO As Int = 52
	Public Const IC_REDO As Int = 53
	Public Const IC_BOLD As Int = 54
	Public Const IC_ITALIC As Int = 55
	Public Const IC_ALIGN_LEFT As Int = 56
	Public Const IC_ALIGN_CENTER As Int = 57
	Public Const IC_ALIGN_RIGHT As Int = 58
	Public Const IC_ZOOM_IN As Int = 59
	Public Const IC_ZOOM_OUT As Int = 60
	Public Const IC_LOCK As Int = 62
	Public Const IC_BACKUP As Int = 63
	Public Const IC_CHECKLIST As Int = 64
	Public Const IC_PEOPLE As Int = 65
	Public Const IC_SHARE As Int = 66

	'Row of icons.png: the colour of the icon
	Public Const ROW_DARK As Int = 0
	Public Const ROW_WHITE As Int = 1
	Public Const ROW_RED As Int = 2
	Public Const ROW_SALMON As Int = 3
	Public Const ROW_GREY As Int = 4
	'This row has the coloured icons: PPTX, DOCX, HTML, XLSX, full star, red bin, PDF, ZIP, PNG
	Public Const ROW_COLOR As Int = 5
	Public Const COLOR_STAR As Int = 4
	Public Const COLOR_TRASH As Int = 5

	'Latest version published on GitHub. The tag must be like v1.0.0
	Public Const STORE_PAGE As String = "https://apps.microsoft.com/detail/9N2V5Q7NDNPV"
	Public Const PLAY_PAGE As String = "https://play.google.com/store/apps/details?id=mz.lotedoc.app"
	Public Const PRIVACY_PAGE As String = "https://abdullcadre.github.io/lotedoc/en/privacy.html"
	Public Const PRIVACY_PAGE_PT As String = "https://abdullcadre.github.io/lotedoc/privacidade.html"
	Public Const RELEASES_PAGE As String = "https://github.com/abdullcadre/LoteDoc/releases/latest"
	Public Const RELEASES_FILES As String = "https://github.com/abdullcadre/LoteDoc/releases/download/"
	Public Const EDGE_PAGE As String = "https://www.microsoft.com/edge/download"
	Public Const LIBREOFFICE_PAGE As String = "https://www.libreoffice.org/download/"
	Public Const AUTHOR_NAME As String = "Abdul Cadre"
	Public Const AUTHOR_SITE As String = "https://abdullcadre.github.io/"
	Public Const AUTHOR_LINKEDIN As String = "https://www.linkedin.com/in/abdullcadre"
	Public Const AUTHOR_EMAIL As String = "abdullcadre@gmail.com"
End Sub

Public Sub Apply (UseDark As Boolean)
	Dark = UseDark
	If Dark Then
		Background = 0xFF16191D
		SideBack = 0xFF1D2125
		Surface = 0xFF282D33
		SurfaceSoft = 0xFF333940
		SurfaceHover = 0xFF3E454D
		Line = 0xFF3B4249
		TextMain = 0xFFF5F6F7
		TextMuted = 0xFFB1B8C0
		Accent = 0xFFFF7A45
		AccentSoft = 0xFF42322C
		AccentSoftHover = 0xFF523C33
		Success = 0xFF5FD08B
		Warning = 0xFFFFC163
		DangerSoft = 0xFF4A2E2A
		RowText = ROW_WHITE
		RowAccent = ROW_SALMON
	Else
		Background = 0xFFF5F5FA
		SideBack = 0xFFFFFFFF
		Surface = 0xFFFFFFFF
		SurfaceSoft = 0xFFF3F3F6
		SurfaceHover = 0xFFE9E9F1
		Line = 0xFFE3E3EC
		TextMain = 0xFF26262B
		TextMuted = 0xFF5F5F6B
		Accent = 0xFFCF3318
		AccentSoft = 0xFFFFE9E4
		AccentSoftHover = 0xFFFFDAD1
		Success = 0xFF13793B
		Warning = 0xFF945200
		DangerSoft = 0xFFFDE7E4
		RowText = ROW_DARK
		RowAccent = ROW_RED
	End If
End Sub

'Pastel background of each file format.
Public Sub FormatTile (Format As String) As Int
	Dim c As Int
	Select Format
		Case "PPTX"
			c = 0xFFFFF0EC
			If Dark Then c = 0xFF3D3431
		Case "DOCX"
			c = 0xFFEBF4FF
			If Dark Then c = 0xFF2C3745
		Case "HTML"
			c = 0xFFF2ECFF
			If Dark Then c = 0xFF383547
		Case "PDF"
			c = 0xFFFDECEA
			If Dark Then c = 0xFF40312F
		Case "ZIP"
			c = 0xFFFFF6E3
			If Dark Then c = 0xFF3C372D
		Case Else
			c = 0xFFEAFCF0
			If Dark Then c = 0xFF2C3C35
	End Select
	Return c
End Sub
