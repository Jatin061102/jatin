*&---------------------------------------------------------------------*
*& Include ZM2C_TAX_REPRINT_E01 - events
*&---------------------------------------------------------------------*
INITIALIZATION.
  PERFORM f_check_authority.
  PERFORM f_set_texts.

AT SELECTION-SCREEN.
  IF sy-ucomm = 'ONLI' OR sy-ucomm = 'SJOB'.
    PERFORM f_validate_input.
  ENDIF.

START-OF-SELECTION.
  PERFORM f_validate_input.       " also covers background runs
  PERFORM f_get_data.

  IF gt_alv IS INITIAL.
    MESSAGE 'No records found for the selection criteria.' TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  IF p_back = abap_true.
    PERFORM f_process_background.   " no ALV, forms go to spool (SP01)
  ELSE.
    PERFORM f_display_alv.          " ALV with Select + Print
  ENDIF.
