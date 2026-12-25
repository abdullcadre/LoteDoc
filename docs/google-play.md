# LoteDoc on Google Play

Texts, images and answers for Play Console. Package: `mz.lotedoc.app`.

## Images

They are in [`Assets/Icons/play-store`](../Assets/Icons/play-store).

| Image | File | Size |
|---|---|---|
| App icon | `icon-512.png` | 512 × 512, 32-bit PNG |
| Feature graphic | `feature-graphic-1024x500.png` | 1024 × 500, PNG without transparency |
| Phone screenshots | `phone-1.png` to `phone-8.png` | 1080 × 1920 |

To take the screenshots, connect the phone and run [`capture-store.ps1`](../LoteDoc/B4A/capture-store.ps1). It asks for one screen at a time and saves the originals in `phone-raw`.

### Alt text

| Image | Text |
|---|---|
| App icon | LoteDoc icon: three stacked sheets of paper on a red background |
| Feature graphic | The words One list, every document, beside a certificate, a speaker certificate and an invitation |
| 1 Home | Home screen with the button to choose files and the template library |
| 2 Files | Step 1: a certificate template and an Excel list chosen |
| 3 People | Step 2: the list of participants, each one ticked and ready |
| 4 Output | Step 3: format, how to save and the names of the files |
| 5 Documents | Step 4: the finished documents, ready to share, save or print |
| 6 Certificate | A finished certificate of participation, open as a PDF |
| 7 Templates | Template library with certificates, letters and invitations |
| 8 Dark | Home screen in the dark theme |

## English (United States), en-US

**App name**

```text
LoteDoc: Certificates in Bulk
```

**Short description**

```text
Fill in certificates, letters and invitations from an Excel list, offline.
```

**Full description**

```text
LoteDoc fills in certificates, letters, invitations, statements and badges for a whole list of people. Choose a template, choose an Excel list, and get one finished document per person. Everything is made on your phone, without the internet.

HOW IT WORKS
1. Files: choose a template and your Excel list.
2. Data: check the names, correct mistakes and tick who gets a document.
3. Output: PDF, PNG or the format of the template, in separate files, one PDF or a ZIP.
4. Documents: open, share, save in Downloads or print.

WHAT YOU CAN DO
• Use your own templates in PowerPoint (PPTX), Word (DOCX) or HTML. Write {{nome}} where the name goes.
• Start with nine included templates, in Portuguese: certificates, letters, invitations, a notice and a badge.
• Number the documents automatically, for example 2026-001.
• Name the files from any column, such as name and course.
• See repeated names and missing data before you generate.
• Make a delivery list with space for signatures.
• Save drafts, and open past batches again in the history.
• Recover deleted templates and batches from the recycle bin.
• Change the texts of a template on the phone.
• Protect the app with an optional PIN.

YOUR LISTS STAY WITH YOU
LoteDoc has no account and no advertising, and it asks for no permissions, not even the internet. Your lists and documents only leave the phone if you share them.

GOOD TO KNOW
• The Excel file must be .xlsx, without a password. The first row has the column titles.
• Charts, SmartArt and EMF or WMF pictures in a template are not drawn. LoteDoc warns you first.
• The app is in English and Portuguese, with a light and a dark theme.

Questions or problems: abdullcadre@gmail.com
```

## Portuguese (Portugal), pt-PT

**App name**

```text
LoteDoc: Certificados em Lote
```

**Short description**

```text
Preencha certificados, cartas e convites a partir de uma lista Excel, offline.
```

**Full description**

```text
O LoteDoc preenche certificados, cartas, convites, declarações e crachás para uma lista inteira de pessoas. Escolha um modelo, escolha a lista em Excel e obtenha um documento pronto por pessoa. Tudo é feito no telemóvel, sem internet.

COMO FUNCIONA
1. Ficheiros: escolha um modelo e a sua lista em Excel.
2. Dados: confira os nomes, corrija erros e marque quem recebe documento.
3. Saída: PDF, PNG ou o formato do modelo, em ficheiros separados, num só PDF ou num ZIP.
4. Documentos: abra, partilhe, guarde em Transferências ou imprima.

O QUE PODE FAZER
• Usar os seus modelos em PowerPoint (PPTX), Word (DOCX) ou HTML. Escreva {{nome}} onde entra o nome.
• Começar com nove modelos incluídos: certificados, cartas, convites, um comunicado e um crachá.
• Numerar os documentos automaticamente, por exemplo 2026-001.
• Dar nome aos ficheiros a partir de qualquer coluna, como nome e curso.
• Ver nomes repetidos e dados em falta antes de gerar.
• Fazer a lista de entrega, com espaço para assinar.
• Guardar rascunhos e voltar a abrir lotes antigos no histórico.
• Recuperar modelos e lotes apagados na Reciclagem.
• Mudar os textos de um modelo no telemóvel.
• Proteger a aplicação com um PIN opcional.

AS LISTAS FICAM CONSIGO
O LoteDoc não tem conta nem publicidade e não pede permissões, nem sequer a de internet. As listas e os documentos só saem do telemóvel se os partilhar.

BOM SABER
• O ficheiro Excel tem de ser .xlsx, sem palavra-passe. A primeira linha tem os títulos das colunas.
• Gráficos, SmartArt e imagens EMF ou WMF de um modelo não são desenhados. O LoteDoc avisa antes.
• A aplicação está em português e inglês, com tema claro e escuro.

Dúvidas ou problemas: abdullcadre@gmail.com
```

## Store settings

| Field | Answer |
|---|---|
| App or game | App |
| Category | Productivity |
| Price | Free. A free app cannot be changed to paid later |
| Email | abdullcadre@gmail.com |
| Website | https://abdullcadre.github.io/lotedoc/en/ |
| Privacy policy | https://abdullcadre.github.io/lotedoc/en/privacy.html |
| Video | https://youtu.be/25fdciihqlM (it shows the Windows app, so leave it out until there is one of the phone) |

## App content

| Form | Answer |
|---|---|
| App access | All functionality is available without special access. The PIN is optional and off |
| Ads | No ads |
| Content rating | Utility or productivity app. No violence, sexual content, gambling, drugs, user chat or shared location |
| Target audience | 18 and over |
| Data safety: collects or shares user data | No. The app has no internet permission and nothing is sent to the developer |
| Advertising ID | Not used |
| Government, financial or health app | No |
| News app | No |

## App bundle

1. In B4A, select *Release* and use *Project > Build App Bundle*. The signing key must be the one of the APK on GitHub.
2. For each new upload, increase `VersionCode`. Play refuses a number that was already used.
3. In *App signing*, before the first release, choose to use your own key instead of a new one made by Google. Otherwise the phones with the APK from GitHub cannot update from Google Play, because the signatures are different.
4. Start with *Internal testing*, install it from the link and make one batch.
