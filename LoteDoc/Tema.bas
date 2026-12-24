B4A=true
Group=Default Group
ModulesStructureVersion=1
Type=StaticCode
Version=9.85
@EndOfDesignText@
'Cores, medidas e dados fixos do LoteDoc. Mudar aqui muda em todo o programa.
Sub Process_Globals
	Public Const VERSAO As String = "0.3.0"

	'Base
	Public Const COR_PRIMARIA As Int = 0xFF0E6B62
	Public Const COR_PRIMARIA_REALCE As Int = 0xFF14807A
	Public Const COR_ESCURA As Int = 0xFF0C2B29
	Public Const COR_DESTAQUE As Int = 0xFFF2B63C
	Public Const COR_DESTAQUE_REALCE As Int = 0xFFFFC95C
	Public Const COR_FUNDO As Int = 0xFFF3F8F8
	Public Const COR_CARTAO As Int = 0xFFFFFFFF
	Public Const COR_LINHA As Int = 0xFFD9E6E5
	Public Const COR_AGUA As Int = 0xFFDDF0EE
	Public Const COR_AGUA_REALCE As Int = 0xFFC9E6E3

	'Texto
	Public Const COR_TEXTO As Int = 0xFF14302E
	Public Const COR_TEXTO_SUAVE As Int = 0xFF435B58
	Public Const COR_TEXTO_CLARO As Int = 0xFFCBE3E0
	Public Const COR_BRANCO As Int = 0xFFFFFFFF

	'Estados
	Public Const COR_PERIGO As Int = 0xFF9C2F1B
	Public Const COR_ALERTA As Int = 0xFF8A4B00
	Public Const COR_PERIGO_FUNDO As Int = 0xFFFBE9E5
	Public Const COR_FECHAR As Int = 0xFFD9432F
	Public Const COR_SOMBRA As Int = 0x66000000
	Public Const TRANSPARENTE As Int = 0x00FFFFFF

	'Posição de cada ícone em icones.png (96 x 96 cada)
	Public Const IC_INICIO As Int = 0
	Public Const IC_LOTE As Int = 1
	Public Const IC_MODELOS As Int = 2
	Public Const IC_RASCUNHOS As Int = 3
	Public Const IC_HISTORICO As Int = 4
	Public Const IC_LIXO As Int = 5
	Public Const IC_DEFINICOES As Int = 6
	Public Const IC_AUTOR As Int = 7
	Public Const IC_MENU As Int = 8
	Public Const IC_MAIS As Int = 9
	Public Const IC_MINIMIZAR As Int = 10
	Public Const IC_MAXIMIZAR As Int = 11
	Public Const IC_RESTAURAR As Int = 12
	Public Const IC_FECHAR As Int = 13
	Public Const IC_CARREGAR As Int = 14
	Public Const IC_ESTRELA As Int = 16
	Public Const IC_ABRIR_FORA As Int = 19
	Public Const IC_CORREIO As Int = 20
	Public Const IC_SETA As Int = 21
	Public Const IC_MARCADO As Int = 24
	Public Const IC_CERTO As Int = 25
	Public Const IC_ALERTA As Int = 26
	Public Const IC_PASTA As Int = 27
	Public Const IC_GERAR As Int = 28

	'Linha de icones.png: a cor do ícone
	Public Const LINHA_ESCURA As Int = 0
	Public Const LINHA_BRANCA As Int = 1
	Public Const LINHA_PRIMARIA As Int = 2
	'A linha 3 tem os ícones a cores: PPTX, DOCX, HTML, XLSX, estrela cheia, lixo
	Public Const LINHA_CORES As Int = 3
	Public Const CORES_XLSX As Int = 3
	Public Const CORES_ESTRELA As Int = 4
	Public Const CORES_LIXO As Int = 5
	Public Const CORES_CARREGAR As Int = 6

	'Autor
	Public Const AUTOR_NOME As String = "Abdul Cadre"
	Public Const AUTOR_SITE As String = "https://abdullcadre.github.io/"
	Public Const AUTOR_LINKEDIN As String = "https://www.linkedin.com/in/abdullcadre"
	Public Const AUTOR_EMAIL As String = "abdullcadre@gmail.com"
End Sub
