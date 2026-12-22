CLASS zabapdoc_cl_adoc_tb_pdf DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS render IMPORTING block TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING VALUE(result) TYPE xstring.
ENDCLASS.

CLASS zabapdoc_cl_adoc_tb_pdf IMPLEMENTATION.
  METHOD render.
    DATA(pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(layout) = NEW zabapdoc_cl_adoc_pdf_layout( pdf ).
    LOOP AT block->document_lines( ) INTO DATA(p).
      DATA(body) = p-tdline.
      IF p-tdformat = `H1`.
        layout->set_font( font = pdf->font( `Helvetica-Bold` ) size = 16 ).
      ELSE.
        layout->set_font( font = pdf->font( ) size = 10 ).
      ENDIF.
      layout->rich_text( body ).
    ENDLOOP.
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.
ENDCLASS.
