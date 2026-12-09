*&---------------------------------------------------------------------*
*& Include ZAB_M2C_OOP_REVERSAL_F01
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form F_GET_DATA
*&---------------------------------------------------------------------*
*& Step 1: Find Order of Payment groups (Contract Account + Series No.)
*&         with CF/GD records in the posting date range.
*& Step 2: Fetch ALL CF/GD records of those groups, so that every
*&         document of a group is displayed (group cannot be split).
*&---------------------------------------------------------------------*
FORM f_get_data.

  DATA: lt_key TYPE gty_t_key.

  REFRESH: gt_letter, gt_alv.

* Step 1: Groups in scope
  SELECT DISTINCT vkont, zzoopnum
    FROM zdt_m2c_ord_lett
    WHERE vkont    IN @s_vkont
      AND zzoopnum IN @s_oopnum
      AND zzoopnum <> @space
      AND blart    IN ( @gc_blart_cf, @gc_blart_gd )
      AND budat    IN @s_budat
    INTO TABLE @lt_key.

  IF lt_key IS INITIAL.
    RETURN.
  ENDIF.

* Step 2: All CF/GD records of the selected groups
  SELECT bukrs, vkont, zzoopnum, opbel, blart, bupla,
         betrw, form_name, no_of_prints, print_status
    FROM zdt_m2c_ord_lett
    FOR ALL ENTRIES IN @lt_key
    WHERE vkont    = @lt_key-vkont
      AND zzoopnum = @lt_key-zzoopnum
      AND blart    IN ( @gc_blart_cf, @gc_blart_gd )
    INTO TABLE @gt_letter.

  SORT gt_letter BY vkont zzoopnum opbel.

  PERFORM f_build_alv_data.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_BUILD_ALV_DATA
*&---------------------------------------------------------------------*
*& One ALV row per FI-CA document (OPBEL).
*& Amount = sum of all item rows of that document.
*&---------------------------------------------------------------------*
FORM f_build_alv_data.

  DATA: ls_alv TYPE gty_alv.

  LOOP AT gt_letter INTO DATA(ls_letter).

*   New document -> close previous row and start a new one
    IF ls_letter-vkont    <> ls_alv-vkont
    OR ls_letter-zzoopnum <> ls_alv-zzoopnum
    OR ls_letter-opbel    <> ls_alv-opbel.
      IF ls_alv-opbel IS NOT INITIAL.
        PERFORM f_append_alv CHANGING ls_alv.
      ENDIF.
      CLEAR ls_alv.
      ls_alv-bukrs        = ls_letter-bukrs.
      ls_alv-vkont        = ls_letter-vkont.
      ls_alv-zzoopnum     = ls_letter-zzoopnum.
      ls_alv-opbel        = ls_letter-opbel.
      ls_alv-blart        = ls_letter-blart.
      ls_alv-form_name    = ls_letter-form_name.
      ls_alv-bupla        = ls_letter-bupla.
      ls_alv-no_of_prints = ls_letter-no_of_prints.
      ls_alv-print_status = ls_letter-print_status.
    ENDIF.

*   Document amount (all item rows)
    ls_alv-betrw = ls_alv-betrw + ls_letter-betrw.

  ENDLOOP.

* Last document
  IF ls_alv-opbel IS NOT INITIAL.
    PERFORM f_append_alv CHANGING ls_alv.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_APPEND_ALV
*&---------------------------------------------------------------------*
*& Checkbox enabled only for Valid / Valid Max / Invalid (FS 6.2)
*&---------------------------------------------------------------------*
FORM f_append_alv CHANGING cs_alv TYPE gty_alv.

  DATA: ls_style TYPE lvc_s_styl.

  ls_style-fieldname = gc_check.
  IF cs_alv-print_status = gc_stat_valid
  OR cs_alv-print_status = gc_stat_vmax
  OR cs_alv-print_status = gc_stat_invalid.
    ls_style-style = cl_gui_alv_grid=>mc_style_enabled.
  ELSE.
    ls_style-style = cl_gui_alv_grid=>mc_style_disabled.
  ENDIF.
  INSERT ls_style INTO TABLE cs_alv-celltab.

  APPEND cs_alv TO gt_alv.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_DISPLAY_ALV
