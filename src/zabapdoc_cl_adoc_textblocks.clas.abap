"! Reusable paragraphs. Templates are trusted, replacement values are data.
CLASS zabapdoc_cl_adoc_textblocks DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_line,
        tdformat TYPE c LENGTH 2,
        tdline   TYPE string,
      END OF ty_line,
      ty_lines TYPE STANDARD TABLE OF ty_line WITH EMPTY KEY.

    TYPES: BEGIN OF ty_version,
             language   TYPE string,
             valid_from TYPE d,
             valid_to   TYPE d,
             approved   TYPE abap_bool,
             revision   TYPE i,
             content    TYPE ty_lines,
           END OF ty_version,
           ty_versions TYPE STANDARD TABLE OF ty_version WITH EMPTY KEY.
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
      ty_segments TYPE STANDARD TABLE OF ty_segment WITH EMPTY KEY.
    DATA paragraphs TYPE STANDARD TABLE OF ty_paragraph WITH EMPTY KEY.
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
    INSERT to_upper( language ) INTO TABLE priorities.
    INSERT to_upper( fallback ) INTO TABLE priorities.
    LOOP AT priorities INTO DATA(wanted).
      LOOP AT versions INTO DATA(entry) WHERE approved = abap_true.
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

  METHOD add_if.
    IF enabled = abap_true.
      add( text = text style = style ).
    ENDIF.
    result = me.
  ENDMETHOD.

  METHOD placeholders.
    DATA texts TYPE ty_segments.
    LOOP AT paragraphs INTO DATA(paragraph).
      INSERT LINES OF segments( paragraph-text ) INTO TABLE texts.
    ENDLOOP.
    LOOP AT texts INTO DATA(p) WHERE literal = abap_false.
      DATA(offset) = 0.
      WHILE strlen( p-text ) > offset.
        DATA(first) = find( val = p-text sub = `&` off = offset ).
        IF first < 0.
          EXIT.
        ENDIF.
        offset = first + 1.
        DATA(last) = find( val = p-text sub = `&` off = offset ).
        IF last <= offset.
          CONTINUE.
        ENDIF.
        DATA(key) = to_upper( substring( val = p-text off = offset len = last - offset ) ).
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
    LOOP AT paragraphs INTO DATA(p).
      INSERT VALUE #( tdformat = p-style tdline = markup( paragraph = p html = abap_false ) ) INTO TABLE result.
    ENDLOOP.
  ENDMETHOD.

  METHOD segments.
    DATA(rest) = text.
    WHILE rest CS `<(>`.
      DATA(tail) = substring_after( val = rest sub = `<(>` ).
      IF tail NS `<)>`.
        " no end: not a mark
        EXIT.
      ENDIF.
      INSERT VALUE #( text = substring_before( val = rest sub = `<(>` ) ) INTO TABLE result.
      INSERT VALUE #( text = substring_before( val = tail sub = `<)>` ) literal = abap_true ) INTO TABLE result.
      rest = substring_after( val = tail sub = `<)>` ).
    ENDWHILE.
    INSERT VALUE #( text = rest ) INTO TABLE result.
  ENDMETHOD.

  METHOD expand.
    LOOP AT segments( text ) INTO DATA(segment).
      result = result && COND string( WHEN segment-literal = abap_true THEN segment-text
                                      ELSE replace_names( segment-text ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD replace_names.
    FIELD-SYMBOLS <binding> TYPE ty_value.
    " Only scan the original template. A value may itself contain &NAME&.
    DATA(offset) = 0.
    WHILE strlen( text ) > offset.
      DATA(first) = find( val = text sub = `&` off = offset ).
      IF first < 0.
        result = result && substring( val = text off = offset ).
        EXIT.
      ENDIF.
      result = result && substring( val = text off = offset len = first - offset ).
      offset = first + 1.
      DATA(last) = find( val = text sub = `&` off = offset ).
      IF last <= offset.
        result = |{ result }&|.
        CONTINUE.
      ENDIF.
      DATA(key) = to_upper( substring( val = text off = offset len = last - offset ) ).
      IF key CN `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-`.
        result = |{ result }&|.
        CONTINUE.
      ENDIF.
      UNASSIGN <binding>.
      ASSIGN bindings[ name = key ] TO <binding>.
      IF <binding> IS NOT ASSIGNED.
        RAISE EXCEPTION TYPE zabapdoc_cx_adoc_textblocks
          EXPORTING detail = |Missing value for &{ key }&|.
      ENDIF.
      result = result && <binding>-val.
      offset = last + 1.
    ENDWHILE.
  ENDMETHOD.

  METHOD from_itf.
    result = create( ).
    " without the comments
    LOOP AT lines INTO DATA(line) WHERE tdformat <> '/*'.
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
          DATA(idx) = lines( result->paragraphs ).
          IF idx = 0.
            result->add( line-tdline ).
            CONTINUE.
          ENDIF.
          ASSIGN result->paragraphs[ idx ] TO FIELD-SYMBOL(<p>).
          DATA(separator) = COND string( WHEN line-tdformat(1) = '/' THEN |\n|
                                          WHEN line-tdformat = '=' OR line-tdformat = '(' THEN ``
                                          ELSE ` ` ).
          <p>-text = <p>-text && separator && line-tdline.
        WHEN '*' OR 'AS'.
          result->add( line-tdline ).
        WHEN OTHERS.
          result->add( text = line-tdline style = CONV string( line-tdformat ) ).
      ENDCASE.
    ENDLOOP.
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
        result = |{ result }- |.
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
          result = |- { result }|.
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD to_html.
    DATA(in_list) = abap_false.
    LOOP AT paragraphs INTO DATA(p).
      DATA(body) = markup( paragraph = p html = abap_true ).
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
    IF lines( path ) >= 32 OR line_exists( path[ table_line = name ] ).
      output-error = |Cycle or depth limit at { name }|.
      RETURN.
    ENDIF.
    IF NOT line_exists( blocks[ name = name ] ).
      output-error = |Unknown block { name }|.
      RETURN.
    ENDIF.
    DATA(chain) = path.
    INSERT name INTO TABLE chain.
    IF NOT line_exists( output-dependencies[ table_line = name ] ).
      INSERT name INTO TABLE output-dependencies.
    ENDIF.
    DATA(v) = resolve( versions = blocks[ name = name ]-versions
                       language = language
                       on_date  = on_date
                       fallback = fallback ).
    IF v-approved = abap_false.
      output-error = |No valid approved version for { name }|.
      RETURN.
    ENDIF.
    LOOP AT v-content INTO DATA(row).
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
