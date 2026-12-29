CLASS ltcl_blocks DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS valid_version FOR TESTING.
    METHODS escape_once FOR TESTING.
    METHODS itf_raw_lines FOR TESTING.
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
    DATA(block) = zabapdoc_cl_adoc_textblocks=>create( )->add( `A & B &&NO& & C& `
      )->set( name = `NO` value = `7` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_text( ) exp = `A & B &7 & C& ` ).
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( ) exp = VALUE string_table( ( `NO` ) ) ).
  ENDMETHOD.

  METHOD version_choice.
    DATA(v) = VALUE zabapdoc_cl_adoc_textblocks=>ty_versions(
      ( language = `EN` approved = abap_true revision = 9 )
      ( language = `FR` approved = abap_true revision = 2 )
      ( language = `FR` approved = abap_true revision = 4 )
      ( language = `FR` approved = abap_true revision = 3 )
      ( language = `FR` approved = abap_true revision = 5 valid_from = `20260102` ) ).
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
    TRY.
        zabapdoc_cl_adoc_textblocks=>create( )->add( text = `A` style = `H2` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zabapdoc_cx_adoc_textblocks INTO DATA(error).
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
    cl_abap_unit_assert=>assert_equals(
      act = zabapdoc_cl_adoc_textblocks=>create( )->add( `&Name& / &NAME&`
        )->set( name = `name` value = `old` )->set( name = `NAME` value = `<x>&ID&` )->to_html( )
      exp = `<p>&lt;x&gt;&amp;ID&amp; / &lt;x&gt;&amp;ID&amp;</p>` ).
  ENDMETHOD.

  METHOD itf_literal.
    " the SAPscript editor stores a typed & or < between two marks, <(> and <)>:
    " what stands there is text, never a placeholder
    DATA(block) = zabapdoc_cl_adoc_textblocks=>from_itf( VALUE #(
      ( tdformat = '*' tdline = `Smith<(>&<)>Sons<(>&<)>Co for &NAME&` )
      ( tdformat = '*' tdline = `R<(>&<)>D <(><<)> 5 % <(>open` ) ) ).
    block->set( name = `NAME` value = `<(>&NAME&<)>` ).
    cl_abap_unit_assert=>assert_equals(
      act = block->placeholders( )
      exp = VALUE string_table( ( `NAME` ) ) ).
    cl_abap_unit_assert=>assert_equals(
      act = block->to_text( )
      exp = |Smith&Sons&Co for <(>&NAME&<)>\nR&D < 5 % <(>open| ).
    block->set( name = `NAME` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals(
      act = block->to_html( )
      exp = `<p>Smith&amp;Sons&amp;Co for Ada</p><p>R&amp;D &lt; 5 % &lt;(&gt;open</p>` ).
    " the stored template keeps them
    DATA(copy) = zabapdoc_cl_adoc_textblocks=>from_itf( block->template( ) ).
    copy->set( name = `NAME` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals( act = copy->to_text( ) exp = block->to_text( ) ).
  ENDMETHOD.

  METHOD itf_raw_lines.
    " formats ( and /(: continued like = and /=, but neither a symbol nor a mark is interpreted
    DATA(block) = zabapdoc_cl_adoc_textblocks=>from_itf( VALUE #(
      ( tdformat = '*' tdline = `Search for` ) ( tdformat = '/(' tdline = `a&b&c` )
      ( tdformat = '(' tdline = ` <(>&<)>` ) ( tdformat = '(' tdline = ` &WHO& ` )
      ( tdformat = '=' tdline = `&WHO&` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = block->placeholders( )
                                        exp = VALUE string_table( ( `WHO` ) ) ).
    block->set( name = `who` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals( act = block->to_text( ) exp = |Search for\na&b&c <(>&<)> &WHO& Ada| ).
    " as the first line
    block = zabapdoc_cl_adoc_textblocks=>from_itf( VALUE #( ( tdformat = '(' tdline = `&A&` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = block->to_text( ) exp = `&A&` ).
  ENDMETHOD.

  METHOD itf.
    DATA(block) = zabapdoc_cl_adoc_textblocks=>from_itf( VALUE #(
      ( tdformat = '*' tdline = `Dear` ) ( tdline = `&WHO&` )
      ( tdformat = '=' tdline = `,` ) ( tdformat = '/*' tdline = `private` )
      ( tdformat = '/' tdline = `Welcome` ) ( tdformat = 'LI' tdline = `One` )
      ( tdformat = 'LI' tdline = `Two` ) ) ).
    block->set( name = `who` value = `Ada` ).
    cl_abap_unit_assert=>assert_equals(
      act = block->to_html( )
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
    blocks = VALUE #(
      ( name = `A` versions = VALUE #( ( language = `EN` approved = abap_true content = VALUE #(
          ( tdformat = `H1` tdline = `Start` ) ( tdformat = `IN` tdline = `B` ) ( tdformat = `IN` tdline = `B` ) ) ) ) )
      ( name = `B` versions = VALUE #( ( language = `FR` approved = abap_true content = VALUE #(
          ( tdformat = `P` tdline = `Bonjour` ) ) ) ) ) ).
  ENDMETHOD.

  METHOD expand.
    result = zabapdoc_cl_adoc_textblocks=>expand_collection(
        blocks = blocks root = root language = `FR` on_date = '20270101' ).
  ENDMETHOD.

  METHOD nested.
    DATA(r) = expand( ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = zabapdoc_cl_adoc_textblocks=>from_itf( r-content )->to_text( )
                                        exp = |Start\nBonjour\nBonjour| ).
    " in the order of the visit, a block included twice is listed once
    cl_abap_unit_assert=>assert_equals( act = r-dependencies exp = VALUE string_table( ( `A` ) ( `B` ) ) ).
  ENDMETHOD.

  METHOD cycle.
    blocks[ name = `B` ]-versions[ 1 ]-content = VALUE #( ( tdformat = `IN` tdline = `A` ) ).
    DATA(r) = expand( ).
    cl_abap_unit_assert=>assert_equals( act = r-error exp = `Cycle or depth limit at A` ).
    cl_abap_unit_assert=>assert_initial( r-content ).
  ENDMETHOD.

  METHOD unknown_block.
    blocks[ name = `B` ]-versions[ 1 ]-content = VALUE #( ( tdformat = `IN` tdline = `C` ) ).
    DATA(r) = expand( ).
    cl_abap_unit_assert=>assert_equals( act = r-error exp = `Unknown block C` ).
    cl_abap_unit_assert=>assert_initial( r-content ).
  ENDMETHOD.

  METHOD not_approved.
    blocks[ name = `B` ]-versions[ 1 ]-approved = abap_false.
    cl_abap_unit_assert=>assert_equals( act = expand( `B` )-error exp = `No valid approved version for B` ).
  ENDMETHOD.
ENDCLASS.
