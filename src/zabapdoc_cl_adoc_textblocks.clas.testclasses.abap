CLASS ltcl_blocks DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS valid_version FOR TESTING.
    METHODS escape_once FOR TESTING.
    METHODS itf FOR TESTING.
    METHODS missing FOR TESTING.
    METHODS commands FOR TESTING.
    METHODS formats FOR TESTING.
    METHODS literal_markup FOR TESTING.
    METHODS composition FOR TESTING.
    METHODS reuse_template FOR TESTING.
ENDCLASS.

CLASS ltcl_blocks IMPLEMENTATION.
  METHOD valid_version.
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp2 LIKE LINE OF temp1.
    DATA v LIKE temp1.
    DATA a TYPE zabapdoc_cl_adoc_textblocks=>ty_version.
    DATA b TYPE zabapdoc_cl_adoc_textblocks=>ty_version.
    CLEAR temp1.
    CLEAR temp2.
    temp2-language = `EN`.
    temp2-approved = abap_true.
    temp2-revision = 1.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-language = `DE`.
    temp2-approved = abap_true.
    temp2-revision = 2.
    temp2-valid_to = `20260101`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-language = `DE`.
    temp2-approved = abap_false.
    temp2-revision = 3.
    INSERT temp2 INTO TABLE temp1.
    v = temp1.
    a = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `de` on_date = `20260101` ).
    b = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `de` on_date = `20260102` ).
    cl_abap_unit_assert=>assert_equals( act = a-revision exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = b-revision exp = 1 ).
  ENDMETHOD.
  METHOD escape_once.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    block = zabapdoc_cl_adoc_textblocks=>create( )->add( `&Name& / &NAME&`
      )->set( name = `name` value = `old` )->set( name = `NAME` value = `<x>&ID&` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_html( )
      exp = `<p>&lt;x&gt;&amp;ID&amp; / &lt;x&gt;&amp;ID&amp;</p>` ).
  ENDMETHOD.

  METHOD itf.
    DATA temp3 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp4 LIKE LINE OF temp3.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    CLEAR temp3.
    CLEAR temp4.
    temp4-tdformat = '*'.
    temp4-tdline = `Dear`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-tdline = `&WHO&`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-tdformat = '='.
    temp4-tdline = `,`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-tdformat = '/*'.
    temp4-tdline = `private`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-tdformat = '/'.
    temp4-tdline = `Welcome`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-tdformat = 'LI'.
    temp4-tdline = `One`.
    INSERT temp4 INTO TABLE temp3.
    CLEAR temp4.
    temp4-tdformat = 'LI'.
    temp4-tdline = `Two`.
    INSERT temp4 INTO TABLE temp3.
    block = zabapdoc_cl_adoc_textblocks=>from_itf( temp3 ).
    block->set( name = `who` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_html( )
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
        DATA temp5 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
        DATA temp6 LIKE LINE OF temp5.
    TRY.
        CLEAR temp5.
        temp6-tdformat = '/:'.
        temp6-tdline = `INCLUDE X`.
        INSERT temp6 INTO TABLE temp5.
        zabapdoc_cl_adoc_textblocks=>from_itf( temp5 ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD formats.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA lines_out TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lines_out.
    DATA temp8 LIKE sy-tabix.
    DATA temp9 TYPE string_table.
    block = zabapdoc_cl_adoc_textblocks=>create( )->add( text = `Order &NO&` style = `B`
      )->set( name = `NO` value = `4711` ).
    lines_out = block->document_lines( ).
    temp8 = sy-tabix.
    READ TABLE lines_out INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp7>-tdline exp = `<b>Order 4711</b>` ).
    block->add_if( enabled = abap_false text = `&SKIP&` )->add_if( enabled = abap_true text = `&no& &city&` ).
    CLEAR temp9.
    INSERT `CITY` INTO TABLE temp9.
    INSERT `NO` INTO TABLE temp9.
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( ) exp = temp9 ).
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
    METHODS nested FOR TESTING.
ENDCLASS.
CLASS ltcl_nested IMPLEMENTATION.
  METHOD nested.
    DATA temp11 TYPE zabapdoc_cl_adoc_textblocks=>ty_collection.
    DATA temp12 LIKE LINE OF temp11.
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp2 LIKE LINE OF temp1.
    DATA temp5 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp7 LIKE LINE OF temp5.
    DATA temp3 TYPE zabapdoc_cl_adoc_textblocks=>ty_versions.
    DATA temp4 LIKE LINE OF temp3.
    DATA temp8 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp9 LIKE LINE OF temp8.
    DATA blocks LIKE temp11.
    DATA r TYPE zabapdoc_cl_adoc_textblocks=>ty_expansion.
    FIELD-SYMBOLS <temp13> LIKE LINE OF r-content.
    DATA temp14 LIKE sy-tabix.
    FIELD-SYMBOLS <temp15> LIKE LINE OF blocks.
    DATA temp16 LIKE sy-tabix.
    FIELD-SYMBOLS <temp5> LIKE LINE OF <temp15>-versions.
    DATA temp6 LIKE sy-tabix.
    DATA temp10 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp13 LIKE LINE OF temp10.
    CLEAR temp11.
    temp12-name = `A`.
    CLEAR temp1.
    temp2-language = `EN`.
    temp2-approved = abap_true.
    CLEAR temp5.
    temp7-tdformat = `IN`.
    temp7-tdline = `B`.
    INSERT temp7 INTO TABLE temp5.
    temp2-content = temp5.
    INSERT temp2 INTO TABLE temp1.
    temp12-versions = temp1.
    INSERT temp12 INTO TABLE temp11.
    temp12-name = `B`.
    CLEAR temp3.
    temp4-language = `DE`.
    temp4-approved = abap_true.
    CLEAR temp8.
    temp9-tdformat = `P`.
    temp9-tdline = `Hallo`.
    INSERT temp9 INTO TABLE temp8.
    temp4-content = temp8.
    INSERT temp4 INTO TABLE temp3.
    temp12-versions = temp3.
    INSERT temp12 INTO TABLE temp11.
    blocks = temp11.
    r = zabapdoc_cl_adoc_textblocks=>expand_collection( blocks = blocks root = `A` language = `DE` on_date = '20270101' ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    temp14 = sy-tabix.
    READ TABLE r-content INDEX 1 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp13>-tdline exp = `Hallo` ).
    cl_abap_unit_assert=>assert_equals( act = lines( r-dependencies ) exp = 2 ).
    temp16 = sy-tabix.
    READ TABLE blocks WITH KEY name = `B` ASSIGNING <temp15>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    temp6 = sy-tabix.
    READ TABLE <temp15>-versions INDEX 1 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    CLEAR temp10.
    temp13-tdformat = `IN`.
    temp13-tdline = `A`.
    INSERT temp13 INTO TABLE temp10.
    <temp5>-content = temp10.
    r = zabapdoc_cl_adoc_textblocks=>expand_collection( blocks = blocks root = `A` language = `DE` on_date = '20270101' ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    cl_abap_unit_assert=>assert_initial( r-content ).
  ENDMETHOD.
ENDCLASS.
