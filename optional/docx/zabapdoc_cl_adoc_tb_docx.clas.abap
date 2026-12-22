CLASS zabapdoc_cl_adoc_tb_docx DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS render IMPORTING block TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING VALUE(result) TYPE xstring.
ENDCLASS.

CLASS zabapdoc_cl_adoc_tb_docx IMPLEMENTATION.
  METHOD render.
    DATA(doc) = zabapdoc_cl_adoc_docx=>create( ).
    LOOP AT block->document_lines( ) INTO DATA(p).
      DATA(body) = p-tdline.
      IF p-tdformat = `H1`.
        doc->heading( body ).
      ELSE.
        doc->paragraph( body ).
      ENDIF.
    ENDLOOP.
    result = doc->render( ).
  ENDMETHOD.
ENDCLASS.
