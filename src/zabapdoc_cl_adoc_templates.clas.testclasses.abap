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
    DATA temp1 TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    DATA temp2 LIKE LINE OF temp1.
    DATA temp3 TYPE zabapdoc_cl_adoc_templates=>ty_fields.
    DATA temp4 LIKE LINE OF temp3.
    DATA b TYPE zabapdoc_cl_adoc_templates=>ty_result.
    DATA temp5 TYPE zabapdoc_cl_adoc_templates=>ty_fields.
    CLEAR temp1.
    CLEAR temp2.
    temp2-id = `A`.
    temp2-format = `TXT`.
    temp2-language = `EN`.
    temp2-approved = abap_true.
    temp2-version = 4.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-id = `A`.
    temp2-format = `TXT`.
    temp2-language = `DE`.
    temp2-approved = abap_true.
    temp2-version = 2.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-id = `A`.
    temp2-format = `TXT`.
    temp2-language = `DE`.
    temp2-approved = abap_true.
    temp2-valid_to = '20200101'.
    temp2-version = 9.
    INSERT temp2 INTO TABLE temp1.
    catalog = temp1.
    cl_abap_unit_assert=>assert_equals( act = version( language = `DE`
                                                       company  = `X` )
                                        exp = 2 ).
    CLEAR temp3.
    temp4-name = `A`.
    temp4-content = `x`.
    INSERT temp4 INTO TABLE temp3.
    temp4-name = `B`.
    temp4-content = `y`.
    INSERT temp4 INTO TABLE temp3.
    b = zabapdoc_cl_adoc_templates=>bind( source = `{{A}}/{{B}}`
                                                fields = temp3 ).
    cl_abap_unit_assert=>assert_equals( act = b-content
                                        exp = `x/y` ).
    CLEAR temp5.
    b = zabapdoc_cl_adoc_templates=>bind( source = `{{X}}`
                                          fields = temp5 ).
    cl_abap_unit_assert=>assert_not_initial( b-error ).
  ENDMETHOD.

  METHOD language_case.
    DATA temp6 TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    DATA temp7 LIKE LINE OF temp6.
    CLEAR temp6.
    temp7-id = `A`.
    temp7-format = `TXT`.
    temp7-language = `en`.
    temp7-approved = abap_true.
    temp7-version = 4.
    INSERT temp7 INTO TABLE temp6.
    temp7-id = `A`.
    temp7-format = `TXT`.
    temp7-language = `FR`.
    temp7-approved = abap_true.
    temp7-version = 2.
    INSERT temp7 INTO TABLE temp6.
    catalog = temp6.
    cl_abap_unit_assert=>assert_equals( act = version( `fr` )
                                        exp = 2 ).
    " the fallback as well: a catalog that writes en
    cl_abap_unit_assert=>assert_equals( act = version( `DE` )
                                        exp = 4 ).
  ENDMETHOD.

  METHOD precedence.
    DATA temp8 TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    DATA temp9 LIKE LINE OF temp8.
    CLEAR temp8.
    CLEAR temp9.
    temp9-id = `A`.
    temp9-format = `TXT`.
    temp9-language = `EN`.
    temp9-company = `X`.
    temp9-approved = abap_true.
    temp9-version = 9.
    INSERT temp9 INTO TABLE temp8.
    CLEAR temp9.
    temp9-id = `A`.
    temp9-format = `TXT`.
    temp9-language = `DE`.
    temp9-approved = abap_true.
    temp9-version = 3.
    INSERT temp9 INTO TABLE temp8.
    CLEAR temp9.
    temp9-id = `A`.
    temp9-format = `TXT`.
    temp9-language = `DE`.
    temp9-approved = abap_true.
    temp9-version = 5.
    INSERT temp9 INTO TABLE temp8.
    CLEAR temp9.
    temp9-id = `A`.
    temp9-format = `TXT`.
    temp9-language = `DE`.
    temp9-approved = abap_true.
    temp9-version = 4.
    INSERT temp9 INTO TABLE temp8.
    CLEAR temp9.
    temp9-id = `A`.
    temp9-format = `TXT`.
    temp9-language = `DE`.
    temp9-company = `Y`.
    temp9-approved = abap_true.
    temp9-version = 1.
    INSERT temp9 INTO TABLE temp8.
    catalog = temp8.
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
    DATA temp10 TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    DATA temp11 LIKE LINE OF temp10.
    CLEAR temp10.
    CLEAR temp11.
    temp11-id = `A`.
    temp11-format = `TXT`.
    temp11-language = `EN`.
    temp11-version = 1.
    INSERT temp11 INTO TABLE temp10.
    CLEAR temp11.
    temp11-id = `A`.
    temp11-format = `PDF`.
    temp11-language = `EN`.
    temp11-approved = abap_true.
    temp11-version = 2.
    INSERT temp11 INTO TABLE temp10.
    CLEAR temp11.
    temp11-id = `B`.
    temp11-format = `TXT`.
    temp11-language = `EN`.
    temp11-approved = abap_true.
    temp11-version = 3.
    INSERT temp11 INTO TABLE temp10.
    CLEAR temp11.
    temp11-id = `A`.
    temp11-format = `TXT`.
    temp11-language = `EN`.
    temp11-company = `Y`.
    temp11-approved = abap_true.
    temp11-version = 4.
    INSERT temp11 INTO TABLE temp10.
    CLEAR temp11.
    temp11-id = `A`.
    temp11-format = `TXT`.
    temp11-language = `FR`.
    temp11-approved = abap_true.
    temp11-version = 5.
    INSERT temp11 INTO TABLE temp10.
    catalog = temp10.
    cl_abap_unit_assert=>assert_equals( act = version( language = `DE`
                                                       company  = `X` )
                                        exp = 0 ).
  ENDMETHOD.

  METHOD inclusive_dates.
    DATA temp12 TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    DATA temp13 LIKE LINE OF temp12.
    CLEAR temp12.
    temp13-id = `A`.
    temp13-format = `TXT`.
    temp13-language = `EN`.
    temp13-approved = abap_true.
    temp13-version = 1.
    temp13-valid_from = '20260110'.
    temp13-valid_to = '20260120'.
    INSERT temp13 INTO TABLE temp12.
    catalog = temp12.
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
    DATA temp14 TYPE zabapdoc_cl_adoc_templates=>ty_fields.
    DATA temp15 LIKE LINE OF temp14.
    DATA b TYPE zabapdoc_cl_adoc_templates=>ty_result.
    CLEAR temp14.
    temp15-name = `A`.
    temp15-content = `{{B}}`.
    INSERT temp15 INTO TABLE temp14.
    temp15-name = `B`.
    temp15-content = ` `.
    INSERT temp15 INTO TABLE temp14.
    b = zabapdoc_cl_adoc_templates=>bind( source = `a {{A}} b {{A}}{{B}} }}`
                                                fields = temp14 ).
    cl_abap_unit_assert=>assert_initial( b-error ).
    cl_abap_unit_assert=>assert_equals( act = b-content
                                        exp = `a {{B}} b {{B}}  }}` ).
  ENDMETHOD.

  METHOD bind_keeps_blanks.
    DATA temp16 TYPE zabapdoc_cl_adoc_templates=>ty_fields.
    DATA temp17 LIKE LINE OF temp16.
    DATA b TYPE zabapdoc_cl_adoc_templates=>ty_result.
    CLEAR temp16.
    temp17-name = `NAME`.
    temp17-content = `Ada`.
    INSERT temp17 INTO TABLE temp16.
    b = zabapdoc_cl_adoc_templates=>bind( source = ` Dear {{NAME}},  {{NAME }} `
                                                fields = temp16 ).
    cl_abap_unit_assert=>assert_initial( b-error ).
    cl_abap_unit_assert=>assert_equals( act = b-content
                                        exp = ` Dear Ada,  Ada ` ).
  ENDMETHOD.

  METHOD bind_errors.
    DATA temp18 TYPE zabapdoc_cl_adoc_templates=>ty_fields.
    DATA temp19 LIKE LINE OF temp18.
    DATA b TYPE zabapdoc_cl_adoc_templates=>ty_result.
    DATA temp20 TYPE zabapdoc_cl_adoc_templates=>ty_fields.
    DATA temp21 LIKE LINE OF temp20.
    CLEAR temp18.
    temp19-name = `A`.
    temp19-content = `y`.
    INSERT temp19 INTO TABLE temp18.
    b = zabapdoc_cl_adoc_templates=>bind( source = `x{{A}}{{B`
                                                fields = temp18 ).
    cl_abap_unit_assert=>assert_equals( act = b-error
                                        exp = `UNCLOSED` ).
    cl_abap_unit_assert=>assert_initial( b-content ).
    " names are case-sensitive
    CLEAR temp20.
    temp21-name = `A`.
    temp21-content = `y`.
    INSERT temp21 INTO TABLE temp20.
    b = zabapdoc_cl_adoc_templates=>bind( source = `{{A}}{{a}}`
                                          fields = temp20 ).
    cl_abap_unit_assert=>assert_equals( act = b-error
                                        exp = `MISSING a` ).
    cl_abap_unit_assert=>assert_initial( b-content ).
  ENDMETHOD.
ENDCLASS.
