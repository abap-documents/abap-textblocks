" Body for an application method. Inputs name TYPE tdobname, language TYPE spras,
" lines TYPE tline_tab. Return error TYPE string. Use an application lock on name/language.
error = 'Creation rejected'.
IF name NP 'ZADOC_+*' OR language IS INITIAL OR lines IS INITIAL.
  RETURN.
ENDIF.
AUTHORITY-CHECK OBJECT 'ZADOC_TXT' ID 'ACTVT' FIELD '01' ID 'TDNAME' FIELD name.
IF sy-subrc <> 0.
  RETURN.
ENDIF.
LOOP AT lines INTO DATA(row).
  IF row-tdformat = '/:'.
    RETURN.
  ENDIF.
ENDLOOP.
DATA header TYPE thead.
header-tdobject = 'TEXT'.
header-tdid = 'ST'.
header-tdname = name.
header-tdspras = language.
DATA existing TYPE STANDARD TABLE OF tline.
CALL FUNCTION 'READ_TEXT'
  EXPORTING id = header-tdid language = language name = name object = header-tdobject
  TABLES lines = existing EXCEPTIONS not_found = 1 OTHERS = 2.
IF sy-subrc <> 1.
  RETURN.
ENDIF.
DATA(copy) = lines.
CALL FUNCTION 'SAVE_TEXT' EXPORTING header = header insert = 'X'
  TABLES lines = copy EXCEPTIONS OTHERS = 1.
IF sy-subrc = 0.
  CLEAR error.
ENDIF.
" The caller handles COMMIT_TEXT and its application transaction.
