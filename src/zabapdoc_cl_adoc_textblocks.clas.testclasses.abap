CLASS ltcl_blocks DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS valid_version FOR TESTING.
    METHODS escape_once FOR TESTING.
    METHODS itf FOR TESTING.
    METHODS itf_literal FOR TESTING.
    METHODS missing FOR TESTING.
    METHODS commands FOR TESTING.
    METHODS formats FOR TESTING.
    METHODS literal_markup FOR TESTING.
    METHODS composition FOR TESTING.
    METHODS reuse_template FOR TESTING.
    METHODS lone_ampersands FOR TESTING.
    METHODS version_choice FOR TESTING.
    METHODS invalid_input FOR TESTING.
ENDCLASS.

CLASS ltcl_blocks IMPLEMENTATION.
  METHOD lone_ampersands.
    " an ampersand that opens no placeholder is text, also right in front of one
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA temp1 TYPE string_table.
    block = zabapdoc_cl_adoc_textblocks=>create( )->add( `A & B &&NO& & C& `
      )->set( name = `NO` value = `7` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_text( ) exp = `A & B &7 & C& ` ).
    CLEAR temp1.
    INSERT `NO` INTO TABLE temp1.
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( ) exp = temp1 ).
  ENDMETHOD.

  METHOD version_choice.
    DATA temp3 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp4 LIKE LINE OF temp3.
    DATA v LIKE temp3.
    CLEAR temp3.
    CLEAR temp4.
    temp4-language = `EN`.
    temp4-approved = abap_true.
    temp4-revision = 9.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-language = `FR`.
    temp4-approved = abap_true.
    temp4-revision = 2.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-language = `FR`.
    temp4-approved = abap_true.
    temp4-revision = 4.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-language = `FR`.
    temp4-approved = abap_true.
    temp4-revision = 3.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-language = `FR`.
    temp4-approved = abap_true.
    temp4-revision = 5.
    temp4-valid_from = `20260102`.
    INSERT temp4 INTO TABLE temp3.
    v = temp3.
    " the language before the revision, and no version before its first day
    cl_abap_unit_assert=>assert_equals(
        act = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `FR` on_date = `20260101` )-revision
        exp = 4 ).
    cl_abap_unit_assert=>assert_equals(
        act = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `FR` on_date = `20260102` )-revision
        exp = 5 ).
    " neither the language nor the fallback
    cl_abap_unit_assert=>assert_initial(
        zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `DE` on_date = `20260101` fallback = `IT` ) ).
  ENDMETHOD.

  METHOD invalid_input.
        DATA error TYPE REF TO zabapdoc_cx_adoc_textblocks.
    TRY.
        zabapdoc_cl_adoc_textblocks=>create( )->add( text = `A` style = `H2` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->get_text( ) exp = `Unknown paragraph style H2` ).
    ENDTRY.
    TRY.
        zabapdoc_cl_adoc_textblocks=>create( )->set( name = `&NO&` value = `1` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->get_text( ) exp = `Invalid placeholder name &NO&` ).
    ENDTRY.
  ENDMETHOD.

  METHOD valid_version.
    DATA temp5 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp6 LIKE LINE OF temp5.
    DATA v LIKE temp5.
    DATA a TYPE zabapdoc_cl_adoc_textblocks=>ty_version.
    DATA b TYPE zabapdoc_cl_adoc_textblocks=>ty_version.
    CLEAR temp5.
    CLEAR temp6.
    temp6-language = `EN`.
    temp6-approved = abap_true.
    temp6-revision = 1.
    INSERT temp6 INTO TABLE temp5.
    CLEAR temp6.
    temp6-language = `FR`.
    temp6-approved = abap_true.
    temp6-revision = 2.
    temp6-valid_to = `20260101`.
    INSERT temp6 INTO TABLE temp5.
    CLEAR temp6.
    temp6-language = `FR`.
    temp6-approved = abap_false.
    temp6-revision = 3.
    INSERT temp6 INTO TABLE temp5.
    v = temp5.
    a = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `fr` on_date = `20260101` ).
    b = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `fr` on_date = `20260102` ).
    cl_abap_unit_assert=>assert_equals( act = a-revision exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = b-revision exp = 1 ).
  ENDMETHOD.

  METHOD escape_once.
    cl_abap_unit_assert=>assert_equals(
      act = zabapdoc_cl_adoc_textblocks=>create( )->add( `&Name& / &NAME&`
        )->set( name = `name` value = `old` )->set( name = `NAME` value = `<x>&ID&` )->to_html( )
      exp = `<p>&lt;x&gt;&amp;ID&amp; / &lt;x&gt;&amp;ID&amp;</p>` ).
  ENDMETHOD.

  METHOD itf_literal.
    " the SAPscript editor stores a typed & or < between two marks, <(> and <)>:
    " what stands there is text, never a placeholder
    DATA temp7 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp8 LIKE LINE OF temp7.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA temp9 TYPE string_table.
    DATA copy TYPE REF TO zabapdoc_cl_adoc_textblocks.
    CLEAR temp7.
    temp8-tdformat = '*'.
    temp8-tdline = `Smith<(>&<)>Sons<(>&<)>Co for &NAME&`.
    INSERT temp8 INTO TABLE temp7.
    temp8-tdformat = '*'.
    temp8-tdline = `R<(>&<)>D <(><<)> 5 % <(>open`.
    INSERT temp8 INTO TABLE temp7.
    block = zabapdoc_cl_adoc_textblocks=>from_itf( temp7 ).
    block->set( name = `NAME` value = `<(>&NAME&<)>` ).
    CLEAR temp9.
    INSERT `NAME` INTO TABLE temp9.
    cl_abap_unit_assert=>assert_equals(
      act = block->placeholders( )
      exp = temp9 ).
    cl_abap_unit_assert=>assert_equals(
      act = block->to_text( )
      exp = |Smith&Sons&Co for <(>&NAME&<)>\nR&D < 5 % <(>open| ).
    block->set( name = `NAME` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals(
      act = block->to_html( )
      exp = `<p>Smith&amp;Sons&amp;Co for Ada</p><p>R&amp;D &lt; 5 % &lt;(&gt;open</p>` ).
    " the stored template keeps them
    copy = zabapdoc_cl_adoc_textblocks=>from_itf( block->template( ) ).
    copy->set( name = `NAME` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals( act = copy->to_text( ) exp = block->to_text( ) ).
  ENDMETHOD.

  METHOD itf.
    DATA temp11 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp12 LIKE LINE OF temp11.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    CLEAR temp11.
    CLEAR temp12.
    temp12-tdformat = '*'.
    temp12-tdline = `Dear`.
    INSERT temp12 INTO TABLE temp11.
    CLEAR temp12.
    temp12-tdline = `&WHO&`.
    INSERT temp12 INTO TABLE temp11.
    CLEAR temp12.
    temp12-tdformat = '='.
    temp12-tdline = `,`.
    INSERT temp12 INTO TABLE temp11.
    CLEAR temp12.
    temp12-tdformat = '/*'.
    temp12-tdline = `private`.
    INSERT temp12 INTO TABLE temp11.
    CLEAR temp12.
    temp12-tdformat = '/'.
    temp12-tdline = `Welcome`.
    INSERT temp12 INTO TABLE temp11.
    CLEAR temp12.
    temp12-tdformat = 'LI'.
    temp12-tdline = `One`.
    INSERT temp12 INTO TABLE temp11.
    CLEAR temp12.
    temp12-tdformat = 'LI'.
    temp12-tdline = `Two`.
    INSERT temp12 INTO TABLE temp11.
    block = zabapdoc_cl_adoc_textblocks=>from_itf( temp11 ).
    block->set( name = `who` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals(
      act = block->to_html( )
      exp = `<p>Dear Ada,<br>Welcome</p><ul><li>One</li><li>Two</li></ul>` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_text( ) exp = |Dear Ada,\nWelcome\n- One\n- Two| ).
  ENDMETHOD.

  METHOD missing.
        DATA error TYPE REF TO zabapdoc_cx_adoc_textblocks.
    TRY.
        zabapdoc_cl_adoc_textblocks=>create( )->add( `&MISSING&` )->to_text( ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->detail exp = `Missing value for &MISSING&` ).
    ENDTRY.
  ENDMETHOD.

  METHOD commands.
        DATA temp13 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
        DATA temp14 LIKE LINE OF temp13.
    TRY.
        CLEAR temp13.
        temp14-tdformat = '/:'.
        temp14-tdline = `INCLUDE X`.
        INSERT temp14 INTO TABLE temp13.
        zabapdoc_cl_adoc_textblocks=>from_itf( temp13 ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD formats.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA lines_out TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    FIELD-SYMBOLS <temp15> LIKE LINE OF lines_out.
    DATA temp16 LIKE sy-tabix.
    DATA temp17 TYPE string_table.
    block = zabapdoc_cl_adoc_textblocks=>create( )->add( text = `Order &NO&` style = `B`
      )->set( name = `NO` value = `4711` ).
    lines_out = block->document_lines( ).
    temp16 = sy-tabix.
    READ TABLE lines_out INDEX 1 ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp15>-tdline exp = `<b>Order 4711</b>` ).
    block->add_if( enabled = abap_false text = `&SKIP&` )->add_if( enabled = abap_true text = `&no& &city&` ).
    CLEAR temp17.
    INSERT `CITY` INTO TABLE temp17.
    INSERT `NO` INTO TABLE temp17.
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( ) exp = temp17 ).
  ENDMETHOD.

  METHOD literal_markup.
    TRY.
        zabapdoc_cl_adoc_textblocks=>create( )->add( `&X&` )->set(
            name = `X` value = `<b>payload</b>` )->document_lines( ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD reuse_template.
    DATA first TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA second TYPE REF TO zabapdoc_cl_adoc_textblocks.
    first = zabapdoc_cl_adoc_textblocks=>create( )->add( `&NAME&`
      )->set( name = `NAME` value = `First` ).
    second = zabapdoc_cl_adoc_textblocks=>from_itf( first->template( ) ).
    second->set( name = `NAME` value = `Second` ).
    cl_abap_unit_assert=>assert_equals( act = second->to_text( ) exp = `Second` ).
    cl_abap_unit_assert=>assert_equals( act = first->to_text( ) exp = `First` ).
  ENDMETHOD.

  METHOD composition.
    DATA child TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA parent TYPE REF TO zabapdoc_cl_adoc_textblocks.
    child = zabapdoc_cl_adoc_textblocks=>create( )->add( `&ID&` ).
    parent = zabapdoc_cl_adoc_textblocks=>create( )->add( text = `A & B` style = `H1`
      )->include_block( child )->set( name = `ID` value = `7` ).
    child->add( `late` ).
    cl_abap_unit_assert=>assert_equals( act = parent->to_html( ) exp = `<h1>A &amp; B</h1><p>7</p>` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_nested DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA blocks TYPE zabapdoc_cl_adoc_textblocks=>ty_collection.
    METHODS setup.
    METHODS nested FOR TESTING.
    METHODS cycle FOR TESTING.
    METHODS unknown_block FOR TESTING.
    METHODS not_approved FOR TESTING.
    METHODS expand
      IMPORTING
        root          TYPE string DEFAULT `A`
      RETURNING
        VALUE(result) TYPE zabapdoc_cl_adoc_textblocks=>ty_expansion.
ENDCLASS.

CLASS ltcl_nested IMPLEMENTATION.
  METHOD setup.
    DATA temp19 TYPE zabapdoc_cl_adoc_textblocks=>ty_collection.
    DATA temp20 LIKE LINE OF temp19.
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp2 LIKE LINE OF temp1.
    DATA temp5 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp6 LIKE LINE OF temp5.
    DATA temp3 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp4 LIKE LINE OF temp3.
    DATA temp7 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp8 LIKE LINE OF temp7.
    CLEAR temp19.
    temp20-name = `A`.
    CLEAR temp1.
    temp2-language = `EN`.
    temp2-approved = abap_true.
    CLEAR temp5.
    temp6-tdformat = `H1`.
    temp6-tdline = `Start`.
    INSERT temp6 INTO TABLE temp5.
    temp6-tdformat = `IN`.
    temp6-tdline = `B`.
    INSERT temp6 INTO TABLE temp5.
    temp6-tdformat = `IN`.
    temp6-tdline = `B`.
    INSERT temp6 INTO TABLE temp5.
    temp2-content = temp5.
    INSERT temp2 INTO TABLE temp1.
    temp20-versions = temp1.
    INSERT temp20 INTO TABLE temp19.
    temp20-name = `B`.
    CLEAR temp3.
    temp4-language = `FR`.
    temp4-approved = abap_true.
    CLEAR temp7.
    temp8-tdformat = `P`.
    temp8-tdline = `Bonjour`.
    INSERT temp8 INTO TABLE temp7.
    temp4-content = temp7.
    INSERT temp4 INTO TABLE temp3.
    temp20-versions = temp3.
    INSERT temp20 INTO TABLE temp19.
    blocks = temp19.
  ENDMETHOD.

  METHOD expand.
    result = zabapdoc_cl_adoc_textblocks=>expand_collection(
        blocks = blocks root = root language = `FR` on_date = '20270101' ).
  ENDMETHOD.

  METHOD nested.
    DATA r TYPE zabapdoc_cl_adoc_textblocks=>ty_expansion.
    DATA temp21 TYPE string_table.
    r = expand( ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_textblocks=>from_itf( r-content )->to_text( )
                                        exp = |Start\nBonjour\nBonjour| ).
    " in the order of the visit, a block included twice is listed once
    CLEAR temp21.
    INSERT `A` INTO TABLE temp21.
    INSERT `B` INTO TABLE temp21.
    cl_abap_unit_assert=>assert_equals( act = r-dependencies exp = temp21 ).
  ENDMETHOD.

  METHOD cycle.
    FIELD-SYMBOLS <temp23> LIKE LINE OF blocks.
    DATA temp24 LIKE sy-tabix.
    FIELD-SYMBOLS <temp5> LIKE LINE OF <temp23>-versions.
    DATA temp6 LIKE sy-tabix.
    DATA temp9 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp10 LIKE LINE OF temp9.
    DATA r TYPE zabapdoc_cl_adoc_textblocks=>ty_expansion.
    temp24 = sy-tabix.
    READ TABLE blocks WITH KEY name = `B` ASSIGNING <temp23>.
    sy-tabix = temp24.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp6 = sy-tabix.
    READ TABLE <temp23>-versions INDEX 1 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    CLEAR temp9.
    temp10-tdformat = `IN`.
    temp10-tdline = `A`.
    INSERT temp10 INTO TABLE temp9.
    <temp5>-content = temp9.
    r = expand( ).
    cl_abap_unit_assert=>assert_equals( act = r-error exp = `Cycle or depth limit at A` ).
    cl_abap_unit_assert=>assert_initial( r-content ).
  ENDMETHOD.

  METHOD unknown_block.
    FIELD-SYMBOLS <temp25> LIKE LINE OF blocks.
    DATA temp26 LIKE sy-tabix.
    FIELD-SYMBOLS <temp7> LIKE LINE OF <temp25>-versions.
    DATA temp8 LIKE sy-tabix.
    DATA temp11 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp12 LIKE LINE OF temp11.
    DATA r TYPE zabapdoc_cl_adoc_textblocks=>ty_expansion.
    temp26 = sy-tabix.
    READ TABLE blocks WITH KEY name = `B` ASSIGNING <temp25>.
    sy-tabix = temp26.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp8 = sy-tabix.
    READ TABLE <temp25>-versions INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    CLEAR temp11.
    temp12-tdformat = `IN`.
    temp12-tdline = `C`.
    INSERT temp12 INTO TABLE temp11.
    <temp7>-content = temp11.
    r = expand( ).
    cl_abap_unit_assert=>assert_equals( act = r-error exp = `Unknown block C` ).
    cl_abap_unit_assert=>assert_initial( r-content ).
  ENDMETHOD.

  METHOD not_approved.
    FIELD-SYMBOLS <temp27> LIKE LINE OF blocks.
    DATA temp28 LIKE sy-tabix.
    FIELD-SYMBOLS <temp9> LIKE LINE OF <temp27>-versions.
    DATA temp10 LIKE sy-tabix.
    temp28 = sy-tabix.
    READ TABLE blocks WITH KEY name = `B` ASSIGNING <temp27>.
    sy-tabix = temp28.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp10 = sy-tabix.
    READ TABLE <temp27>-versions INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp9>-approved = abap_false.
    cl_abap_unit_assert=>assert_equals( act = expand( `B` )-error exp = `No valid approved version for B` ).
  ENDMETHOD.
ENDCLASS.
