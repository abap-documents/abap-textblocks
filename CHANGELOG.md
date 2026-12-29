# Changes

## 0.4.1

Fix an ampersand or a less-than sign in a text from SAPscript. The editor of SO10 stores what you type as `Smith <(>&<)> Sons`; the marks `<(>` and `<)>` came out in the text and the HTML, and the PDF and Word adapters refused the paragraph as markup. What stands between them is literal text now, and never the start of a placeholder. `template( )` keeps the marks.

`from_itf` reads raw lines, the formats `(` and `/(` of SAPscript: nothing in such a line is interpreted, so `a&b&c` stays as it is. They raised an exception about an unknown paragraph style.

## 0.4.0

Include document templates: `zabapdoc_cl_adoc_templates` moves here unchanged from abap-templates 0.1.0. Migration: remove that package before pulling this release. Calling code needs no change. Fix: `zabapdoc_cl_adoc_templates=>resolve` compares the language without regard to case, as `zabapdoc_cl_adoc_textblocks=>resolve` does - `fr` against a catalog row `FR` returned the English template, and a row written `en` was never found as the fallback.

Fix: `zabapdoc_cl_adoc_templates=>bind` keeps the blanks in front of a placeholder and at the end of the text. `Dear {{NAME}}` became `DearAda` in the transpiled runtime. ABAP Doc now describes every public method.

## 0.3.0

Resolve nested, versioned collections with cycle detection and a dependency list.

## 0.2.0

Resolve approved translations by validity date, revision and fallback language.

## 0.1.0

First public core for reusable paragraphs, HTML, ITF import, conditional text and placeholder catalogs. The development branch previously linked PDF and Word directly. Use the optional render adapters and the separate SO10 reader as shown in the README. Application code should use the public textblocks class. Versioned downloads use v0.1.0 and v0.1.0-702.
