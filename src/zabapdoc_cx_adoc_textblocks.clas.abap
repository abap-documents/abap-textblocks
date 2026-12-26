CLASS zabapdoc_cx_adoc_textblocks DEFINITION PUBLIC
  INHERITING FROM cx_no_check FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    DATA detail TYPE string READ-ONLY.
    "! Detail is the text that get_text returns.
    METHODS constructor IMPORTING detail TYPE string.
    METHODS if_message~get_text REDEFINITION.
ENDCLASS.

CLASS zabapdoc_cx_adoc_textblocks IMPLEMENTATION.
  METHOD constructor.
    super->constructor( ).
    me->detail = detail.
  ENDMETHOD.

  METHOD if_message~get_text.
    result = detail.
  ENDMETHOD.
ENDCLASS.
