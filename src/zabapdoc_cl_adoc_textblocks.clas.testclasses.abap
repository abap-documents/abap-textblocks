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
    DATA(v) = VALUE zabapdoc_cl_adoc_textblocks=>ty_versions(
      ( language = `EN` approved = abap_true revision = 1 )
      ( language = `FR` approved = abap_true revision = 2 valid_to = `20260101` )
      ( language = `FR` approved = abap_false revision = 3 ) ).
    DATA(a) = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `fr` on_date = `20260101` ).
    DATA(b) = zabapdoc_cl_adoc_textblocks=>resolve( versions = v language = `fr` on_date = `20260102` ).
    cl_abap_unit_assert=>assert_equals( act = a-revision exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = b-revision exp = 1 ).
  ENDMETHOD.
  METHOD escape_once.
    DATA(block) = zabapdoc_cl_adoc_textblocks=>create( )->add( `&Name& / &NAME&`
      )->set( name = `name` value = `old` )->set( name = `NAME` value = `<x>&ID&` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_html( )
      exp = `<p>&lt;x&gt;&amp;ID&amp; / &lt;x&gt;&amp;ID&amp;</p>` ).
  ENDMETHOD.

  METHOD itf.
    DATA(block) = zabapdoc_cl_adoc_textblocks=>from_itf( VALUE #(
      ( tdformat = '*' tdline = `Dear` ) ( tdline = `&WHO&` )
      ( tdformat = '=' tdline = `,` ) ( tdformat = '/*' tdline = `private` )
      ( tdformat = '/' tdline = `Welcome` ) ( tdformat = 'LI' tdline = `One` )
      ( tdformat = 'LI' tdline = `Two` ) ) ).
    block->set( name = `who` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_html( )
      exp = `<p>Dear Ada,<br>Welcome</p><ul><li>One</li><li>Two</li></ul>` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_text( ) exp = |Dear Ada,\nWelcome\n- One\n- Two| ).
  ENDMETHOD.

  METHOD missing.
    TRY.
        zabapdoc_cl_adoc_textblocks=>create( )->add( `&MISSING&` )->to_text( ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( act = error->detail exp = `Missing value for &MISSING&` ).
    ENDTRY.
  ENDMETHOD.

  METHOD commands.
    TRY.
        zabapdoc_cl_adoc_textblocks=>from_itf( VALUE #( ( tdformat = '/:' tdline = `INCLUDE X` ) ) ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD formats.
    DATA(block) = zabapdoc_cl_adoc_textblocks=>create( )->add( text = `Order &NO&` style = `B`
      )->set( name = `NO` value = `4711` ).
    DATA(lines_out) = block->document_lines( ).
    cl_abap_unit_assert=>assert_equals( act = lines_out[ 1 ]-tdline exp = `<b>Order 4711</b>` ).
    block->add_if( enabled = abap_false text = `&SKIP&` )->add_if( enabled = abap_true text = `&no& &city&` ).
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( ) exp = VALUE string_table( ( `CITY` ) ( `NO` ) ) ).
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
    DATA(first) = zabapdoc_cl_adoc_textblocks=>create( )->add( `&NAME&`
      )->set( name = `NAME` value = `First` ).
    DATA(second) = zabapdoc_cl_adoc_textblocks=>from_itf( first->template( ) ).
    second->set( name = `NAME` value = `Second` ).
    cl_abap_unit_assert=>assert_equals( act = second->to_text( ) exp = `Second` ).
    cl_abap_unit_assert=>assert_equals( act = first->to_text( ) exp = `First` ).
  ENDMETHOD.

  METHOD composition.
    DATA(child) = zabapdoc_cl_adoc_textblocks=>create( )->add( `&ID&` ).
    DATA(parent) = zabapdoc_cl_adoc_textblocks=>create( )->add( text = `A & B` style = `H1`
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
    DATA(blocks) = VALUE zabapdoc_cl_adoc_textblocks=>ty_collection(
      ( name = `A` versions = VALUE #( ( language = `EN` approved = abap_true content = VALUE #( ( tdformat = `IN` tdline = `B` ) ) ) ) )
      ( name = `B` versions = VALUE #( ( language = `FR` approved = abap_true content = VALUE #( ( tdformat = `P` tdline = `Bonjour` ) ) ) ) ) ).
    DATA(r) = zabapdoc_cl_adoc_textblocks=>expand_collection( blocks = blocks root = `A` language = `FR` on_date = '20270101' ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-content[ 1 ]-tdline exp = `Bonjour` ).
    cl_abap_unit_assert=>assert_equals( act = lines( r-dependencies ) exp = 2 ).
    blocks[ name = `B` ]-versions[ 1 ]-content = VALUE #( ( tdformat = `IN` tdline = `A` ) ).
    r = zabapdoc_cl_adoc_textblocks=>expand_collection( blocks = blocks root = `A` language = `FR` on_date = '20270101' ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    cl_abap_unit_assert=>assert_initial( r-content ).
  ENDMETHOD.
ENDCLASS.
