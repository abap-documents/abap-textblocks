CLASS ltcl_blocks DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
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
  METHOD escape_once.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    block = zabapdoc_cl_adoc_textblocks=>create( )->add( `&Name& / &NAME&`
      )->set( name = `name` value = `old` )->set( name = `NAME` value = `<x>&ID&` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_html( )
      exp = `<p>&lt;x&gt;&amp;ID&amp; / &lt;x&gt;&amp;ID&amp;</p>` ).
  ENDMETHOD.

  METHOD itf.
    DATA temp1 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    DATA temp2 LIKE LINE OF temp1.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    CLEAR temp1.
    CLEAR temp2.
    temp2-tdformat = '*'.
    temp2-tdline = `Dear`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-tdline = `&WHO&`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-tdformat = '='.
    temp2-tdline = `,`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-tdformat = '/*'.
    temp2-tdline = `private`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-tdformat = '/'.
    temp2-tdline = `Welcome`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-tdformat = 'LI'.
    temp2-tdline = `One`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-tdformat = 'LI'.
    temp2-tdline = `Two`.
    INSERT temp2 INTO TABLE temp1.
    block = zabapdoc_cl_adoc_textblocks=>from_itf( temp1 ).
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
        DATA temp3 TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
        DATA temp4 LIKE LINE OF temp3.
    TRY.
        CLEAR temp3.
        temp4-tdformat = '/:'.
        temp4-tdline = `INCLUDE X`.
        INSERT temp4 INTO TABLE temp3.
        zabapdoc_cl_adoc_textblocks=>from_itf( temp3 ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD formats.
    DATA block TYPE REF TO zabapdoc_cl_adoc_textblocks.
    DATA lines_out TYPE zabapdoc_cl_adoc_textblocks=>ty_lines.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lines_out.
    DATA temp6 LIKE sy-tabix.
    DATA temp7 TYPE string_table.
    block = zabapdoc_cl_adoc_textblocks=>create( )->add( text = `Order &NO&` style = `B`
      )->set( name = `NO` value = `4711` ).
    lines_out = block->document_lines( ).
    temp6 = sy-tabix.
    READ TABLE lines_out INDEX 1 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp5>-tdline exp = `<b>Order 4711</b>` ).
    block->add_if( enabled = abap_false text = `&SKIP&` )->add_if( enabled = abap_true text = `&no& &city&` ).
    CLEAR temp7.
    INSERT `CITY` INTO TABLE temp7.
    INSERT `NO` INTO TABLE temp7.
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( ) exp = temp7 ).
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