*&---------------------------------------------------------------------*
FORM f_display_alv.

  PERFORM f_build_fieldcat.

  gs_layout-zebra      = abap_true.
  gs_layout-cwidth_opt = abap_true.
  gs_layout-stylefname = 'CELLTAB'.

  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY_LVC'
    EXPORTING
      i_callback_program       = sy-repid
      i_callback_pf_status_set = 'F_SET_PF_STATUS'
      i_callback_user_command  = 'F_USER_COMMAND'
      is_layout_lvc            = gs_layout
      it_fieldcat_lvc          = gt_fcat
      i_save                   = 'A'
    TABLES
      t_outtab                 = gt_alv
    EXCEPTIONS
      program_error            = 1
      OTHERS                   = 2.
  IF sy-subrc <> 0.
    MESSAGE ID sy-msgid TYPE 'S' NUMBER sy-msgno
            WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 DISPLAY LIKE 'E'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_BUILD_FIELDCAT
*&---------------------------------------------------------------------*
FORM f_build_fieldcat.

  REFRESH gt_fcat.

  PERFORM f_add_fcat USING 'CHECK'        'Check'            ''                 ''             4.
  PERFORM f_add_fcat USING 'BUKRS'        'CoCode'           'ZDT_M2C_ORD_LETT' 'BUKRS'        0.
  PERFORM f_add_fcat USING 'VKONT'        'Cont. Account'    'ZDT_M2C_ORD_LETT' 'VKONT'        0.
  PERFORM f_add_fcat USING 'ZZOOPNUM'     'Series Number'    'ZDT_M2C_ORD_LETT' 'ZZOOPNUM'     0.
  PERFORM f_add_fcat USING 'OPBEL'        'FICA Document'    'ZDT_M2C_ORD_LETT' 'OPBEL'        0.
  PERFORM f_add_fcat USING 'BLART'        'Doc. Type'        'ZDT_M2C_ORD_LETT' 'BLART'        0.
  PERFORM f_add_fcat USING 'FORM_NAME'    'Receipt Type'     'ZDT_M2C_ORD_LETT' 'FORM_NAME'    0.
  PERFORM f_add_fcat USING 'BUPLA'        'Bus. Place'       'ZDT_M2C_ORD_LETT' 'BUPLA'        0.
  PERFORM f_add_fcat USING 'BETRW'        'Amount'           'ZDT_M2C_ORD_LETT' 'BETRW'        0.
  PERFORM f_add_fcat USING 'NO_OF_PRINTS' 'Total Print/s'    'ZDT_M2C_ORD_LETT' 'NO_OF_PRINTS' 0.
  PERFORM f_add_fcat USING 'PRINT_STATUS' 'Status'           'ZDT_M2C_ORD_LETT' 'PRINT_STATUS' 0.
  PERFORM f_add_fcat USING 'REVSTAT'      'Reversal Status'  ''                 ''             80.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_ADD_FCAT
*&---------------------------------------------------------------------*
FORM f_add_fcat USING iv_field  TYPE lvc_fname
                      iv_text   TYPE lvc_txtcol
                      iv_reftab TYPE lvc_rtname
                      iv_reffld TYPE lvc_rfname
                      iv_outlen TYPE lvc_outlen.

  DATA: ls_fcat TYPE lvc_s_fcat.

  ls_fcat-fieldname = iv_field.
  ls_fcat-coltext   = iv_text.
  ls_fcat-scrtext_l = iv_text.
  ls_fcat-scrtext_m = iv_text.
  ls_fcat-scrtext_s = iv_text.
  ls_fcat-ref_table = iv_reftab.
  ls_fcat-ref_field = iv_reffld.

  IF iv_reftab IS INITIAL.
    ls_fcat-inttype   = 'C'.
    ls_fcat-outputlen = iv_outlen.
  ENDIF.

  CASE iv_field.
    WHEN gc_check.
      ls_fcat-checkbox = abap_true.
      ls_fcat-edit     = abap_true.
    WHEN 'BETRW'.
      ls_fcat-do_sum   = abap_true.
  ENDCASE.

  APPEND ls_fcat TO gt_fcat.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_SET_PF_STATUS
*&---------------------------------------------------------------------*
*& GUI status ZSTANDARD = copy of SAPLKKBL / STANDARD_FULLSCREEN
*& with additional button REVERSE (text: Reverse)
*&---------------------------------------------------------------------*
FORM f_set_pf_status USING rt_extab TYPE slis_t_extab.
  SET PF-STATUS gc_pfstatus EXCLUDING rt_extab.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_USER_COMMAND
