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
             language   TYPE string,
             valid_from TYPE d,
             valid_to   TYPE d,
             approved   TYPE abap_bool,
             revision   TYPE i,
             content    TYPE ty_lines,
           END OF ty_version,
           ty_versions TYPE STANDARD TABLE OF ty_version WITH DEFAULT KEY.
    TYPES: BEGIN OF ty_named,
             name     TYPE string,
             versions TYPE ty_versions,
           END OF ty_named,
           ty_collection TYPE SORTED TABLE OF ty_named WITH UNIQUE KEY name,
           BEGIN OF ty_expansion,
             content      TYPE ty_lines,
             dependencies TYPE string_table,
             error        TYPE string,
           END OF ty_expansion.
    "! Resolve include rows with format IN. Nested content inherits the requested locale.
    "! Content is initial if error is filled.
    CLASS-METHODS expand_collection
      IMPORTING
        blocks        TYPE ty_collection
        root          TYPE string
        language      TYPE string
        on_date       TYPE d
        fallback      TYPE string DEFAULT `EN`
      RETURNING
        VALUE(result) TYPE ty_expansion.
    "! Return the highest approved revision valid on the date, in the language or else in the fallback.
    "! An initial result means that there is none.
    CLASS-METHODS resolve
      IMPORTING
        versions      TYPE ty_versions
        language      TYPE string
        on_date       TYPE d
        fallback      TYPE string DEFAULT `EN`
      RETURNING
        VALUE(result) TYPE ty_version.
    "! Start an empty text.
    CLASS-METHODS create
      RETURNING
        VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Read paragraphs in the ITF dialect of the README, for example the result of template.
    "! A command or an unknown paragraph style raises zabapdoc_cx_adoc_textblocks.
    CLASS-METHODS from_itf
      IMPORTING
        lines         TYPE ty_lines
      RETURNING
        VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Add a paragraph with the style P, H1, B, I, U or LI.
    "! Another style raises zabapdoc_cx_adoc_textblocks.
    METHODS add
      IMPORTING
        text          TYPE string
        style         TYPE string DEFAULT `P`
      RETURNING
        VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Snapshot the template paragraphs. Substitutions belong to the parent.
    METHODS include_block
      IMPORTING
        block         TYPE REF TO zabapdoc_cl_adoc_textblocks
      RETURNING
        VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Bind a value to a placeholder, without the ampersands and in any case. The last value wins.
    METHODS set
      IMPORTING
        name          TYPE string
        value         TYPE string
      RETURNING
        VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.
    "! Export the template without its runtime values for storage or reuse.
    METHODS template
      RETURNING
        VALUE(result) TYPE ty_lines.
    "! Return plain text, one line per paragraph. List items start with a dash.
    "! A placeholder without a value raises zabapdoc_cx_adoc_textblocks, here and in the other outputs.
    METHODS to_text
      RETURNING
        VALUE(result) TYPE string.
    "! Return an HTML fragment with encoded text.
    METHODS to_html
      RETURNING
        VALUE(result) TYPE string.
    "! Return the paragraphs for a document writer that reads b, i and u tags.
    "! A text with both angle brackets raises zabapdoc_cx_adoc_textblocks.
    METHODS document_lines
      RETURNING
        VALUE(result) TYPE ty_lines.
    "! List the names of the placeholders in upper case, sorted and without duplicates.
    METHODS placeholders
      RETURNING
        VALUE(result) TYPE string_table.
    "! Add a paragraph if enabled is abap_true.
    METHODS add_if
      IMPORTING
        enabled       TYPE abap_bool
        text          TYPE string
        style         TYPE string DEFAULT `P`
      RETURNING
        VALUE(result) TYPE REF TO zabapdoc_cl_adoc_textblocks.

  PRIVATE SECTION.
    CLASS-METHODS visit
      IMPORTING
        blocks   TYPE ty_collection
        name     TYPE string
        language TYPE string
        on_date  TYPE d
        fallback TYPE string
        path     TYPE string_table
      CHANGING
        output   TYPE ty_expansion
        budget   TYPE i.
    TYPES:
      BEGIN OF ty_paragraph,
        style TYPE string,
        text  TYPE string,
      END OF ty_paragraph,
      BEGIN OF ty_value,
        name TYPE string,
        val  TYPE string,
      END OF ty_value,
      BEGIN OF ty_segment,
        text    TYPE string,
        literal TYPE abap_bool,
      END OF ty_segment,
      ty_segments TYPE STANDARD TABLE OF ty_segment WITH DEFAULT KEY.
    DATA paragraphs TYPE STANDARD TABLE OF ty_paragraph WITH DEFAULT KEY.
    DATA bindings TYPE HASHED TABLE OF ty_value WITH UNIQUE KEY name.
    "! The text cut at the marks <(> and <)> of ITF: what stands between them is literal.
    CLASS-METHODS segments
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE ty_segments.
    METHODS expand
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string.
    "! A text without literals: its placeholders replaced.
    METHODS replace_names
      IMPORTING
        text          TYPE string
      RETURNING
        VALUE(result) TYPE string.
    METHODS markup
      IMPORTING
        paragraph     TYPE ty_paragraph
        html          TYPE abap_bool
      RETURNING
        VALUE(result) TYPE string.
