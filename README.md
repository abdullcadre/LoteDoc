<p align="center">
  <a href="https://abdullcadre.github.io/"><img src="docs/images/banner.png" alt="LoteDoc: one template, one spreadsheet, every document. Offline. By Abdul Cadre." width="100%"></a>
</p>

<p align="center">
  Created by <a href="https://abdullcadre.github.io/"><strong>Abdul Cadre</strong></a>, software developer, lecturer and ICT trainer in Mozambique<br>
  <a href="https://abdullcadre.github.io/">Portfolio</a> &middot; <a href="https://www.linkedin.com/in/abdullcadre">LinkedIn</a> &middot; <a href="mailto:abdullcadre@gmail.com">Email</a>
</p>

# LoteDoc

LoteDoc fills in certificates, letters, invitations, statements and badges in bulk. You choose a template, choose an Excel list, and it produces one finished document per person. It is designed to work without an internet connection.

The name comes from the Portuguese *lote* (batch) and *documento* (document). The interface is in Portuguese or English, with a light and a dark theme.

> **Project status: in development, version 0.4.0.**
> Working now: LoteDoc reads the Excel list, checks the data and creates one PowerPoint, Word or HTML file per person, with a history of past batches. Template texts can be edited inside the app. PDF output, preview and printing are not ready yet, and there is no installable version.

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
    D --> E[Preview]
    E --> F[Save<br/>files or ZIP]
    E --> G[Print<br/>in bulk]
    D --> H[(History<br/>SQLite)]
```

1. **Template.** Pick an included template or import your own. Placeholders such as `{{nome}}` mark where the data goes.
2. **Data.** Load the Excel list. Correct cells, add rows, and tick or untick people. Missing data is flagged before anything is generated.
3. **Preview.** Go through the generated PDFs one by one.
4. **Save.** Choose the folder, the formats, separate files or a ZIP, and how files are named.
5. **Print.** Send everyone, a selection or a range to the printer.

This is the complete plan. Version 0.4.0 covers steps 1 and 2, except editing cells and adding rows, and saves the finished documents in the template's own format. See [Features](#features) for the rest.

## Screens

### In the app now

The home screen is shown at the top of this page. Text may look slightly different on your computer, because the app uses the system font.

**Template library.** Show templates as cards or as a list and filter them by format. The menu on each one lets you use, edit, open, duplicate or mark it as a favourite.

![Template library with the menu open](docs/images/template-library.png)

**Template editor.** Change any text without leaving the app and insert fields with a click. The formatting is kept. To change images, colours or layout, *Open in PowerPoint* or *Open in Word* opens the same file there, and LoteDoc uses the saved version.

![Template text editor](docs/images/template-editor.png)

**Current batch.** Shows which data was found in the Excel file. Anything missing there, such as the institution or who signs, is typed once for everyone and remembered for the next batch.

![Current batch](docs/images/new-batch.png)

**History.** Open the folder of any past batch, or remove it from the list.

![History](docs/images/history.png)

**Settings.** Language, theme and folder.

![Settings](docs/images/settings.png)

**Dark theme.**

![Home screen in the dark theme](docs/images/dark-theme.png)

**About.**

![About screen](docs/images/about.png)

### Planned screens

These come from the first prototype. The finished screens will use the current look.

### Preview

![Preview of the generated documents](docs/images/preview.png)

### Save

File names are built from the fields you choose, for example `Ana_Macuácua_Informática.pdf`.

![Save options](docs/images/export.png)

### Bulk printing

![Bulk printing](docs/images/batch-print.png)

## Features

The last column shows whether a feature already works, or the version it is planned for.

| Feature | What it does | Status |
|---|---|:---:|
| Modern window | Own minimise, maximise and close buttons, resizable from the edges | Working |
| Drag and drop | Drop templates and Excel files on the window | Working |
| Template library | Import, filter, duplicate, favourites and delete | Working |
| Template editing | Edit texts and insert fields in the app, or open the file in its own program | Working |
| Language and theme | Portuguese or English, light or dark | Working |
| PPTX, DOCX and HTML templates | The same placeholders work in all three formats | Working |
| Excel import | Reads the list and lets you tick and untick people | Working |
| Data checks | Flags missing values and placeholders without data | Working |
| Editing the list | Correct, add and remove people inside the app | 1.0 |
| Repeated names | Warns when the same person appears twice | 1.0 |
| PDF generation and preview | One PDF per person, viewable before saving | 1.0 |
| Save options | PDF, PNG or ZIP. Editable files already work | 1.0 |
| File naming | Choose which fields make up the name. For now it is always name and course | 1.0 |
| History | Lists past batches and opens their folders | Working |
| Drafts | Save unfinished work and continue later | 1.1 |
| Bulk printing | Ranges, copies, documents per sheet, test page, pause | 1.1 |
| Delivery list | A printed list of names with space for signatures | 1.1 |
| Recycle bin | Recover deleted batches and drafts | 1.1 |
| Registration numbers | Automatic numbering of issued documents, such as `2026-001` | Working |
| PIN and backups | Protects and preserves local data | 1.2 |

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

Each one was filled with a short name and a very long name, then converted to PDF with LibreOffice or Chrome. All of them stayed on one page. People's names in the examples are fictitious.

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
| Ana Macuácua | Informática | Jornadas Científicas | 24 de Dezembro de 2026 |
| Belmiro Sitoe | Biologia | Jornadas Científicas | 24 de Dezembro de 2026 |

Titles may have capitals, spaces and accents: *Carga Horária* matches `{{carga_horaria}}`. Dates can be real Excel dates, which are written out in Portuguese (5 de Março de 2026), or text, which is kept as typed. The file must be `.xlsx`, without a password.

## Platforms

Windows is the main version. The Android app is planned as a companion and will be published on Google Play later.

| | Windows (EXE) | Android (APK, Google Play) |
|---|:---:|:---:|
| Fill in PPTX, DOCX and HTML | Working | Planned |
| Edit the participant list | Planned | Planned |
| HTML to PDF, offline | Planned | Planned |
| PPTX and DOCX to PDF, offline | Planned | Not available |
| Bulk printing | Planned | Limited |
| History | Working | Planned |

Android has no offline converter equivalent to LibreOffice or Microsoft Office, so PDF output on the phone relies on HTML templates.

## Colours

| Use | Light | Dark |
|---|---|---|
| Main button | `#DE3A1F` | `#DE3A1F` |
| Accent text | `#CF3318` | `#FF8A6B` |
| Accent background | `#FFE9E4` | `#3A231E` |
| Background | `#F5F5FA` | `#0F1012` |
| Cards | `#FFFFFF` | `#1C1E22` |
| Text | `#26262B` | `#F4F4F6` |

