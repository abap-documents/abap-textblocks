CLASS zabapdoc_cl_adoc_templates DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_template,
             id TYPE string, company TYPE string, language TYPE string, format TYPE string,
             version TYPE i, approved TYPE abap_bool, valid_from TYPE d, valid_to TYPE d,
             source TYPE string, parent TYPE string,
           END OF ty_template,
           ty_catalog TYPE STANDARD TABLE OF ty_template WITH DEFAULT KEY,
           BEGIN OF ty_field, name TYPE string, content TYPE string, END OF ty_field,
           ty_fields TYPE STANDARD TABLE OF ty_field WITH DEFAULT KEY,
           BEGIN OF ty_result, content TYPE string, error TYPE string, END OF ty_result.
    "! Select the approved template valid on the date: the language before EN, then the company
    "! before a row without one, then the highest version. An initial result means no match.
    CLASS-METHODS resolve
      IMPORTING
        catalog       TYPE ty_catalog
        id            TYPE string
        company       TYPE string
        language      TYPE string
        format        TYPE string
        valid_on      TYPE d
      RETURNING
        VALUE(result) TYPE ty_template.
    "! Replace each {{NAME}} once by the content of the field, literally. The names are case-sensitive,
    "! blanks before the }} are ignored. Content is initial if error is filled:
    "! UNCLOSED for a {{ without }}, MISSING and the name for an unknown or empty name.
    CLASS-METHODS bind
      IMPORTING
        source        TYPE string
        fields        TYPE ty_fields
      RETURNING
        VALUE(result) TYPE ty_result.
ENDCLASS.

CLASS zabapdoc_cl_adoc_templates IMPLEMENTATION.
  METHOD resolve.
    DATA best TYPE i.
    DATA wanted TYPE string.
    DATA row LIKE LINE OF catalog.
      DATA row_language TYPE string.
      DATA score TYPE i.
    wanted = to_upper( language ).
    LOOP AT catalog INTO row WHERE id = id AND format = format AND approved = abap_true.
      IF row-valid_from > valid_on OR ( row-valid_to IS NOT INITIAL AND row-valid_to < valid_on )
          OR ( row-company IS NOT INITIAL AND row-company <> company ).
        CONTINUE.
      ENDIF.
      " a language in any case, as zabapdoc_cl_adoc_textblocks=>resolve reads it
      row_language = to_upper( row-language ).
      IF row_language <> wanted AND row_language <> `EN`.
        CONTINUE.
      ENDIF.
      score = 1.
      IF row_language = wanted.
        score = score + 2.
      ENDIF.
      IF row-company = company.
        score = score + 1.
      ENDIF.
      IF score > best OR ( score = best AND row-version > result-version ).
        best = score.
        result = row.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD bind.
    FIELD-SYMBOLS <field> TYPE ty_field.
    DATA rest LIKE source.
      DATA prefix TYPE string.
      DATA tail TYPE string.
      DATA token TYPE string.
    rest = source.
    WHILE rest CS '{{'.
      " not SPLIT: into single fields it can drop the blanks before a {{ and at the end
      prefix = substring_before( val = rest sub = '{{' ).
      tail = substring_after( val = rest sub = '{{' ).
      IF tail NS '}}'.
        CLEAR result.
        result-error = 'UNCLOSED'.
        RETURN.
      ENDIF.
      token = shift_right( val = substring_before( val = tail sub = '}}' ) sub = ` ` ).
      rest = substring_after( val = tail sub = '}}' ).
      UNASSIGN <field>.
      READ TABLE fields WITH KEY name = token ASSIGNING <field>.
      IF <field> IS NOT ASSIGNED OR token IS INITIAL.
        CLEAR result.
        result-error = |MISSING { token }|.
        RETURN.
      ENDIF.
      result-content = result-content && prefix && <field>-content.
    ENDWHILE.
    result-content = result-content && rest.
  ENDMETHOD.
ENDCLASS.
