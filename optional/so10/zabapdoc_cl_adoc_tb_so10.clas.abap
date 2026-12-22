CLASS zabapdoc_cl_adoc_tb_so10 DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Standard ABAP only. Pass a SAP language key or a two-character ISO code.
    CLASS-METHODS load
      IMPORTING name TYPE string language TYPE string
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.

ENDCLASS.

CLASS zabapdoc_cl_adoc_tb_so10 IMPLEMENTATION.
  METHOD load.
    DATA text_name TYPE c LENGTH 70.
    DATA lang TYPE c LENGTH 1.
    DATA text_id TYPE c LENGTH 4 VALUE 'ST'.
    DATA text_object TYPE c LENGTH 10 VALUE 'TEXT'.
    DATA buffer TYPE REF TO data.
    DATA input TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    FIELD-SYMBOLS <lines> TYPE STANDARD TABLE.
    IF name IS INITIAL OR strlen( name ) > 70 OR language IS INITIAL OR strlen( language ) > 2.
      RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
        EXPORTING detail = `Expected an SO10 name and a SAP or ISO language key`.
    ENDIF.
    text_name = to_upper( name ).
    TRY.
        IF strlen( language ) = 2.
          DATA(iso) = to_upper( language ).
          DATA(languages) = `T002`.
          SELECT SINGLE spras FROM (languages) WHERE laiso = @iso INTO @lang.
          IF sy-subrc <> 0.
            RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
              EXPORTING detail = |Unknown ISO language { iso }|.
          ENDIF.
        ELSE.
          lang = language.
        ENDIF.
        CREATE DATA buffer TYPE STANDARD TABLE OF (`TLINE`).
        ASSIGN buffer->* TO <lines>.
        DATA(fm) = `READ_TEXT`.
        CALL FUNCTION fm
          EXPORTING
            object = text_object
            id = text_id
            language = lang
            name = text_name
          TABLES
            lines = <lines>
          EXCEPTIONS
            not_found = 1
            error_message = 2
            OTHERS = 3.
        IF sy-subrc <> 0.
          RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
            EXPORTING detail = |READ_TEXT failed for { text_name } ({ lang }), code { sy-subrc }|.
        ENDIF.
        LOOP AT <lines> ASSIGNING FIELD-SYMBOL(<line>).
          ASSIGN COMPONENT 'TDFORMAT' OF STRUCTURE <line> TO FIELD-SYMBOL(<fmt>).
          ASSIGN COMPONENT 'TDLINE' OF STRUCTURE <line> TO FIELD-SYMBOL(<txt>).
          INSERT VALUE #( tdformat = <fmt> tdline = <txt> ) INTO TABLE input.
        ENDLOOP.
      CATCH cx_root INTO DATA(error).
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = error->get_text( ).
    ENDTRY.
    result = zabapdoc_cl_adoc_textblocks=>from_itf( input ).
  ENDMETHOD.

ENDCLASS.