PowerPoint, Word, HTML and Excel use `#F0512F` `#3B7DED` `#8450E8` `#1FA855`.

The interface colours are set in `Theme.bas`.

## Technology

| Part | Choice |
|---|---|
| Desktop app | [B4J](https://www.b4x.com/b4j.html) |
| Android app | [B4A](https://www.b4x.com/b4a.html) |
| Shared code | B4XPages |
| Local data | SQLite |
| HTML to PDF on Windows | Microsoft Edge, run in the background |
| PPTX and DOCX to PDF on Windows | LibreOffice or Microsoft Office, already installed on the computer |

## Repository structure

```text
LoteDoc/
├── LoteDoc/                  B4X source code
│   ├── B4XMainPage.bas       Title bar, side menu and file handling
│   ├── SecHome.bas           Home section
│   ├── SecBatch.bas          Current batch: files, data, participants, progress
│   ├── SecTemplates.bas      Template library section
│   ├── SecEditor.bas         Template text editor
│   ├── SecHistory.bas        History section
│   ├── SecSettings.bas       Settings section
│   ├── SecAbout.bas          About section
│   ├── TemplateCards.bas     Template cards and their menu
│   ├── UIKit.bas             UI kit: text, icons, buttons, fields, menus
│   ├── Theme.bas             Light and dark colours, icon positions, version
│   ├── Lang.bas              Interface language
│   ├── Batch.bas             One batch: matches data to placeholders and generates
│   ├── Engine.bas            Reads Excel, fills and edits PPTX, DOCX and HTML
│   ├── Database.bas          SQLite access and database schema
│   ├── TemplateLibrary.bas   Template files: included and imported
│   ├── DesktopWindow.bas     Windows only: custom window, drag and drop
│   ├── B4J/LoteDoc.b4j       Windows project
│   ├── B4A/LoteDoc.b4a       Android project
│   ├── B4i/                  Created by the B4XPages template, not used
│   └── Shared Files/         Images shared by both apps
├── Assets/Icons/
│   ├── lotedoc.svg           App icon source
│   ├── windows/              ICO and PNG for the desktop app
│   ├── android/res/          Launcher icons, including adaptive and themed
│   ├── play-store/           Store icon and feature graphic
│   └── ui/                   Interface icons
├── Modelos/                  Included templates and the sample spreadsheet
└── docs/images/              Images used in this README
```

![App icon and interface icons](docs/images/icons.png)

## Building

The code is in English. Portuguese interface texts are in `Shared Files/lang_pt.txt`, one `English=Portuguese` pair per line.

**Run from source.** Open `LoteDoc/B4J/LoteDoc.b4j` in B4J and press *Run*. It needs the `jSQL` and `JavaObject` libraries and the SQLite JDBC driver, which come with B4J. During development the database is created in `LoteDoc/B4J/Objects/Data/`, and the finished documents go to `Documents` inside it unless you choose another folder.

The release builds are planned as follows:

**Windows (EXE).** In B4J, use *Project > Build Standalone Package*. This bundles the Java runtime, so users do not need to install Java. The program runs from its own folder.

**Android (APK).** Open `LoteDoc/B4A/LoteDoc.b4a` in B4A, select *Release*, and compile with the project's signing key.

**Google Play (AAB).** Google Play requires new apps to be uploaded as an Android App Bundle, so the store version is built as an AAB with the same signing key.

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
- [ ] PDF output and preview
- [ ] 1.0: templates, data, editing the list, preview and saving on Windows
- [ ] 1.1: drafts, bulk printing, delivery list and recycle bin
- [ ] 1.2: PIN and backups
- [ ] Portable Windows EXE
- [ ] Android APK
- [ ] Google Play release

## Privacy

LoteDoc is designed to keep participant data on the device, in a local SQLite file. It needs no account and no server. Do not commit real participant lists or generated documents to this repository.

## Author and ownership

Developed by **Abdul Cadre Hassamo**: [abdullcadre.github.io](https://abdullcadre.github.io/).

LoteDoc is being developed as an internal university tool. No open-source licence has been chosen, so please ask before reusing the code or templates.

The interface icons come from [Lucide](https://lucide.dev); their licence is in [`Assets/Icons/ui/LICENSE-lucide.txt`](Assets/Icons/ui/LICENSE-lucide.txt).
