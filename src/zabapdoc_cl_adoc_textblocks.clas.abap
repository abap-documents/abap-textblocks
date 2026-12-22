"! Reusable paragraphs. Templates are trusted, replacement values are data.
CLASS zabapdoc_cl_adoc_textblocks DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_line,
        tdformat TYPE c LENGTH 2,
        tdline   TYPE string,
      END OF ty_line,
      ty_lines TYPE STANDARD TABLE OF ty_line WITH DEFAULT KEY.

    TYPES: BEGIN OF ty_version,
             language TYPE string,
             valid_from TYPE d,
             valid_to TYPE d,
             approved TYPE abap_bool,
             revision TYPE i,
             content TYPE ty_lines,
           END OF ty_version,
           ty_versions TYPE STANDARD TABLE OF ty_version WITH DEFAULT KEY.
    CLASS-METHODS resolve IMPORTING versions TYPE ty_versions language TYPE string on_date TYPE d fallback TYPE string DEFAULT `EN`
      RETURNING VALUE(result) TYPE ty_version.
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
  METHOD resolve.
    DATA priorities TYPE string_table.
    DATA temp1 TYPE string.
    DATA temp2 TYPE string.
    DATA wanted LIKE LINE OF priorities.
      DATA entry LIKE LINE OF versions.
    temp1 = to_upper( language ).
    INSERT temp1 INTO TABLE priorities.
    temp2 = to_upper( fallback ).
    INSERT temp2 INTO TABLE priorities.
    LOOP AT priorities INTO wanted.
      LOOP AT versions INTO entry WHERE approved = abap_true.
        IF to_upper( entry-language ) <> wanted OR entry-valid_from > on_date OR ( entry-valid_to IS NOT INITIAL AND entry-valid_to < on_date ).
          CONTINUE.
        ENDIF.
        IF result IS INITIAL OR entry-revision > result-revision.
          result = entry.
        ENDIF.
      ENDLOOP.
      IF result IS NOT INITIAL.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD create.
    CREATE OBJECT result.
  ENDMETHOD.

  METHOD add.
    DATA kind TYPE string.
        DATA temp11 TYPE zabapdoc_cl_adoc_textblocks=>ty_paragraph.
    kind = to_upper( style ).
    CASE kind.
      WHEN `P` OR `H1` OR `B` OR `I` OR `U` OR `LI`.
        CLEAR temp11.
        temp11-style = kind.
        temp11-text = text.
        INSERT temp11 INTO TABLE paragraphs.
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
    DATA temp12 TYPE ty_value.
      DATA temp13 TYPE zabapdoc_cl_adoc_textblocks=>ty_value.
    key = to_upper( name ).
    IF key IS INITIAL OR key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
      RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
        EXPORTING detail = |Invalid placeholder name { name }|.
    ENDIF.
    CLEAR temp12.
    temp12-name = key.
    temp12-val = value.
    MODIFY TABLE bindings FROM temp12.
    IF sy-subrc <> 0.
      CLEAR temp13.
      temp13-name = key.
      temp13-val = value.
      INSERT temp13 INTO TABLE bindings.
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
      DATA temp14 TYPE zabapdoc_cl_adoc_textblocks=>ty_line.
    LOOP AT paragraphs INTO p.
      CLEAR temp14.
      temp14-tdformat = p-style.
      temp14-tdline = markup( paragraph = p html = abap_false ).
      INSERT temp14 INTO TABLE result.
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
          DATA temp15 TYPE string.
          DATA separator LIKE temp15.
          DATA temp16 TYPE string.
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
            temp15 = |\n|.
          ELSEIF line-tdformat = '='.
            temp15 = ``.
          ELSE.
            temp15 = ` `.
          ENDIF.
          separator = temp15.
          <p>-text = <p>-text && separator && line-tdline.
        WHEN '*' OR 'AS'.
          result->add( line-tdline ).
        WHEN OTHERS.
          temp16 = line-tdformat.
          result->add( text = line-tdline style = temp16 ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD template.
    DATA p LIKE LINE OF paragraphs.
      DATA temp17 TYPE zabapdoc_cl_adoc_textblocks=>ty_line.
    LOOP AT paragraphs INTO p.
      CLEAR temp17.
      temp17-tdformat = p-style.
      temp17-tdline = p-text.
      INSERT temp17 INTO TABLE result.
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