ENDCLASS.

CLASS zabapdoc_cl_adoc_textblocks IMPLEMENTATION.
  METHOD resolve.
    DATA priorities TYPE string_table.
    DATA temp13 TYPE string.
    DATA temp1 TYPE string.
    DATA wanted LIKE LINE OF priorities.
      DATA entry LIKE LINE OF versions.
    temp13 = to_upper( language ).
    INSERT temp13 INTO TABLE priorities.
    temp1 = to_upper( fallback ).
    INSERT temp1 INTO TABLE priorities.
    LOOP AT priorities INTO wanted.
      LOOP AT versions INTO entry WHERE approved = abap_true.
        IF to_upper( entry-language ) <> wanted OR entry-valid_from > on_date
            OR ( entry-valid_to IS NOT INITIAL AND entry-valid_to < on_date ).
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
        DATA temp35 TYPE zabapdoc_cl_adoc_textblocks=>ty_paragraph.
    kind = to_upper( style ).
    CASE kind.
      WHEN `P` OR `H1` OR `B` OR `I` OR `U` OR `LI`.
        CLEAR temp35.
        temp35-style = kind.
        temp35-text = text.
        INSERT temp35 INTO TABLE paragraphs.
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
    DATA temp36 TYPE ty_value.
      DATA temp37 TYPE zabapdoc_cl_adoc_textblocks=>ty_value.
    key = to_upper( name ).
    IF key IS INITIAL OR key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
      RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
        EXPORTING detail = |Invalid placeholder name { name }|.
    ENDIF.
    CLEAR temp36.
    temp36-name = key.
    temp36-val = value.
    MODIFY TABLE bindings FROM temp36.
    IF sy-subrc <> 0.
      CLEAR temp37.
      temp37-name = key.
      temp37-val = value.
      INSERT temp37 INTO TABLE bindings.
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
    DATA texts TYPE ty_segments.
    DATA paragraph LIKE LINE OF paragraphs.
    DATA p LIKE LINE OF texts.
      DATA offset TYPE i.
        DATA first TYPE i.
        DATA last TYPE i.
        DATA key TYPE string.
    LOOP AT paragraphs INTO paragraph.
      INSERT LINES OF segments( paragraph-text ) INTO TABLE texts.
    ENDLOOP.
    LOOP AT texts INTO p WHERE literal = abap_false.
      offset = 0.
      WHILE strlen( p-text ) > offset.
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
      DATA temp38 TYPE zabapdoc_cl_adoc_textblocks=>ty_line.
    LOOP AT paragraphs INTO p.
      CLEAR temp38.
      temp38-tdformat = p-style.
      temp38-tdline = markup( paragraph = p html = abap_false ).
      INSERT temp38 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD segments.
    DATA rest LIKE text.
      DATA tail TYPE string.
      DATA temp39 TYPE zabapdoc_cl_adoc_textblocks=>ty_segment.
      DATA temp40 TYPE zabapdoc_cl_adoc_textblocks=>ty_segment.
    DATA temp41 TYPE zabapdoc_cl_adoc_textblocks=>ty_segment.
    rest = text.
    WHILE rest CS `<(>`.
      tail = substring_after( val = rest sub = `<(>` ).
      IF tail NS `<)>`.
        " no end: not a mark
        EXIT.
      ENDIF.
      CLEAR temp39.
      temp39-text = substring_before( val = rest sub = `<(>` ).
      INSERT temp39 INTO TABLE result.
      CLEAR temp40.
      temp40-text = substring_before( val = tail sub = `<)>` ).
      temp40-literal = abap_true.
      INSERT temp40 INTO TABLE result.
      rest = substring_after( val = tail sub = `<)>` ).
    ENDWHILE.
    CLEAR temp41.
    temp41-text = rest.
    INSERT temp41 INTO TABLE result.
  ENDMETHOD.

  METHOD expand.
    DATA temp42 TYPE zabapdoc_cl_adoc_textblocks=>ty_segments.
    DATA segment LIKE LINE OF temp42.
      DATA temp43 TYPE string.
    temp42 = segments( text ).
    LOOP AT temp42 INTO segment.
      IF segment-literal = abap_true.
        temp43 = segment-text.
      ELSE.
        temp43 = replace_names( segment-text ).
      ENDIF.
      result = result && temp43.
    ENDLOOP.
  ENDMETHOD.

  METHOD replace_names.
    FIELD-SYMBOLS <binding> TYPE ty_value.
    " Only scan the original template. A value may itself contain &NAME&.
    DATA offset TYPE i.
      DATA first TYPE i.
      DATA last TYPE i.
      DATA key TYPE string.
    offset = 0.
    WHILE strlen( text ) > offset.
      first = find( val = text sub = `&` off = offset ).
      IF first < 0.
        result = result && substring( val = text off = offset ).
        EXIT.
      ENDIF.
      result = result && substring( val = text off = offset len = first - offset ).
      offset = first + 1.
      last = find( val = text sub = `&` off = offset ).
      IF last <= offset.
        result = |{ result }&|.
        CONTINUE.
      ENDIF.
      key = to_upper( substring( val = text off = offset len = last - offset ) ).
      IF key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
        result = |{ result }&|.
        CONTINUE.
      ENDIF.
      UNASSIGN <binding>.
      READ TABLE bindings WITH KEY name = key ASSIGNING <binding>.
      IF <binding> IS NOT ASSIGNED.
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
          DATA temp44 TYPE string.
          DATA separator LIKE temp44.
          DATA temp45 TYPE string.
    result = create( ).
    " without the comments
    LOOP AT lines INTO line WHERE tdformat <> '/*'.
      CASE line-tdformat.
        WHEN '/:'.
          RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
            EXPORTING detail = `SAPscript commands are not supported`.
        WHEN space OR '=' OR '/=' OR '/' OR '(' OR '/('.
          IF line-tdformat = '(' OR line-tdformat = '/('.
            " a raw line: nothing in it is interpreted - a mark in it ends the literal and is text itself
            line-tdline = replace( val  = line-tdline
                                   sub  = `<)>`
                                   with = `<)><)><(>`
                                   occ  = 0 ).
            line-tdline = |<(>{ line-tdline }<)>|.
          ENDIF.
          idx = lines( result->paragraphs ).
          IF idx = 0.
            result->add( line-tdline ).
            CONTINUE.
          ENDIF.
          READ TABLE result->paragraphs INDEX idx ASSIGNING <p>.
          IF line-tdformat(1) = '/'.
            temp44 = |\n|.
          ELSEIF line-tdformat = '=' OR line-tdformat = '('.
            temp44 = ``.
          ELSE.
            temp44 = ` `.
          ENDIF.
          separator = temp44.
          <p>-text = <p>-text && separator && line-tdline.
        WHEN '*' OR 'AS'.
          result->add( line-tdline ).
        WHEN OTHERS.
          temp45 = line-tdformat.
          result->add( text = line-tdline style = temp45 ).
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD template.
    DATA p LIKE LINE OF paragraphs.
      DATA temp46 TYPE zabapdoc_cl_adoc_textblocks=>ty_line.
    LOOP AT paragraphs INTO p.
      CLEAR temp46.
      temp46-tdformat = p-style.
      temp46-tdline = p-text.
      INSERT temp46 INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD to_text.
    DATA p LIKE LINE OF paragraphs.
    LOOP AT paragraphs INTO p.
      IF sy-tabix > 1.
        result = result && |\n|.
      ENDIF.
      IF p-style = `LI`.
        result = |{ result }- |.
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
          result = |- { result }|.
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
        result = |{ result }</ul>|.
        in_list = abap_false.
      ENDIF.
      CASE p-style.
        WHEN `H1`.
          result = result && |<h1>{ body }</h1>|.
        WHEN `LI`.
          IF in_list = abap_false.
            result = |{ result }<ul>|.
            in_list = abap_true.
          ENDIF.
          result = result && |<li>{ body }</li>|.
        WHEN OTHERS.
          result = result && |<p>{ body }</p>|.
      ENDCASE.
    ENDLOOP.
    IF in_list = abap_true.
      result = |{ result }</ul>|.
    ENDIF.
  ENDMETHOD.

  METHOD expand_collection.
    DATA budget TYPE i VALUE 5000.
    DATA path TYPE string_table.
    visit( EXPORTING blocks = blocks name = root language = language on_date = on_date
                     fallback = fallback path = path
           CHANGING output = result budget = budget ).
    IF result-error IS NOT INITIAL.
      CLEAR result-content.
    ENDIF.
  ENDMETHOD.

  METHOD visit.
    DATA temp47 LIKE sy-subrc.
    DATA temp48 LIKE sy-subrc.
    DATA chain LIKE path.
    DATA temp49 LIKE sy-subrc.
    DATA v TYPE zabapdoc_cl_adoc_textblocks=>ty_version.
    FIELD-SYMBOLS <temp11> LIKE LINE OF blocks.
    DATA temp12 LIKE sy-tabix.
    DATA row LIKE LINE OF v-content.
    IF NOT ( lines( path ) >= 32 ).
      READ TABLE path WITH KEY table_line = name TRANSPORTING NO FIELDS.
      temp47 = sy-subrc.
    ENDIF.
    IF lines( path ) >= 32 OR temp47 = 0.
      output-error = |Cycle or depth limit at { name }|.
      RETURN.
    ENDIF.
    READ TABLE blocks WITH KEY name = name TRANSPORTING NO FIELDS.
    temp48 = sy-subrc.
    IF NOT temp48 = 0.
      output-error = |Unknown block { name }|.
      RETURN.
    ENDIF.
    chain = path.
    INSERT name INTO TABLE chain.
    READ TABLE output-dependencies WITH KEY table_line = name TRANSPORTING NO FIELDS.
    temp49 = sy-subrc.
    IF NOT temp49 = 0.
      INSERT name INTO TABLE output-dependencies.
    ENDIF.
    temp12 = sy-tabix.
    READ TABLE blocks WITH KEY name = name ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    v = resolve( versions = <temp11>-versions
                       language = language
                       on_date  = on_date
                       fallback = fallback ).
    IF v-approved = abap_false.
      output-error = |No valid approved version for { name }|.
      RETURN.
    ENDIF.
    LOOP AT v-content INTO row.
      budget = budget - 1.
      IF budget < 0 OR strlen( row-tdline ) > 4096.
        output-error = `Expansion limit exceeded`.
        RETURN.
      ENDIF.
      IF row-tdformat = `IN`.
        visit( EXPORTING blocks = blocks name = row-tdline language = language on_date = on_date
                         fallback = fallback path = chain
               CHANGING output = output budget = budget ).
        IF output-error IS NOT INITIAL.
          RETURN.
        ENDIF.
      ELSE.
        INSERT row INTO TABLE output-content.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
