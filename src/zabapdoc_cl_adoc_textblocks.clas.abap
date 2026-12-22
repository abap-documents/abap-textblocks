"! Reusable paragraphs. Templates are trusted, replacement values are data.
CLASS zabapdoc_cl_adoc_textblocks DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_line,
        tdformat TYPE c LENGTH 2,
        tdline   TYPE string,
      END OF ty_line,
      ty_lines TYPE STANDARD TABLE OF ty_line WITH EMPTY KEY.

    CLASS-METHODS create
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    CLASS-METHODS from_itf
      IMPORTING lines TYPE ty_lines
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Standard ABAP only. Pass a SAP language key or a two-character ISO code.
    CLASS-METHODS load
      IMPORTING name TYPE string language TYPE string
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.

    METHODS add
      IMPORTING text TYPE string style TYPE string DEFAULT `P`
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Snapshot the template paragraphs. Substitutions belong to the parent.
    METHODS include_block
      IMPORTING block TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    METHODS set
      IMPORTING name TYPE string value TYPE string
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Export the template without its runtime values for storage or reuse.
    METHODS template RETURNING VALUE(result) TYPE ty_lines.
    METHODS to_text RETURNING VALUE(result) TYPE string.
    METHODS to_html RETURNING VALUE(result) TYPE string.
    METHODS to_pdf RETURNING VALUE(result) TYPE xstring.
    METHODS to_docx RETURNING VALUE(result) TYPE xstring.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_paragraph,
        style TYPE string,
        text  TYPE string,
      END OF ty_paragraph,
      BEGIN OF ty_value,
        name TYPE string,
        val  TYPE string,
      END OF ty_value.
    DATA paragraphs TYPE STANDARD TABLE OF ty_paragraph WITH EMPTY KEY.
    DATA bindings TYPE HASHED TABLE OF ty_value WITH UNIQUE KEY name.
    METHODS expand IMPORTING text TYPE string RETURNING VALUE(result) TYPE string.
    METHODS markup IMPORTING paragraph TYPE ty_paragraph html TYPE abap_bool
                   RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zabapdoc_cl_adoc_textblocks IMPLEMENTATION.
  METHOD create.
    result = NEW #( ).
  ENDMETHOD.

  METHOD add.
    DATA(kind) = to_upper( style ).
    CASE kind.
      WHEN `P` OR `H1` OR `B` OR `I` OR `U` OR `LI`.
        INSERT VALUE #( style = kind text = text ) INTO TABLE paragraphs.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = |Unknown paragraph style { style }|.
    ENDCASE.
    result = me.
  ENDMETHOD.

  METHOD include_block.
    DATA(snapshot) = block->paragraphs.
    INSERT LINES OF snapshot INTO TABLE paragraphs.
    result = me.
  ENDMETHOD.

  METHOD set.
    DATA(key) = to_upper( name ).
    IF key IS INITIAL OR key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
      RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
        EXPORTING detail = |Invalid placeholder name { name }|.
    ENDIF.
    MODIFY TABLE bindings FROM VALUE ty_value( name = key val = value ).
    IF sy-subrc <> 0.
      INSERT VALUE #( name = key val = value ) INTO TABLE bindings.
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD expand.
    " Only scan the original template. A value may itself contain &NAME&.
    DATA(offset) = 0.
    WHILE offset < strlen( text ).
      DATA(first) = find( val = text sub = `&` off = offset ).
      IF first < 0.
        result = result && substring( val = text off = offset ).
        EXIT.
      ENDIF.
      result = result && substring( val = text off = offset len = first - offset ).
      offset = first + 1.
      DATA(last) = find( val = text sub = `&` off = offset ).
      IF last <= offset.
        result = result && `&`.
        CONTINUE.
      ENDIF.
      DATA(key) = to_upper( substring( val = text off = offset len = last - offset ) ).
      IF key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
        result = result && `&`.
        CONTINUE.
      ENDIF.
      ASSIGN bindings[ name = key ] TO FIELD-SYMBOL(<binding>).
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = |Missing value for &{ key }&|.
      ENDIF.
      result = result && <binding>-val.
      offset = last + 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD from_itf.
    result = create( ).
    LOOP AT lines INTO DATA(line).
      CASE line-tdformat.
        WHEN '/*'.
          CONTINUE.
        WHEN '/:'.
          RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
            EXPORTING detail = `SAPscript commands are not supported`.
        WHEN space OR '=' OR '/=' OR '/'.
          DATA(idx) = lines( result->paragraphs ).
          IF idx = 0.
            result->add( line-tdline ).
            CONTINUE.
          ENDIF.
          ASSIGN result->paragraphs[ idx ] TO FIELD-SYMBOL(<p>).
          DATA(separator) = COND string( WHEN line-tdformat = '/' OR line-tdformat = '/=' THEN |\n|
                                          WHEN line-tdformat = '=' THEN ``
                                          ELSE ` ` ).
          <p>-text = <p>-text && separator && line-tdline.
        WHEN '*' OR 'AS'.
          result->add( line-tdline ).
        WHEN OTHERS.
          result->add( text = line-tdline style = CONV string( line-tdformat ) ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD load.
    DATA text_name TYPE c LENGTH 70.
    DATA lang TYPE c LENGTH 1.
    DATA text_id TYPE c LENGTH 4 VALUE 'ST'.
    DATA text_object TYPE c LENGTH 10 VALUE 'TEXT'.
    DATA buffer TYPE REF TO data.
    DATA input TYPE ty_lines.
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
    result = from_itf( input ).
  ENDMETHOD.

  METHOD template.
    LOOP AT paragraphs INTO DATA(p).
      INSERT VALUE #( tdformat = p-style tdline = p-text ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD to_text.
    LOOP AT paragraphs INTO DATA(p).
      IF sy-tabix > 1.
        result = result && |\n|.
      ENDIF.
      IF p-style = `LI`.
        result = result && `- `.
      ENDIF.
      result = result && expand( p-text ).
    ENDLOOP.
  ENDMETHOD.

  METHOD markup.
    result = expand( paragraph-text ).
    IF html = abap_true.
      result = replace( val = result sub = `&` with = `&amp;` occ = 0 ).
      result = replace( val = result sub = `<` with = `&lt;` occ = 0 ).
      result = replace( val = result sub = `>` with = `&gt;` occ = 0 ).
      result = replace( val = result sub = |\n| with = `<br>` occ = 0 ).
    ELSEIF result CS `<`.
      " Both document writers interpret inline markup. Never allow a
      " replacement value to become a formatting command.
      IF result CS `>`.
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = `Inline document markup is not allowed in text`.
      ENDIF.
    ENDIF.
    CASE paragraph-style.
      WHEN `B` OR `I` OR `U`.
        DATA(tag) = to_lower( paragraph-style ).
        result = |<{ tag }>{ result }</{ tag }>|.
      WHEN `LI`.
        IF html = abap_false.
          result = `- ` && result.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD to_html.
    DATA(in_list) = abap_false.
    LOOP AT paragraphs INTO DATA(p).
      DATA(body) = markup( paragraph = p html = abap_true ).
      IF in_list = abap_true AND p-style <> `LI`.
        result = result && `</ul>`.
        in_list = abap_false.
      ENDIF.
      CASE p-style.
        WHEN `H1`.
          result = result && |<h1>{ body }</h1>|.
        WHEN `LI`.
          IF in_list = abap_false.
            result = result && `<ul>`.
            in_list = abap_true.
          ENDIF.
          result = result && |<li>{ body }</li>|.
        WHEN OTHERS.
          result = result && |<p>{ body }</p>|.
      ENDCASE.
    ENDLOOP.
    IF in_list = abap_true.
      result = result && `</ul>`.
    ENDIF.
  ENDMETHOD.

  METHOD to_pdf.
    DATA(pdf) = zabapdoc_cl_adoc_pdf=>create( ).
    DATA(layout) = NEW zabapdoc_cl_adoc_pdf_layout( pdf ).
    LOOP AT paragraphs INTO DATA(p).
      DATA(body) = markup( paragraph = p html = abap_false ).
      IF p-style = `H1`.
        layout->set_font( font = pdf->font( `Helvetica-Bold` ) size = 16 ).
      ELSE.
        layout->set_font( font = pdf->font( ) size = 10 ).
      ENDIF.
      layout->rich_text( body ).
    ENDLOOP.
    layout->finish( ).
    result = pdf->render( ).
  ENDMETHOD.

  METHOD to_docx.
    DATA(doc) = zabapdoc_cl_adoc_docx=>create( ).
    LOOP AT paragraphs INTO DATA(p).
      DATA(body) = markup( paragraph = p html = abap_false ).
      IF p-style = `H1`.
        doc->heading( body ).
      ELSE.
        doc->paragraph( body ).
      ENDIF.
    ENDLOOP.
    result = doc->render( ).
  ENDMETHOD.
ENDCLASS.
