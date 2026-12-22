# abap-textblocks

Reuse a set of paragraphs in plain text, HTML mail, PDF and Word. Compose
blocks in ABAP or read a standard text from SO10. Each output uses the same
placeholder values.

## Install

Install [abap-pdf](https://github.com/abap-documents/abap-pdf) and
[abap-docx](https://github.com/abap-documents/abap-docx) with abapGit first,
then install this repository in its own package. Both libraries are compile-time
dependencies. The development target is Standard ABAP 7.50 or later.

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
DATA(pdf)   = message->to_pdf( ).
DATA(docx)  = message->to_docx( ).
```

The HTML string is a fragment with escaped text. PDF and DOCX are XSTRINGs.
The PDF uses Helvetica and its built-in character set. Use a separate layout
with embedded fonts for other scripts. List items use a dash in plain text
and the two documents. The document writers recognize inline markup, so
these outputs reject paragraphs containing both angle brackets.

## SO10 and ITF

```abap
TRY.
    DATA(text) = zabapdoc_cl_adoc_textblocks=>load(
        name = `Z_ORDER_CONFIRMATION` language = `DE` ).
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
| /* | Comment, omitted |
| H1 / B / I / U / LI | Heading, bold, italic, underline, list item |

This is a small ITF dialect. Map customer paragraph styles before import.
Commands (/:) and unknown paragraph styles raise an exception. No scripts
or includes are executed. Represent formatting with paragraph styles.

Use &NAME& for a required value. Names are case insensitive and may contain
letters A-Z, digits, hyphens and underscores. Replacements are single pass.
include_block copies paragraphs at call time. Bind all values on the parent.
template returns normalized paragraphs without values for the application's
own storage, language selection or versioning. Restore with from_itf.

## Development

Run `npm ci` and `npm test` with Node 22 and Git. The preparation script
fetches pinned sources into deps. The tests run on transpiled ABAP and
include a PDF signature check and a Word round trip. Verify READ_TEXT and
language lookup on an SAP system with a known SO10 text.
