"! Reusable paragraphs. Templates are trusted, replacement values are data.
CLASS zabapdoc_cl_adoc_textblocks DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_line,
        tdformat TYPE c LENGTH 2,
        tdline   TYPE string,
      END OF ty_line,
      ty_lines TYPE STANDARD TABLE OF ty_line WITH DEFAULT KEY.

    CLASS-METHODS create
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    CLASS-METHODS from_itf
      IMPORTING lines TYPE ty_lines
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
    METHODS document_lines RETURNING VALUE(result) TYPE ty_lines.
    METHODS placeholders RETURNING VALUE(result) TYPE string_table.
    METHODS add_if IMPORTING enabled TYPE abap_bool text TYPE string style TYPE string DEFAULT `P`
      RETURNING VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.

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
    DATA paragraphs TYPE STANDARD TABLE OF ty_paragraph WITH DEFAULT KEY.
    DATA bindings TYPE HASHED TABLE OF ty_value WITH UNIQUE KEY name.
    METHODS expand IMPORTING text TYPE string RETURNING VALUE(result) TYPE string.
    METHODS markup IMPORTING paragraph TYPE ty_paragraph html TYPE abap_bool
                   RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS zabapdoc_cl_adoc_textblocks IMPLEMENTATION.
  METHOD create.
    CREATE OBJECT result.
  ENDMETHOD.

  METHOD add.
    DATA kind TYPE string.
        DATA temp9 TYPE zabapdoc_cl_adoc_textblocks=>ty_paragraph.
    kind = to_upper( style ).
    CASE kind.
      WHEN `P` OR `H1` OR `B` OR `I` OR `U` OR `LI`.
        CLEAR temp9.
        temp9-style = kind.
        temp9-text = text.
        INSERT temp9 INTO TABLE paragraphs.
      WHEN OTHERS.
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = |Unknown paragraph style { style }|.
    ENDCASE.
    result = me.
  ENDMETHOD.

  METHOD include_block.
    DATA snapshot LIKE block->paragraphs.
    snapshot = block->paragraphs.
    INSERT LINES OF snapshot INTO TABLE paragraphs.
    result = me.
  ENDMETHOD.

  METHOD set.
    DATA key TYPE string.
    DATA temp10 TYPE ty_value.
      DATA temp11 TYPE zabapdoc_cl_adoc_textblocks=>ty_value.
    key = to_upper( name ).
    IF key IS INITIAL OR key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
      RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
        EXPORTING detail = |Invalid placeholder name { name }|.
    ENDIF.
    CLEAR temp10.
    temp10-name = key.
    temp10-val = value.
    MODIFY TABLE bindings FROM temp10.
    IF sy-subrc <> 0.
      CLEAR temp11.
      temp11-name = key.
      temp11-val = value.
      INSERT temp11 INTO TABLE bindings.
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD add_if.
    IF enabled = abap_true.
      add( text = text style = style ).
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD placeholders.
    DATA p LIKE LINE OF paragraphs.
      DATA offset TYPE i.
        DATA first TYPE i.
        DATA last TYPE i.
        DATA key TYPE string.
    LOOP AT paragraphs INTO p.
      offset = 0.
      WHILE offset < strlen( p-text ).
        first = find( val = p-text sub = `&` off = offset ).
        IF first < 0.
          EXIT.
        ENDIF.
        offset = first + 1.
        last = find( val = p-text sub = `&` off = offset ).
        IF last <= offset.
          CONTINUE.
        ENDIF.
        key = to_upper( substring( val = p-text off = offset len = last - offset ) ).
        IF key CO `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
          INSERT key INTO TABLE result.
          offset = last + 1.
        ENDIF.
      ENDWHILE.
    ENDLOOP.
    SORT result.
    DELETE ADJACENT DUPLICATES FROM result.
  ENDMETHOD.

  METHOD document_lines.
    DATA p LIKE LINE OF paragraphs.
      DATA temp12 TYPE zabapdoc_cl_adoc_textblocks=>ty_line.
    LOOP AT paragraphs INTO p.
      CLEAR temp12.
      temp12-tdformat = p-style.
      temp12-tdline = markup( paragraph = p html = abap_false ).
      INSERT temp12 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD expand.
    " Only scan the original template. A value may itself contain &NAME&.
    DATA offset TYPE i.
      DATA first TYPE i.
      DATA last TYPE i.
      DATA key TYPE string.
      FIELD-SYMBOLS <binding> TYPE zabapdoc_cl_adoc_textblocks=>ty_value.
    offset = 0.
    WHILE offset < strlen( text ).
      first = find( val = text sub = `&` off = offset ).
      IF first < 0.
        result = result && substring( val = text off = offset ).
        EXIT.
      ENDIF.
      result = result && substring( val = text off = offset len = first - offset ).
      offset = first + 1.
      last = find( val = text sub = `&` off = offset ).
      IF last <= offset.
        result = result && `&`.
        CONTINUE.
      ENDIF.
      key = to_upper( substring( val = text off = offset len = last - offset ) ).
      IF key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
        result = result && `&`.
        CONTINUE.
      ENDIF.
      READ TABLE bindings WITH KEY name = key ASSIGNING <binding>.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = |Missing value for &{ key }&|.
      ENDIF.
      result = result && <binding>-val.
      offset = last + 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD from_itf.
    DATA line LIKE LINE OF lines.
          DATA idx TYPE i.
          FIELD-SYMBOLS <p> TYPE zabapdoc_cl_adoc_textblocks=>ty_paragraph.
          DATA temp13 TYPE string.
          DATA separator LIKE temp13.
          DATA temp14 TYPE string.
    result = create( ).
    LOOP AT lines INTO line.
      CASE line-tdformat.
        WHEN '/*'.
          CONTINUE.
        WHEN '/:'.
          RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
            EXPORTING detail = `SAPscript commands are not supported`.
        WHEN space OR '=' OR '/=' OR '/'.
          idx = lines( result->paragraphs ).
          IF idx = 0.
            result->add( line-tdline ).
            CONTINUE.
          ENDIF.
          READ TABLE result->paragraphs INDEX idx ASSIGNING <p>.
          IF line-tdformat = '/' OR line-tdformat = '/='.
            temp13 = |\n|.
          ELSEIF line-tdformat = '='.
            temp13 = ``.
          ELSE.
            temp13 = ` `.
          ENDIF.
          separator = temp13.
          <p>-text = <p>-text && separator && line-tdline.
        WHEN '*' OR 'AS'.
          result->add( line-tdline ).
        WHEN OTHERS.
          temp14 = line-tdformat.
          result->add( text = line-tdline style = temp14 ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD template.
    DATA p LIKE LINE OF paragraphs.
      DATA temp15 TYPE zabapdoc_cl_adoc_textblocks=>ty_line.
    LOOP AT paragraphs INTO p.
      CLEAR temp15.
      temp15-tdformat = p-style.
      temp15-tdline = p-text.
      INSERT temp15 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD to_text.
    DATA p LIKE LINE OF paragraphs.
    LOOP AT paragraphs INTO p.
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
        DATA tag TYPE string.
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
        tag = to_lower( paragraph-style ).
        result = |<{ tag }>{ result }</{ tag }>|.
      WHEN `LI`.
        IF html = abap_false.
          result = `- ` && result.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD to_html.
    DATA in_list LIKE abap_false.
    DATA p LIKE LINE OF paragraphs.
      DATA body TYPE string.
    in_list = abap_false.
    LOOP AT paragraphs INTO p.
      body = markup( paragraph = p html = abap_true ).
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


ENDCLASS.
