*&---------------------------------------------------------------------*
*& Include ZAB_M2C_OOP_REVERSAL_E01
*&---------------------------------------------------------------------*

START-OF-SELECTION.
  PERFORM f_get_data.

  IF gt_alv IS INITIAL.
    MESSAGE 'No records found for the selection criteria.' TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE LIST-PROCESSING.
  ENDIF.

END-OF-SELECTION.
  PERFORM f_display_alv.