*&---------------------------------------------------------------------*
FORM f_user_command USING r_ucomm     TYPE sy-ucomm
                          rs_selfield TYPE slis_selfield.

  DATA: lo_grid TYPE REF TO cl_gui_alv_grid.

* Transfer checkbox values from screen to internal table
  CALL FUNCTION 'GET_GLOBALS_FROM_SLVC_FULLSCR'
    IMPORTING
      e_grid = lo_grid.
  IF lo_grid IS BOUND.
    lo_grid->check_changed_data( ).
  ENDIF.

  CASE r_ucomm.
    WHEN gc_fc_reverse.
      PERFORM f_reverse.
      rs_selfield-refresh    = abap_true.
      rs_selfield-row_stable = abap_true.
      rs_selfield-col_stable = abap_true.
  ENDCASE.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_REVERSE
*&---------------------------------------------------------------------*
*& Rows are per document, but reversal is still per Series Number group
*& (FS 5.1 / 5.2):
*&   - All eligible documents of a group must be selected together
*&   - For each document (document-number sequence):
*&       if cleared -> reset clearing (BAPI_CTRACDOCUMENT_REVERSECLR)
*&       reverse document (BAPI_CTRACDOCUMENT_REVERSE)
*&   - All OK  -> COMMIT,   Reversal Status = Success (all rows of group)
*&   - Any err -> ROLLBACK, Reversal Status = error   (all rows of group)
*&---------------------------------------------------------------------*
FORM f_reverse.

  DATA: lt_grp    TYPE gty_ts_key,
        ls_grp    TYPE gty_key,
        lt_sel    TYPE gty_t_alv,
        lt_clr    TYPE gty_t_clr,
        lt_done   TYPE SORTED TABLE OF dfkkop-augbl WITH UNIQUE KEY table_line,
        lv_answer TYPE c LENGTH 1,
        lv_error  TYPE abap_bool,
        lv_msg    TYPE bapi_msg.

* Selected, eligible, not yet reversed documents
  LOOP AT gt_alv INTO DATA(ls_alv)
       WHERE check    =  abap_true
         AND revstat <> gc_success
         AND ( print_status = gc_stat_valid
            OR print_status = gc_stat_vmax
            OR print_status = gc_stat_invalid ).
    APPEND ls_alv TO lt_sel.
    ls_grp-vkont    = ls_alv-vkont.
    ls_grp-zzoopnum = ls_alv-zzoopnum.
    INSERT ls_grp INTO TABLE lt_grp.        "Duplicates ignored (unique key)
  ENDLOOP.

  IF lt_sel IS INITIAL.
    MESSAGE 'Select at least one eligible document to reverse.' TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

* Group validation: every eligible document of a selected group
* must also be selected (group cannot be split)
  LOOP AT gt_alv INTO ls_alv
       WHERE check   <> abap_true
         AND revstat <> gc_success
         AND ( print_status = gc_stat_valid
            OR print_status = gc_stat_vmax
            OR print_status = gc_stat_invalid ).
    IF line_exists( lt_grp[ vkont = ls_alv-vkont zzoopnum = ls_alv-zzoopnum ] ).
      MESSAGE |Select all documents of Series Number { ls_alv-zzoopnum }.|
              TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
    ENDIF.
  ENDLOOP.

* Confirmation
  CALL FUNCTION 'POPUP_TO_CONFIRM'
    EXPORTING
      titlebar              = 'Confirm Reversal'
      text_question         = 'Reverse all selected FI-CA documents?'
      text_button_1         = 'Yes'
      text_button_2         = 'No'
      default_button        = '2'
      display_cancel_button = space
    IMPORTING
      answer                = lv_answer
    EXCEPTIONS
      text_not_found        = 1
      OTHERS                = 2.
  IF sy-subrc <> 0 OR lv_answer <> '1'.
    RETURN.
  ENDIF.

* Clearing status of all selected documents (read once - no SELECT in loop)
  SELECT opbel, augbl
    FROM dfkkop
    FOR ALL ENTRIES IN @lt_sel
    WHERE opbel = @lt_sel-opbel
      AND augst = @gc_augst_clr
      AND augbl <> @space
    INTO TABLE @lt_clr.

  SORT lt_sel BY vkont zzoopnum opbel.

* Process each selected group as one unit
  LOOP AT lt_grp INTO ls_grp.

    CLEAR: lv_error, lv_msg, lt_done.

    LOOP AT lt_sel INTO DATA(ls_doc)
         WHERE vkont    = ls_grp-vkont
           AND zzoopnum = ls_grp-zzoopnum.

