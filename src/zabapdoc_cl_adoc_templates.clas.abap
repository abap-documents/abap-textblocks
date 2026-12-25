CLASS zabapdoc_cl_adoc_templates DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_template,
             id TYPE string, company TYPE string, language TYPE string, format TYPE string,
             version TYPE i, approved TYPE abap_bool, valid_from TYPE d, valid_to TYPE d,
             source TYPE string, parent TYPE string,
           END OF ty_template,
           ty_catalog TYPE STANDARD TABLE OF ty_template WITH EMPTY KEY,
           BEGIN OF ty_field, name TYPE string, content TYPE string, END OF ty_field,
           ty_fields TYPE STANDARD TABLE OF ty_field WITH EMPTY KEY,
           BEGIN OF ty_result, content TYPE string, error TYPE string, END OF ty_result.
    CLASS-METHODS resolve IMPORTING catalog TYPE ty_catalog id TYPE string company TYPE string
      language TYPE string format TYPE string valid_on TYPE d RETURNING VALUE(result) TYPE ty_template.
    CLASS-METHODS bind IMPORTING source TYPE string fields TYPE ty_fields RETURNING VALUE(result) TYPE ty_result.
ENDCLASS.

CLASS zabapdoc_cl_adoc_templates IMPLEMENTATION.
  METHOD resolve.
    DATA best TYPE i.
    DATA score TYPE i.
    DATA(wanted) = to_upper( language ).
    LOOP AT catalog INTO DATA(row) WHERE id = id AND format = format AND approved = abap_true.
      CHECK row-valid_from <= valid_on AND ( row-valid_to IS INITIAL OR row-valid_to >= valid_on ).
      CHECK row-company IS INITIAL OR row-company = company.
      " a language in any case, as zabapdoc_cl_adoc_textblocks=>resolve reads it
      DATA(row_language) = to_upper( row-language ).
      CHECK row_language = wanted OR row_language = `EN`.
      score = 1.
      IF row_language = wanted. score = score + 2. ENDIF.
      IF row-company = company. score = score + 1. ENDIF.
      IF score > best OR ( score = best AND row-version > result-version ).
        best = score.
        result = row.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
  METHOD bind.
    DATA(rest) = source.
    DATA prefix TYPE string.
    DATA tail TYPE string.
    DATA token TYPE string.
    WHILE rest CS '{{'.
      SPLIT rest AT '{{' INTO prefix tail.
      IF tail NS '}}'. result-error = 'UNCLOSED'. CLEAR result-content. RETURN. ENDIF.
      SPLIT tail AT '}}' INTO token rest.
      READ TABLE fields INTO DATA(field) WITH KEY name = token.
      IF sy-subrc <> 0 OR token IS INITIAL.
        result-error = |MISSING { token }|. CLEAR result-content. RETURN.
      ENDIF.
      result-content = result-content && prefix && field-content.
    ENDWHILE.
    result-content = result-content && rest.
  ENDMETHOD.
ENDCLASS.
