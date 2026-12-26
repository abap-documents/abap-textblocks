CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA catalog TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    METHODS scenario FOR TESTING.
    METHODS language_case FOR TESTING.
    METHODS precedence FOR TESTING.
    METHODS no_match FOR TESTING.
    METHODS inclusive_dates FOR TESTING.
    METHODS bind_literally_once FOR TESTING.
    METHODS bind_keeps_blanks FOR TESTING.
    METHODS bind_errors FOR TESTING.
    "! version of the resolved template A in format TXT, 0 without a match
    METHODS version
      IMPORTING language      TYPE string
                company       TYPE string DEFAULT ``
                valid_on      TYPE d DEFAULT '20260101'
      RETURNING VALUE(result) TYPE i.
ENDCLASS.

CLASS ltcl_test IMPLEMENTATION.
  METHOD version.
    result = zabapdoc_cl_adoc_templates=>resolve( catalog  = catalog
                                                  id       = `A`
                                                  format   = `TXT`
                                                  language = language
                                                  company  = company
                                                  valid_on = valid_on )-version.
  ENDMETHOD.

  METHOD scenario.
    catalog = VALUE #(
      ( id = `A` format = `TXT` language = `EN` approved = abap_true version = 4 )
      ( id = `A` format = `TXT` language = `DE` approved = abap_true version = 2 )
      ( id = `A` format = `TXT` language = `DE` approved = abap_true valid_to = '20200101' version = 9 ) ).
    cl_abap_unit_assert=>assert_equals( act = version( language = `DE`
                                                       company  = `X` )
                                        exp = 2 ).
    DATA(b) = zabapdoc_cl_adoc_templates=>bind( source = `{{A}}/{{B}}`
                                                fields = VALUE #( ( name = `A` content = `x` )
                                                                  ( name = `B` content = `y` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = b-content
                                        exp = `x/y` ).
    b = zabapdoc_cl_adoc_templates=>bind( source = `{{X}}`
                                          fields = VALUE #( ) ).
    cl_abap_unit_assert=>assert_not_initial( b-error ).
  ENDMETHOD.

  METHOD language_case.
    catalog = VALUE #(
      ( id = `A` format = `TXT` language = `en` approved = abap_true version = 4 )
      ( id = `A` format = `TXT` language = `FR` approved = abap_true version = 2 ) ).
    cl_abap_unit_assert=>assert_equals( act = version( `fr` )
                                        exp = 2 ).
    " the fallback as well: a catalog that writes en
    cl_abap_unit_assert=>assert_equals( act = version( `DE` )
                                        exp = 4 ).
  ENDMETHOD.

  METHOD precedence.
    catalog = VALUE #(
      ( id = `A` format = `TXT` language = `EN` company = `X` approved = abap_true version = 9 )
      ( id = `A` format = `TXT` language = `DE` approved = abap_true version = 3 )
      ( id = `A` format = `TXT` language = `DE` approved = abap_true version = 5 )
      ( id = `A` format = `TXT` language = `DE` approved = abap_true version = 4 )
      ( id = `A` format = `TXT` language = `DE` company = `Y` approved = abap_true version = 1 ) ).
    " the language before the company, then the highest version
    cl_abap_unit_assert=>assert_equals( act = version( language = `DE`
                                                       company  = `X` )
                                        exp = 5 ).
    " the company before the version
    cl_abap_unit_assert=>assert_equals( act = version( language = `DE`
                                                       company  = `Y` )
                                        exp = 1 ).
  ENDMETHOD.

  METHOD no_match.
    catalog = VALUE #(
      ( id = `A` format = `TXT` language = `EN` version = 1 )
      ( id = `A` format = `PDF` language = `EN` approved = abap_true version = 2 )
      ( id = `B` format = `TXT` language = `EN` approved = abap_true version = 3 )
      ( id = `A` format = `TXT` language = `EN` company = `Y` approved = abap_true version = 4 )
      ( id = `A` format = `TXT` language = `FR` approved = abap_true version = 5 ) ).
    cl_abap_unit_assert=>assert_equals( act = version( language = `DE`
                                                       company  = `X` )
                                        exp = 0 ).
  ENDMETHOD.

  METHOD inclusive_dates.
    catalog = VALUE #(
      ( id = `A` format = `TXT` language = `EN` approved = abap_true version = 1
        valid_from = '20260110' valid_to = '20260120' ) ).
    cl_abap_unit_assert=>assert_equals( act = version( language = `EN`
                                                       valid_on = '20260109' )
                                        exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = version( language = `EN`
                                                       valid_on = '20260110' )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = version( language = `EN`
                                                       valid_on = '20260120' )
                                        exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = version( language = `EN`
                                                       valid_on = '20260121' )
                                        exp = 0 ).
  ENDMETHOD.

  METHOD bind_literally_once.
    DATA(b) = zabapdoc_cl_adoc_templates=>bind( source = `a {{A}} b {{A}}{{B}} }}`
                                                fields = VALUE #( ( name = `A` content = `{{B}}` )
                                                                  ( name = `B` content = ` ` ) ) ).
    cl_abap_unit_assert=>assert_initial( b-error ).
    cl_abap_unit_assert=>assert_equals( act = b-content
                                        exp = `a {{B}} b {{B}}  }}` ).
  ENDMETHOD.

  METHOD bind_keeps_blanks.
    DATA(b) = zabapdoc_cl_adoc_templates=>bind( source = ` Dear {{NAME}},  {{NAME }} `
                                                fields = VALUE #( ( name = `NAME` content = `Ada` ) ) ).
    cl_abap_unit_assert=>assert_initial( b-error ).
    cl_abap_unit_assert=>assert_equals( act = b-content
                                        exp = ` Dear Ada,  Ada ` ).
  ENDMETHOD.

  METHOD bind_errors.
    DATA(b) = zabapdoc_cl_adoc_templates=>bind( source = `x{{A}}{{B`
                                                fields = VALUE #( ( name = `A` content = `y` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = b-error
                                        exp = `UNCLOSED` ).
    cl_abap_unit_assert=>assert_initial( b-content ).
    " names are case-sensitive
    b = zabapdoc_cl_adoc_templates=>bind( source = `{{A}}{{a}}`
                                          fields = VALUE #( ( name = `A` content = `y` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = b-error
                                        exp = `MISSING a` ).
    cl_abap_unit_assert=>assert_initial( b-content ).
  ENDMETHOD.
ENDCLASS.
