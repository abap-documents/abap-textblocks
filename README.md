# abap-textblocks

Reuse a set of paragraphs in plain text, HTML mail, PDF and Word. Compose
blocks in ABAP or read a standard text from SO10. Each output uses the same
placeholder values.

## Text Block Editor

Edit a template, replace its placeholders and download the result as PDF or DOCX.

**[Try it in the browser](https://abap-documents.github.io/app-textblock-editor/)** without an SAP login.
For installation instructions and source code, see [app-textblock-editor](https://github.com/abap-documents/app-textblock-editor).

## Install

Install this repository alone with abapGit. The core under src/ provides language-neutral paragraphs, ITF import, conditional inclusion, placeholder discovery and HTML and text output. Run `npm ci` and `npm test` with Node 22 for Standard 7.50 and Cloud lint and the transpiled unit tests.

Optional adapters live outside src/. Import only the class pair you need into a separate package or use the Text Block Editor, which already includes both document adapters. Avoid importing duplicate classes. PDF needs abap-pdf, Word needs abap-docx. Only the Standard ABAP SO10 adapter calls READ_TEXT. Verify it on your system before use.

## A message in four formats

```abap
DATA(terms) = zabapdoc_cl_adoc_textblocks=>create(
  )->add( text = `Keep your order number.` style = `LI`
  )->add( text = `Contact &CONTACT& for changes.` style = `LI` ).

DATA(message) = zabapdoc_cl_adoc_textblocks=>create(
  )->add( text = `Order &ORDER&` style = `H1`
  )->add( `Dear &CUSTOMER&,`
  )->include_block( terms
  )->set( name = `ORDER` value = `4711`
  )->set( name = `CUSTOMER` value = `Miller & Sons`
  )->set( name = `CONTACT` value = `Ada` ).

DATA(plain) = message->to_text( ).
DATA(html)  = message->to_html( ).
DATA(pdf)   = zabapdoc_cl_adoc_tb_pdf=>render( message ).
DATA(docx)  = zabapdoc_cl_adoc_tb_docx=>render( message ).
```

The HTML string is a fragment with escaped text. PDF and DOCX are XSTRINGs.
The PDF uses Helvetica and its built-in character set. Use a separate layout
with embedded fonts for other scripts. List items use a dash in plain text
and the two documents. The document writers recognize inline markup, so
these outputs reject paragraphs containing both angle brackets.

## SO10 and ITF

```abap
TRY.
    DATA(text) = zabapdoc_cl_adoc_tb_so10=>load(
        name = `Z_ORDER_CONFIRMATION` language = `EN` ).
    text->set( name = `ORDER` value = `4711` ).
    DATA(mail) = text->to_html( ).
  CATCH zabapdoc_cx_adoc_textblocks INTO DATA(error).
    DATA(reason) = error->get_text( ).
ENDTRY.
```

The caller controls access to the text name. On Standard ABAP, load reads
TEXT/ST with READ_TEXT and accepts a SAP language key or ISO code. It never
falls back to a different language. For another source pass a table of
TDFORMAT and TDLINE to from_itf.

| Format | Meaning in this library |
| --- | --- |
| * / AS / P | Paragraph |
| blank / = | Continue with a space / join directly |
| / or /= | Line break |
| ( or /( | As = or /=, nothing in the line is interpreted |
| /* | Comment, omitted |
| H1 / B / I / U / LI | Heading, bold, italic, underline, list item |

This is a small ITF dialect. Map customer paragraph styles before import.
Commands (/:) and unknown paragraph styles raise an exception. No scripts
or includes are executed. Represent formatting with paragraph styles.
Character formats (`<H>text</>`) and symbols with options (`&DATE(8)&`) are not interpreted and
stay in the text as they are.

What stands between `<(>` and `<)>` is literal text. The SAPscript editor stores a typed
`&` or `<` that way: `Smith <(>&<)> Sons` reads `Smith & Sons`, and no placeholder starts there.

Use &NAME& for a required value. Names are case insensitive and may contain
letters A-Z, digits, hyphens and underscores. Replacements are single pass.
include_block copies paragraphs at call time. Bind all values on the parent.
template returns normalized paragraphs without values for the application's
own storage, language selection or versioning. Restore with from_itf.

## Composition and validation

Use `add_if( enabled = flag text = paragraph )` for an optional paragraph. Use `placeholders( )` to compare sorted, distinct names between translations. The output of `template( )` contains no bound values. The editor tests the optional document adapters. Database access and actual SAP activation remain unverified.

Use `resolve` with one block’s versions and an explicit date. The highest approved revision within the inclusive validity period wins. A missing language falls back to EN by default. An initial result means no match. Supply authorization and persistence in the caller.

## Nested collections

Resolve nested, versioned collections with cycle detection and a dependency list.

Store the collection as `ty_collection`. Rows of format IN name another entry. Call `expand_collection` before `from_itf`. The result lists visited keys in order, including the root. Reject an error before rendering. Limits are 32 levels, 5000 rows including references and 4096 characters per row. Only approved versions valid at the supplied date are selected. Apply access control before constructing the collection.

For optional classic persistence, install the SO10 reader separately. The [create-only writer](optional/so10/create.abap) accepts a validated SAPscript name under ZADOC_, checks a custom authorization object and leaves commit control to the caller. Configure ZADOC_TXT with ACTVT and TDNAME and enforce matching read checks in your application. Never install this adapter in ABAP Cloud.

## Document templates

From 0.4 `zabapdoc_cl_adoc_templates` is part of this package. It came from abap-templates with the same public methods and types; abap-templates is no longer needed. If abap-templates is installed in its own package, uninstall it before pulling 0.4, so that the class belongs to one package only. Calling code stays as it is.

Call `zabapdoc_cl_adoc_templates=>resolve` with an authorized, tenant-local catalog. Filter by ID, format, approval and inclusive dates. Prefer the requested language over English, then company over global, then highest version. Keep keys unique. An initial result signals no match. Use `bind` for plain text and check error before use: `UNCLOSED` stands for a `{{` without `}}`, `MISSING` with the name for a name without a field. Names are case-sensitive here. Values are inserted literally once. Apply escaping in your output format.

The two classes use different placeholders: text blocks use `&NAME&`, document templates use `{{NAME}}`.
