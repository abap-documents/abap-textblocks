CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS scenario FOR TESTING.
    METHODS language_case FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD scenario.
    DATA t TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    t = VALUE #( ( id = `A` format = `TXT` language = `EN` approved = abap_true version = 4 )
                 ( id = `A` format = `TXT` language = `FR` approved = abap_true version = 2 )
                 ( id = `A` format = `TXT` language = `FR` approved = abap_true valid_to = '20200101' version = 9 ) ).
    DATA(r) = zabapdoc_cl_adoc_templates=>resolve( catalog = t id = `A` format = `TXT` language = `FR` company = `X` valid_on = '20260101' ).
    cl_abap_unit_assert=>assert_equals( act = r-version exp = 2 ).
    DATA(b) = zabapdoc_cl_adoc_templates=>bind( source = `{{A}}/{{B}}` fields = VALUE #( ( name = `A` content = `x` ) ( name = `B` content = `y` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = b-content exp = `x/y` ).
    b = zabapdoc_cl_adoc_templates=>bind( source = `{{X}}` fields = VALUE #( ) ).
    cl_abap_unit_assert=>assert_not_initial( b-error ).
  ENDMETHOD.
  METHOD language_case.
    " a language is the same language in any case, as for zabapdoc_cl_adoc_textblocks=>resolve
    DATA t TYPE zabapdoc_cl_adoc_templates=>ty_catalog.
    t = VALUE #( ( id = `A` format = `TXT` language = `EN` approved = abap_true version = 4 )
                 ( id = `A` format = `TXT` language = `FR` approved = abap_true version = 2 )
                 ( id = `B` format = `TXT` language = `en` approved = abap_true version = 7 ) ).
    DATA(r) = zabapdoc_cl_adoc_templates=>resolve( catalog = t id = `A` format = `TXT` language = `fr` company = `` valid_on = '20260101' ).
    cl_abap_unit_assert=>assert_equals( act = r-version exp = 2 ).
    " the fallback as well: a catalog that writes en
    r = zabapdoc_cl_adoc_templates=>resolve( catalog = t id = `B` format = `TXT` language = `DE` company = `` valid_on = '20260101' ).
    cl_abap_unit_assert=>assert_equals( act = r-version exp = 7 ).
  ENDMETHOD.
ENDCLASS.