*     a) Reset clearing, if the document is cleared
      LOOP AT lt_clr INTO DATA(ls_clr) WHERE opbel = ls_doc-opbel.
*       Same clearing doc may clear both CF and GD -> reset only once
        IF line_exists( lt_done[ table_line = ls_clr-augbl ] ).
          CONTINUE.
        ENDIF.
        PERFORM f_reset_clearing USING    ls_clr-augbl
                                 CHANGING lv_error lv_msg.
        IF lv_error = abap_true.
          EXIT.
        ENDIF.
        INSERT ls_clr-augbl INTO TABLE lt_done.
      ENDLOOP.
      IF lv_error = abap_true.
        EXIT.
      ENDIF.

*     b) Reverse the document
      PERFORM f_reverse_doc USING    ls_doc-opbel
                            CHANGING lv_error lv_msg.
      IF lv_error = abap_true.
        EXIT.
      ENDIF.

    ENDLOOP.

*   All-or-nothing per group
    IF lv_error = abap_true.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
        EXPORTING
          wait = abap_true.
      lv_msg = gc_success.
    ENDIF.

*   Update result on all selected rows of this group
    LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<ls_alv>)
         WHERE vkont    = ls_grp-vkont
           AND zzoopnum = ls_grp-zzoopnum
           AND check    = abap_true.
      <ls_alv>-revstat = lv_msg.
      CLEAR <ls_alv>-check.
      IF lv_error = abap_false.
*       Lock the row so it cannot be reversed again in this session
        READ TABLE <ls_alv>-celltab ASSIGNING FIELD-SYMBOL(<ls_style>)
             WITH TABLE KEY fieldname = gc_check.
        IF sy-subrc = 0.
          <ls_style>-style = cl_gui_alv_grid=>mc_style_disabled.
        ENDIF.
      ENDIF.
    ENDLOOP.

  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_RESET_CLEARING
*&---------------------------------------------------------------------*
FORM f_reset_clearing USING    iv_augbl TYPE dfkkop-augbl
                      CHANGING cv_error TYPE abap_bool
                               cv_msg   TYPE bapi_msg.

  DATA: ls_return  TYPE bapiret2,
        lv_rst_doc TYPE bapidfkkko-doc_no,
        lv_fikey   TYPE bapidfkkko-fikey.   "Blank - no recon. key on screen

  CALL FUNCTION 'BAPI_CTRACDOCUMENT_REVERSECLR'
    EXPORTING
      documentnumber     = iv_augbl          "Clearing number to be reset
      doc_type           = gc_doctyp_rst     "Doc type of reset document
      clear_reas         = gc_clr_reas_rst   "Clearing reason
      fikey              = lv_fikey          "Reconciliation key (blank)
      reverse_date       = sy-datum          "Posting date = today
    IMPORTING
      rev_documentnumber = lv_rst_doc
      return             = ls_return.

  IF ls_return-type CA 'EAX'.
    cv_error = abap_true.
    cv_msg   = |Clr. reset { iv_augbl ALPHA = OUT }: { ls_return-message }|.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form F_REVERSE_DOC
*&---------------------------------------------------------------------*
FORM f_reverse_doc USING    iv_opbel TYPE zdt_m2c_ord_lett-opbel
                   CHANGING cv_error TYPE abap_bool
                            cv_msg   TYPE bapi_msg.

  DATA: ls_return  TYPE bapiret2,
        lv_rev_doc TYPE bapidfkkko-doc_no.

* FIKEY not passed (optional) - recon. key determined by the system
* Reversal reason left blank (FS Open Issue - 7.1)
  CALL FUNCTION 'BAPI_CTRACDOCUMENT_REVERSE'
    EXPORTING
      documentnumber     = iv_opbel          "Document to be reversed
      doc_type           = gc_doctyp_rev     "Doc type of reversal doc
      clear_reas         = gc_clr_reas_rev   "Clearing reason
      doc_source_key     = gc_herkf_rev      "Origin key of reversal doc
      reverse_date       = sy-datum          "Reversal posting date = today
    IMPORTING
      rev_documentnumber = lv_rev_doc
      return             = ls_return.

  IF ls_return-type CA 'EAX'.
    cv_error = abap_true.
    cv_msg   = |Doc { iv_opbel ALPHA = OUT }: { ls_return-message }|.
  ENDIF.

ENDFORM.
