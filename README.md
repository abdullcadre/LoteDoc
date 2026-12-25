<p align="center">
  <a href="https://abdullcadre.github.io/"><img src="docs/images/banner.png" alt="LoteDoc: one template, one spreadsheet, every document. Offline. By Abdul Cadre." width="100%"></a>
</p>

<p align="center">
  Created by <a href="https://abdullcadre.github.io/"><strong>Abdul Cadre</strong></a>, software developer, lecturer and ICT trainer in Mozambique<br>
  <a href="https://abdullcadre.github.io/">Portfolio</a> &middot; <a href="https://www.linkedin.com/in/abdullcadre">LinkedIn</a> &middot; <a href="mailto:abdullcadre@gmail.com">Email</a>
</p>

# LoteDoc

LoteDoc fills in certificates, letters, invitations, statements and badges in bulk. You choose a template, choose an Excel list, and it produces one finished document per person. It works without an internet connection; the only thing it asks the internet, when you open *About*, is whether there is a newer version.

The name comes from the Portuguese *lote* (batch) and *documento* (document). The interface is in Portuguese or English, with a light and a dark theme. The included templates are in Portuguese.

> **Project status: version 1.1.1 for Windows and Android. The Windows app is waiting for approval in the Microsoft Store.**
> Working now: LoteDoc reads the Excel list, lets you check and correct the data, and creates one PDF, PNG, PowerPoint, Word or HTML file per person, or a single PDF for everyone. Unfinished batches can be saved as drafts. Deleted templates and batches can be recovered. All the data can be copied to another computer. **[Download LoteDoc.exe for Windows](https://github.com/abdullcadre/LoteDoc/releases/latest/download/LoteDoc.exe)** and open it. There is nothing to install: LoteDoc makes the PDF files by itself, with the Microsoft Edge that comes with Windows. LibreOffice and Microsoft Office are optional.
>
> **[Download LoteDoc.apk for Android](https://github.com/abdullcadre/LoteDoc/releases/latest/download/LoteDoc.apk)** (Android 8 or later). See [Installing on Android](#installing-on-android).

![Home screen](docs/images/home.png)

## Contents

- [Why LoteDoc](#why-lotedoc)
- [How it works](#how-it-works)
- [Screens](#screens)
- [Features](#features)
- [Included templates](#included-templates)
- [Placeholders](#placeholders)
- [Preparing the Excel file](#preparing-the-excel-file)
- [Platforms](#platforms)
- [Installing on Android](#installing-on-android)
- [Colours](#colours)
- [Technology](#technology)
- [Repository structure](#repository-structure)
- [Building](#building)
- [Roadmap](#roadmap)
- [Privacy](#privacy)
- [Author and ownership](#author-and-ownership)

## Why LoteDoc

At many universities, certificates for conferences and training events are filled in by hand: open the model, type the name and course, save, repeat. This is slow and it lets spelling mistakes through.

Word's mail merge helps with some of this, but it does not work with PowerPoint models, and it does not produce one named file per person without macros. LoteDoc is meant to cover the whole job in one place: check the data, generate, preview, save, print and keep a record.

## How it works

```mermaid
flowchart LR
    A[Template<br/>PPTX, DOCX or HTML] --> C[Check placeholders<br/>against columns]
    B[Participants<br/>XLSX] --> C
    C --> D[Generate<br/>one document each]
    D --> E[List of<br/>documents]
    D --> F[Save<br/>files, one PDF or ZIP]
    E --> G[Print<br/>in bulk]
    D --> H[(History<br/>SQLite)]
```

1. **Files.** Choose a template and the Excel list. Placeholders such as `{{nome}}` mark where the data goes.
2. **Data.** Compare what the template expects with the columns in the Excel file, and choose another column where they differ. Correct, add, remove, tick or untick participants.
3. **Output.** Choose PDF, the template's own format, both or PNG pictures; separate files, one PDF or a ZIP; and how the files are named.
4. **Documents.** See everything that was created, open any file or print them all.

You can move freely between the steps that are already filled in.

## Screens

### In the app now

The home screen is shown at the top of this page. The pictures show the Windows app in English; the last one shows the Android app. Text may look slightly different on your computer, because the app uses the system font.

**Template library.** Show templates as cards or as a list, search them, and filter by favourites, your own or format. Imported templates get a thumbnail of their first page. The menu on each one lets you use, edit, open, duplicate or delete it.

![Template library with the menu open](docs/images/template-library.png)

**Template editor.** The page appears as it looks. Click a text to edit it, insert fields, and change bold, italic, size, alignment and colour, with undo and redo. The template only changes when you save. *List* shows every text in fields, including the ones on other pages. To change images or move things, *Open in PowerPoint* or *Open in Word* opens the same file there.

![Template editor with a text open](docs/images/template-editor.png)

**1. Files.** One button for each file. The template comes from the library or from the computer.

![Step 1, template and list](docs/images/step-1-files.png)

**2. Data.** Each field shows where its value comes from. Anything missing from the Excel file, such as the institution or who signs, is typed once for everyone and remembered.

People whose name appears more than once are marked, and LoteDoc asks before giving them two documents. Capitals and accents do not count.

![Step 2, participants](docs/images/step-2-participants.png)

![Step 2, fields](docs/images/step-2-data.png)

**3. Output.** *A single PDF* puts everyone in the same file, one after the other. *PNG* makes a picture of each page, at 192 pixels per inch.

![Step 3, format, destination and file names](docs/images/step-3-output.png)

**4. Documents.** Open any document, print them, or make the delivery list: a PDF with the names, the registration numbers and space for signatures, saved with the documents.

![Step 4, list of documents](docs/images/step-4-documents.png)

**Printing.** Choose which documents, how many copies and how many pages in each A4 sheet. LoteDoc joins them in one PDF and opens it, ready for Ctrl+P. Small pages, such as badges, keep their real size.

![Printing options](docs/images/print-options.png)

**Drafts.** *Save draft* keeps the template, the list, the corrections, the ticks and the output options. Continue later from the same step. Once the documents are generated, the batch moves to the history.

![Drafts](docs/images/drafts.png)

**History.** Each batch shows its folder, which opens with a click. The menu, also on right click, prints, hides or deletes it, or starts a new batch with the same template.

![History with the menu open](docs/images/history.png)

**Recycle bin.** Restore templates, batches and drafts, or delete them for good. The documents in the folder are only deleted if you tick that option.

![Recycle bin](docs/images/recycle-bin.png)

**Empty lists.** When there is nothing to show, the app says why and offers the next step: clear the search, see everything or start something new.

![Search without results](docs/images/empty-state.png)

**Settings.** Language, theme, folder, who makes the PDF files, PIN and copy of the data.

![Settings](docs/images/settings.png)

**PIN.** Optional. LoteDoc asks for it when it opens. When you set it, a recovery code appears once; write it down, because it is the only way in if you forget the PIN. The PIN keeps other people out of the app, but the files in the `Data` folder are not encrypted.

![Screen that asks for the PIN](docs/images/lock.png)

**Copy of your data.** *Save copy* puts the templates, drafts, history and settings in one ZIP file, and the generated documents too if you want. *Restore* brings them back on this or another computer. Before replacing anything, it keeps what was there in the `Data` folder. The PIN and the documents folder of the computer do not change.

**Dark theme.**

![Home screen in the dark theme](docs/images/dark-theme.png)

**About.**

![About screen](docs/images/about.png)

**On the phone.** The same four steps, in one column. *Share* sends the documents to other apps.

![Android app: files, participants, documents and a finished certificate](docs/images/android.png)

## Features

The last column shows whether a feature already works, or the version it is planned for.

| Feature | What it does | Status |
|---|---|:---:|
| Modern window | Own minimise, maximise and close buttons, resizable from the edges | Working |
| Drag and drop | Drop templates and Excel files on the window | Working |
| Template library | Import, thumbnails, favourites, duplicate and delete | Working |
| Lists | Search, filter, tick with Shift, invert and act on several items | Working |
| Empty states | Explain why a list is empty and what to do next | Working |
| Template editing | Click the texts on the page to edit them, insert fields and change their look, with undo; or open the file in its own program | Working |
| Language and theme | Portuguese or English, light or dark | Working |
| PPTX, DOCX and HTML templates | The same placeholders work in all three formats | Working |
| Excel import | Reads the list and matches its columns to the template | Working |
| Data checks | Flags missing values and placeholders without data | Working |
| Editing the list | Correct, add, remove, tick and untick people | Working |
| Repeated names | Marks names that appear more than once and asks before continuing | Working |
| PDF output | One PDF per person, without LibreOffice or Microsoft Office, opened in the PDF viewer of the computer | Working |
| Save options | PDF, editable file or both; separate files, one PDF or a ZIP | Working |
| Images | PNG picture of each page | Working |
| File naming | Built from any field, for example name, course and number | Working |
| History | Open, print, hide or delete past batches, and open their folder | Working |
| Drafts | Save unfinished work and continue later | Working |
| Print all | Joins the documents in one PDF for printing, with copies and 1, 2 or 4 pages in each sheet | Working |
| Updates | *About* says whether there is a newer version. *Update* downloads and installs it; a click on the version opens its page | Working |
| Confirmation | Asks before closing, deleting or losing work | Working |
| Delivery list | A list of names with space for signatures, in PDF | Working |
| Recycle bin | Recover deleted templates, batches and drafts | Working |
| Registration numbers | Automatic numbering of issued documents, such as `2026-001` | Working |
| PIN | Asked when the app opens, with a recovery code | Working |
| Copy of the data | Saves everything in one file and restores it | Working |

## Included templates

![The nine included templates](docs/images/included-templates.png)

| File | Format | Page |
|---|---|---|
| [`certificado_participacao.pptx`](Modelos/PowerPoint/certificado_participacao.pptx) | PowerPoint | A4 landscape |
| [`certificado_orador.pptx`](Modelos/PowerPoint/certificado_orador.pptx) | PowerPoint | A4 landscape |
| [`mencao_honrosa.pptx`](Modelos/PowerPoint/mencao_honrosa.pptx) | PowerPoint | A4 landscape |
| [`carta_convite.docx`](Modelos/Word/carta_convite.docx) | Word | A4 portrait |
| [`declaracao_presenca.docx`](Modelos/Word/declaracao_presenca.docx) | Word | A4 portrait |
| [`comunicado.docx`](Modelos/Word/comunicado.docx) | Word | A4 portrait |
| [`convite_cerimonia.html`](Modelos/HTML/convite_cerimonia.html) | HTML | A5 landscape |
| [`certificado_formacao.html`](Modelos/HTML/certificado_formacao.html) | HTML | A4 landscape |
| [`cracha_participante.html`](Modelos/HTML/cracha_participante.html) | HTML | 90 × 130 mm |

Each one was filled with a short name and a very long name, then converted to PDF. All of them stayed on one page. The names in the examples are used only for demonstration.

## Placeholders

| Source | Placeholders |
|---|---|
| Excel columns | `{{nome}}` `{{curso}}` `{{evento}}` `{{data}}` `{{hora}}` `{{local}}` `{{carga_horaria}}` `{{assunto}}` `{{mensagem}}` |
| Excel, or typed once for everyone | `{{instituicao}}` `{{departamento}}` `{{endereco}}` `{{responsavel}}` `{{cargo}}` `{{local_emissao}}` |
| Automatic | `{{numero}}` (registration number), `{{data_emissao}}` (issue date) |

To make your own template:

- Use lower case, with no spaces or accents inside the braces.
- Office sometimes splits a placeholder into pieces internally. LoteDoc joins them again.
- The final text takes the formatting of the first letter of the placeholder.
- Leave room for long names.
- In HTML templates, keep images and fonts beside the file or inside it, so they load offline.

## Preparing the Excel file

Start from [`participantes_exemplo.xlsx`](Modelos/participantes_exemplo.xlsx). The first row holds the column titles, and each row after it is one person. Only the columns your template uses are needed.

| nome | curso | evento | data |
|---|---|---|---|
| Abdul Cadre | Informática | Jornadas Científicas | 24 de Dezembro de 2026 |
| Momed Hassamo | Gestão | Jornadas Científicas | 24 de Dezembro de 2026 |

Titles may have capitals, spaces and accents: *Carga Horária* matches `{{carga_horaria}}`. Dates can be real Excel dates, which are written out in Portuguese (5 de Março de 2026), or text, which is kept as typed. The file must be `.xlsx`, without a password.

## Platforms

Windows is the main version. The Android app shares most of its code and makes the documents on the phone itself, also without internet.

| | Windows (EXE) | Android (APK) |
|---|:---:|:---:|
| Fill in PPTX, DOCX and HTML | Working | Working |
| Edit the participant list | Working | Working |
| PDF and PNG, offline | Working | Working |
| Print, and delivery list | Working | Working |
| Share, and save in Downloads | Not needed: the files are in a folder | Working |
| Drafts, history, recycle bin and PIN | Working | Working |
| Edit the texts of a template | On the page | In a list |
| Copy of the data | Working | Not available |
| Check for updates | Working | Not available |

The Android app needs Android 8 or later. Saving in *Downloads* needs Android 10; on Android 8 and 9, use *Share*.

## Installing on Android

1. On the phone, download [`LoteDoc.apk`](https://github.com/abdullcadre/LoteDoc/releases/latest/download/LoteDoc.apk) and open it.
2. Android asks for permission to install apps from the browser, because LoteDoc is not on Google Play yet. Allow it and choose *Install*.
3. To update, download the new `LoteDoc.apk` and install it over the old one. The batches and templates stay.

The app asks for no permissions, not even the internet: it only reads the files that you choose. Uninstalling it deletes the templates, drafts and history kept in the app, so first share or save in *Downloads* the documents that you need. On the phone, *About* does not check for new versions; see the [releases page](https://github.com/abdullcadre/LoteDoc/releases).

## Colours

| Use | Light | Dark |
|---|---|---|
| Main button | `#DE3A1F` | `#DE3A1F` |
| Accent text | `#CF3318` | `#FF7A45` |
| Accent background | `#FFE9E4` | `#42322C` |
| Background | `#F5F5FA` | `#16191D` |
| Cards | `#FFFFFF` | `#282D33` |
| Text | `#26262B` | `#F5F6F7` |

PowerPoint, Word, HTML and Excel use `#F0512F` `#3B7DED` `#8450E8` `#1FA855`.

The interface colours are set in `Theme.bas`.

## Technology

| Part | Choice |
|---|---|
| Desktop app | [B4J](https://www.b4x.com/b4j.html) |
| Android app | [B4A](https://www.b4x.com/b4a.html) |
| Shared code | B4XPages |
| Local data | SQLite |
| PDF and PNG on Android | LoteDoc draws the pages (`OfficePages.bas`) and the WebView of Android turns them into PDF or PNG |
| HTML to PDF on Windows | Microsoft Edge, run in the background |
| PPTX and DOCX to PDF on Windows | LoteDoc draws the pages (`OfficePages.bas`) and Edge saves them as PDF. LibreOffice or Microsoft Office are only used if chosen in *Settings* |

### PDF from PowerPoint and Word

*Settings > PDF* has two choices:

- **LoteDoc** (default). Never uses another program.
- **Automatic.** Uses LibreOffice or Microsoft Office when they are installed, and LoteDoc itself when they are not or when they fail.

LoteDoc draws text, shapes, pictures, tables, lists, columns of tabs, headers, footers and page numbers. It does not draw charts, SmartArt diagrams or EMF and WMF pictures. When a template has one of these, it warns before generating. A font that is not installed on the computer is replaced by another, as in any program.

The visual editor and the thumbnails are drawn by LoteDoc even in *Automatic*, because LibreOffice takes longer to open; there, LibreOffice only draws the templates that LoteDoc cannot. While you work on templates, an Edge without a window stays open in the background, so each change appears quickly. It closes after three minutes without use, or with LoteDoc. Pages already drawn are kept in `Data`, so a template opens at once the second time. If the page cannot be drawn, the editor opens in *List*.

## Repository structure

```text
LoteDoc/
├── LoteDoc/                  B4X source code
│   ├── B4XMainPage.bas       Title bar, side menu and file handling
│   ├── SecHome.bas           Home section
│   ├── SecBatch.bas          Current batch, in four steps
│   ├── SecDocuments.bas      Generated documents: open and print
│   ├── SecTemplates.bas      Template library section
│   ├── SecEditor.bas         Template editor
│   ├── SecDrafts.bas         Drafts section
│   ├── SecHistory.bas        History section
│   ├── SecTrash.bas          Recycle bin section
│   ├── SecSettings.bas       Settings section
│   ├── SecAbout.bas          About section
│   ├── TemplateCards.bas     Template cards and their menu
│   ├── DataList.bas          List with search, filters, ticks and actions
│   ├── UIKit.bas             UI kit: text, icons, buttons, fields, menus
│   ├── Theme.bas             Light and dark colours, icon positions, version
│   ├── Lang.bas              Interface language
│   ├── Batch.bas             One batch: matches data to placeholders and generates
│   ├── Engine.bas            Reads Excel, fills and edits PPTX, DOCX and HTML
│   ├── PdfTools.bas          Windows only: converts to PDF and PNG with Edge
│   ├── OfficePages.bas       Draws the pages of PPTX and DOCX files, for the PDF
│   ├── PdfJoiner.bas         Joins and splits PDF files
│   ├── PrintJob.bas          Printing options; joins documents in one PDF
│   ├── DeliveryList.bas      List of people with space for signatures
│   ├── PinLock.bas           PIN: set, ask and recover
│   ├── BackupTool.bas        Windows only: saves and restores a copy of the data
│   ├── DocumentStore.bas     Finds and deletes the documents of a batch
│   ├── Database.bas          SQLite access and database schema
│   ├── TemplateLibrary.bas   Template files: included and imported
│   ├── UpdateCheck.bas       Windows only: asks GitHub for the latest version
│   ├── DesktopWindow.bas     Windows only: custom window, drag and drop
│   ├── B4J/LoteDoc.b4j       Windows project
│   ├── B4J/brand-exe.ps1     After the build: icon, ZIP and single LoteDoc.exe
│   ├── B4J/portable.cs       Source of the single LoteDoc.exe
│   ├── B4J/installer.iss     Windows installer, made with Inno Setup
│   ├── B4J/store-msix.ps1    Package for the Microsoft Store
│   ├── B4J/store/            Manifest and icons of that package
│   ├── B4A/LoteDoc.b4a       Android project
│   ├── B4A/PdfTools.bas      Android only: PDF and PNG with the WebView
│   ├── B4A/PhoneTools.bas    Android only: choose, open, share, save and print files
│   ├── B4A/capture-store.ps1 Takes the phone screenshots for Google Play
│   ├── B4A/Files/            Android files, including the fonts
│   ├── B4i/                  Created by the B4XPages template, not used
│   └── Shared Files/         Images shared by both apps
├── Assets/Icons/
│   ├── lotedoc.svg           App icon source
│   ├── windows/              ICO and PNG for the desktop app
│   ├── android/res/          Launcher icons, including adaptive and themed
│   ├── play-store/           Store icon, feature graphic and phone screenshots
│   ├── microsoft-store/      Store logo, poster and screenshots
│   └── ui/                   Interface icons
├── Modelos/                  Included templates and the sample spreadsheet
└── docs/
    ├── google-play.md        Texts and answers for the Google Play listing
    └── images/               Images used in this README
```

![App icon and interface icons](docs/images/icons.png)

## Building

The code is in English. Portuguese interface texts are in `Shared Files/lang_pt.txt`, one `English=Portuguese` pair per line.

**Run from source.** Open `LoteDoc/B4J/LoteDoc.b4j` in B4J and press *Run*. It needs the `jSQL` and `JavaObject` libraries and the SQLite JDBC driver, which come with B4J. During development the database is created in `LoteDoc/B4J/Objects/Data/`, and the finished documents go to `Documents` inside it unless you choose another folder.

The release builds are made as follows:

**Windows (EXE).** In B4J, use *Project > Build Standalone Package*. This bundles the Java runtime, so users do not need to install Java. The result is in `LoteDoc/B4J/Objects/temp/build`: the whole folder is the program, not only `LoteDoc.exe`. After the build, B4J runs [`brand-exe.ps1`](LoteDoc/B4J/brand-exe.ps1), which puts the LoteDoc icon, name and version in `bin/LoteDoc.exe`; without it Windows would show that program as Java.

**Publishing a version on GitHub.**

1. Change `APP_VERSION` in `Theme.bas`, for example to `1.0.0`, then commit and push.
2. Build the package. The same script then creates two files in a folder with the number of the version, such as `LoteDoc/B4J/Objects/1.0.0`, without your own data: `LoteDoc.exe`, the whole program in one file, and `LoteDoc-1.0.0-windows.zip`, the same program as a folder.
3. On GitHub, open *Releases > Draft a new release*. Create the tag `v1.0.0`, with the same number as `APP_VERSION`.
4. Attach `LoteDoc.exe`, the ZIP and the Android app, `LoteDoc/B4A/Objects/LoteDoc.apk`, wait for all of them to finish uploading, leave *Set as a pre-release* unticked and publish.

GitHub always adds *Source code* by itself; the program is only there if you attach it. Keep the names `LoteDoc.exe` and `LoteDoc.apk`, because the download links at the top of this page use them. Every release needs both files, or the link of the missing one stops working.

The same can be done in the terminal, in the folder of the repository, with the [GitHub CLI](https://cli.github.com):

```powershell
gh release create v1.0.0 "LoteDoc\B4J\Objects\1.0.0\LoteDoc.exe" "LoteDoc\B4A\Objects\LoteDoc.apk" --title "LoteDoc 1.0.0" --generate-notes
```

The first time it opens, `LoteDoc.exe` puts the program in a folder called `LoteDoc Portable` beside itself. The batches and templates stay there, so move or copy the two together. To update, use *About > Update*, which downloads the new `LoteDoc.exe`, closes LoteDoc, replaces the program and opens it again. It is also possible to open the new file in the same place by hand.

The app compares its own `APP_VERSION` with the tag of the latest release, and *Update* downloads the `LoteDoc.exe` attached to it. Each new version therefore needs its own release and tag; replacing the file of an old release warns nobody. The repository must be public, because the app does not sign in. To update the ZIP version, close LoteDoc and extract the new ZIP over the same folder; the `bin/Data` folder, with the batches and templates, is kept.

**Windows installer (optional).** After the build, open [`installer.iss`](LoteDoc/B4J/installer.iss) in [Inno Setup](https://jrsoftware.org/isdl.php) and choose *Build > Compile*. It creates `LoteDoc-1.0.0-setup.exe` in the folder of the version. It installs LoteDoc for the current user, without the administrator password, with shortcuts and an uninstaller that asks before deleting any data. It can be attached to the release, but `LoteDoc.exe` must be there too, because *About > Update* downloads that file.

**Microsoft Store (MSIX).** After the build, run [`store-msix.ps1`](LoteDoc/B4J/store-msix.ps1) in PowerShell, in the `LoteDoc/B4J` folder:

```powershell
powershell -ExecutionPolicy Bypass -File store-msix.ps1 -Test
```

The first time, it downloads the packaging tools of Microsoft. It creates `LoteDoc-<version>-store.msix` in the folder of the version, to upload in Partner Center, where Microsoft signs it. With `-Test`, it also installs the app on the computer, which needs the *Developer Mode* of Windows; `-Remove` takes it away, with what was saved in it.

The Store version is the same program with a small file, `store.txt`, that changes three things: the data goes to the folder that Windows gives to the app, the documents go to `Documents\LoteDoc`, and the Store updates LoteDoc instead of the *Update* button. Uninstalling it deletes the data but not the documents, so save a copy in *Settings* first.

**Android (APK).** Open `LoteDoc/B4A/LoteDoc.b4a` in B4A, select *Release* and compile with the project's signing key. Use *Release* also for tests, because the part that shares files with other apps may not work in *Debug*. It needs the `SQL` and `JavaObject` libraries, which come with B4A. The result is `LoteDoc/B4A/Objects/LoteDoc.apk`.

Before each new version, change `VersionName` and increase `VersionCode` in the project, and always use the same signing key: Android refuses an update signed with another one.

**Google Play (AAB).** Google Play requires new apps to be uploaded as an Android App Bundle, so the store version is built as an AAB with the same signing key, with *Project > Build App Bundle*. The texts, images and answers for the store are in [`google-play.md`](docs/google-play.md).

Keep the signing key and its password backed up outside this repository. `.gitignore` already excludes key files.

## Roadmap

- [x] Interface design and interactive prototype
- [x] Nine templates and a sample spreadsheet
- [x] App, store and interface icons
- [x] B4XPages project for B4J and B4A
- [x] App window, side menu and database (0.1.0)
- [x] UI kit, modern window, template library and drag and drop (0.2.0)
- [x] Generation engine, Excel import, history and settings (0.3.0)
- [x] New look, dark theme, two languages and template editor (0.4.0)
- [x] Four-step batch, PDF, ZIP, file names and print all (0.5.0)
- [x] Search, filters and selection in every list, recycle bin, thumbnails and single PDF (0.6.0)
- [x] New empty states, with the next step (0.6.1)
- [x] Drafts (0.7.0)
- [x] Visual template editor (0.8.0)
- [x] Check for new versions (0.9.0)
- [x] Update from inside the app (0.9.3)
- [x] PDF from PowerPoint and Word without LibreOffice (0.10.0)
- [x] Faster template editor (0.10.1)
- [x] LoteDoc makes the PDF by default (0.10.2)
- [x] Repeated names and PNG images (1.0.0)
- [x] Delivery list and printing options (1.0.0)
- [x] PIN and copy of the data (1.0.0)
- [x] Portable Windows EXE (0.9.2)
- [x] Android app: documents made on the phone, sharing and printing (1.1.0)
- [x] Android APK tested on a phone and published on GitHub (1.1.1)
- [x] Package for the Microsoft Store (1.1.1)
- [ ] Microsoft Store release (sent for certification)
- [ ] Google Play release

## Privacy

LoteDoc is designed to keep participant data on the device, in a local SQLite file. It needs no account and no server. *About* asks GitHub for the number of the latest version and sends no user data. Do not commit real participant lists or generated documents to this repository.

The full text is in the [privacy policy](PRIVACY.md).

## Author and ownership

Developed by **Abdul Cadre Hassamo**: [abdullcadre.github.io](https://abdullcadre.github.io/).

LoteDoc is being developed as an internal university tool. No open-source licence has been chosen, so please ask before reusing the code or templates.

The Android app includes the fonts Carlito, Liberation Sans and Liberation Serif (SIL Open Font License 1.1) and Caladea (Apache License 2.0), which have the same widths as Calibri, Arial, Times New Roman and Cambria.

The interface icons come from [Lucide](https://lucide.dev); their licence is in [`Assets/Icons/ui/LICENSE-lucide.txt`](Assets/Icons/ui/LICENSE-lucide.txt).
