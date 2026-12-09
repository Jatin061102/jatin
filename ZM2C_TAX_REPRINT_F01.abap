*&---------------------------------------------------------------------*
*& Include ZM2C_TAX_REPRINT_F01 - forms and class implementation
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* Handler class implementation
*----------------------------------------------------------------------*
CLASS gcl_handler IMPLEMENTATION.
  METHOD on_toolbar.
    APPEND VALUE stb_button( function  = 'PRINT'
                             icon      = icon_print
                             text      = 'Print (no watermark)'
                             quickinfo = 'Print selected forms without watermark'
                             butn_type = 0 ) TO e_object->mt_toolbar.
  ENDMETHOD.

  METHOD on_user_command.
    IF e_ucomm = 'PRINT'.
      PERFORM f_print_selected.
    ENDIF.
  ENDMETHOD.
ENDCLASS.

*----------------------------------------------------------------------*
* Authorization (role: FIN: FI - Custom Object 5 Processing)
*----------------------------------------------------------------------*
FORM f_check_authority.
  AUTHORITY-CHECK OBJECT 'S_TCODE' ID 'TCD' FIELD gc_tcode.
  IF sy-subrc <> 0.
    MESSAGE 'You are not authorized to use transaction ZTR_M2C_TAX_REPRINT.'
            TYPE 'S' DISPLAY LIKE 'E'.
    LEAVE PROGRAM.
  ENDIF.
ENDFORM.

*----------------------------------------------------------------------*
* Selection screen texts
*----------------------------------------------------------------------*
FORM f_set_texts.
  gv_tb1 = 'Selection Criteria'.
  gv_tb2 = 'Form Type'.
  gv_tb3 = 'Processing Mode'.
  %_s_bukrs_%_app_%-text = 'Company Code'.
  %_s_budat_%_app_%-text = 'Posting Date'.
  %_s_vkont_%_app_%-text = 'Contract Account'.
  %_s_opbel_%_app_%-text = 'Document Number'.
  %_s_fnum_%_app_%-text  = 'Form Number'.
  %_p_bupla_%_app_%-text = 'Business Place'.
  %_p_oop_%_app_%-text   = 'Order Of Payment/Charge Invoice'.
  %_p_ack_%_app_%-text   = 'Acknowledgment Receipt'.
  %_p_cin_%_app_%-text   = 'Cash Invoice-Connection Fee'.
  %_p_fore_%_app_%-text  = 'Foreground'.
  %_p_back_%_app_%-text  = 'Background'.
ENDFORM.

*----------------------------------------------------------------------*
* Selection screen validation
*----------------------------------------------------------------------*
FORM f_validate_input.
  IF s_bukrs[] IS INITIAL.
    MESSAGE 'Company Code is mandatory.' TYPE 'E'.
  ENDIF.
  IF s_budat[] IS INITIAL.
    MESSAGE 'Posting Date is mandatory.' TYPE 'E'.
  ENDIF.
  IF s_vkont[] IS INITIAL AND p_bupla IS INITIAL
     AND s_opbel[] IS INITIAL AND s_fnum[] IS INITIAL.
    MESSAGE 'Enter at least one of: Contract Account, Business Place, Document Number, Form Number.'
            TYPE 'E'.
  ENDIF.
ENDFORM.

*----------------------------------------------------------------------*
* Read letter tables and build the output table
*----------------------------------------------------------------------*
FORM f_get_data.
  DATA lr_bupla TYPE RANGE OF bupla.

  CLEAR: gt_letter, gt_alv.
  IF p_bupla IS NOT INITIAL.
    lr_bupla = VALUE #( ( sign = 'I' option = 'EQ' low = p_bupla ) ).
  ENDIF.

  CASE abap_true.
    WHEN p_oop.   " Order of Payment / Charge Invoice
      SELECT bukrs, vkont, opbel, bupla, budat, blart AS doctyp,
             form_id, form_name, zzoopnum AS sernum,
             print_status AS status, no_of_prints AS prcnt,
             SUM( betrw ) AS betrw
        FROM zdt_m2c_ord_lett
        WHERE bukrs    IN @s_bukrs
          AND budat    IN @s_budat
          AND vkont    IN @s_vkont
          AND bupla    IN @lr_bupla
          AND opbel    IN @s_opbel
          AND zzoopnum IN @s_fnum
        GROUP BY bukrs, vkont, opbel, bupla, budat, blart, form_id,
                 form_name, zzoopnum, print_status, no_of_prints
        INTO CORRESPONDING FIELDS OF TABLE @gt_letter.

    WHEN p_ack.   " Acknowledgement Receipt
      SELECT bukrs, vkont, opbel, bupla, budat, blart AS doctyp,
             zzformid AS form_id, zzform_name AS form_name,
             zzacknum AS sernum, zzprtstat AS status, zzprtcnt AS prcnt,
             SUM( clearing_amount ) AS betrw, waers
        FROM zdt_m2c_ack_cinv
        WHERE bukrs    IN @s_bukrs
          AND budat    IN @s_budat
          AND vkont    IN @s_vkont
          AND bupla    IN @lr_bupla
          AND opbel    IN @s_opbel
          AND zzacknum IN @s_fnum
          AND zzformid = @gc_fid_ar
        GROUP BY bukrs, vkont, opbel, bupla, budat, blart, zzformid,
                 zzform_name, zzacknum, zzprtstat, zzprtcnt, waers
        INTO CORRESPONDING FIELDS OF TABLE @gt_letter.

    WHEN p_cin.   " Cash Invoice - Connection Fee
      SELECT bukrs, vkont, opbel, bupla, budat, blart AS doctyp,
             zzformid AS form_id, zzform_name AS form_name,
             zzcinvnum AS sernum, zzprtstat AS status, zzprtcnt AS prcnt,
             SUM( clearing_amount ) AS betrw, waers
        FROM zdt_m2c_ack_cinv
        WHERE bukrs     IN @s_bukrs
          AND budat     IN @s_budat
          AND vkont     IN @s_vkont
          AND bupla     IN @lr_bupla
          AND opbel     IN @s_opbel
          AND zzcinvnum IN @s_fnum
          AND zzformid  = @gc_fid_cin
        GROUP BY bukrs, vkont, opbel, bupla, budat, blart, zzformid,
                 zzform_name, zzcinvnum, zzprtstat, zzprtcnt, waers
        INTO CORRESPONDING FIELDS OF TABLE @gt_letter.
  ENDCASE.

  CHECK gt_letter IS NOT INITIAL.
  SORT gt_letter BY sernum vkont opbel.

  LOOP AT gt_letter ASSIGNING FIELD-SYMBOL(<l>).
    DATA(lv_stat) = to_upper( <l>-status ).
    " Valid / Valid Max / Invalid WITH a series number = printable.
    " Cancelled, or any status without series number = visible but locked.
    DATA(lv_elig) = xsdbool( ( lv_stat = gc_st_valid OR lv_stat = gc_st_valmax
                               OR lv_stat = gc_st_invalid )
                             AND <l>-sernum IS NOT INITIAL ).

    APPEND VALUE gty_alv( vkont    = <l>-vkont   opbel   = <l>-opbel
                          doctyp   = <l>-doctyp  budat   = <l>-budat
                          form_id  = <l>-form_id form_name = <l>-form_name
                          sernum   = <l>-sernum
                          bukrs    = <l>-bukrs   bupla   = <l>-bupla
                          status   = <l>-status  prcnt   = <l>-prcnt
                          betrw    = <l>-betrw   waers   = <l>-waers
                          elig     = lv_elig
                          rowcolor = COND #( WHEN lv_elig = abap_false THEN 'C200' ) )
           TO gt_alv ASSIGNING FIELD-SYMBOL(<a>).

    IF lv_elig = abap_false.     " disable the checkbox
      APPEND VALUE lvc_s_styl( fieldname = 'SEL'
                               style     = cl_gui_alv_grid=>mc_style_disabled )
             TO <a>-cellstyle.
    ENDIF.
  ENDLOOP.
ENDFORM.

*----------------------------------------------------------------------*
* Foreground: ALV grid (full screen) with Print button in the toolbar
*----------------------------------------------------------------------*
FORM f_display_alv.
  DATA ls_layout TYPE lvc_s_layo.

  PERFORM f_build_fieldcat.

  ls_layout-zebra      = abap_true.
  ls_layout-cwidth_opt = abap_true.
  ls_layout-stylefname = 'CELLSTYLE'.
  ls_layout-info_fname = 'ROWCOLOR'.
  ls_layout-grid_title = 'Tax Forms Reprint (no watermark)'.

  CREATE OBJECT go_grid EXPORTING i_parent = cl_gui_container=>screen0.
  CREATE OBJECT go_handler.
  SET HANDLER go_handler->on_toolbar go_handler->on_user_command FOR go_grid.
  go_grid->register_edit_event( i_event_id = cl_gui_alv_grid=>mc_evt_modified ).

  go_grid->set_table_for_first_display(
    EXPORTING is_layout       = ls_layout
    CHANGING  it_outtab       = gt_alv
              it_fieldcatalog = gt_fcat ).

  WRITE space.     " triggers list processing so the grid is shown
ENDFORM.

FORM f_build_fieldcat.
  CLEAR gt_fcat.
  PERFORM f_add_fc USING 'SEL'     'Select'            4 abap_true.
  PERFORM f_add_fc USING 'VKONT'   'Contract Account' 12 abap_false.
  PERFORM f_add_fc USING 'OPBEL'   'Document Number'  14 abap_false.
  PERFORM f_add_fc USING 'DOCTYP'  'Document Type'     6 abap_false.
  PERFORM f_add_fc USING 'BUDAT'   'Posting Date'     10 abap_false.
  PERFORM f_add_fc USING 'FORM_ID' 'Form Type'         6 abap_false.
  PERFORM f_add_fc USING 'SERNUM'  'Form Series Number' 16 abap_false.
  PERFORM f_add_fc USING 'BUKRS'   'Company Code'      6 abap_false.
  PERFORM f_add_fc USING 'BUPLA'   'Business Place'    6 abap_false.
  PERFORM f_add_fc USING 'STATUS'  'Status'           12 abap_false.
  PERFORM f_add_fc USING 'PRCNT'   'Number of Prints'  8 abap_false.
  PERFORM f_add_fc USING 'PRSTAT'  'Print Status'     40 abap_false.
  PERFORM f_add_fc USING 'BETRW'   'Amount'           15 abap_false.

  LOOP AT gt_fcat ASSIGNING FIELD-SYMBOL(<f>) WHERE fieldname = 'BETRW'.
    <f>-cfieldname = 'WAERS'.
  ENDLOOP.
ENDFORM.

FORM f_add_fc USING iv_name TYPE lvc_fname
                    iv_text TYPE csequence
                    iv_len  TYPE i
                    iv_edit TYPE abap_bool.
  APPEND VALUE lvc_s_fcat( fieldname  = iv_name
                           scrtext_s  = iv_text
                           scrtext_m  = iv_text
                           scrtext_l  = iv_text
                           reptext    = iv_text
                           outputlen  = iv_len
                           checkbox   = COND #( WHEN iv_name = 'SEL' THEN abap_true )
                           edit       = iv_edit ) TO gt_fcat.
ENDFORM.

*----------------------------------------------------------------------*
* Foreground: Print button
*----------------------------------------------------------------------*
FORM f_print_selected.
  DATA lv_ok TYPE abap_bool.

  go_grid->check_changed_data( ).      " take over ticked checkboxes

  LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<a>).
    <a>-prstat = space.
    IF <a>-elig = abap_false.
      <a>-sel = abap_false.            " safety: locked rows never print
    ENDIF.
  ENDLOOP.

  IF NOT line_exists( gt_alv[ sel = abap_true ] ).
    MESSAGE 'Select at least one form to print.' TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  PERFORM f_validate_grouping CHANGING lv_ok.
  IF lv_ok = abap_false.
    go_grid->refresh_table_display( is_stable = VALUE #( row = abap_true col = abap_true ) ).
    RETURN.
  ENDIF.

  PERFORM f_print_records USING abap_false.

  go_grid->refresh_table_display( is_stable = VALUE #( row = abap_true col = abap_true ) ).
  MESSAGE |Printed: { gv_ok }, failed: { gv_err }.| TYPE 'S'.
ENDFORM.

*----------------------------------------------------------------------*
* Grouping validation (INTERPRETATION of "grouping validations" in FS -
* compare with original programs DID_M2C_00A-00D and replace if needed):
*  - lines sharing one series number must have the same posting date
*    and contract account
*  - all lines of one series number must be selected together
*----------------------------------------------------------------------*
FORM f_validate_grouping CHANGING cv_ok TYPE abap_bool.
  DATA: lt_tmp    TYPE gty_t_alv,
        lv_prev   TYPE char30,
        lv_budat  TYPE budat,
        lv_vkont  TYPE vkont_kk,
        lv_nsel   TYPE i,
        lv_nunsel TYPE i,
        lv_bad    TYPE abap_bool.

  cv_ok = abap_true.
  lt_tmp = gt_alv.
  DELETE lt_tmp WHERE elig = abap_false.
  SORT lt_tmp BY sernum.

  LOOP AT lt_tmp ASSIGNING FIELD-SYMBOL(<t>).
    IF <t>-sernum <> lv_prev.                 " new group starts
      IF lv_prev IS NOT INITIAL AND lv_nsel > 0 AND lv_nunsel > 0.
        lv_bad = abap_true.
        MESSAGE |Series { lv_prev }: select all documents of the series together.|
                TYPE 'S' DISPLAY LIKE 'E'.
      ENDIF.
      lv_prev   = <t>-sernum.
      lv_budat  = <t>-budat.
      lv_vkont  = <t>-vkont.
      CLEAR: lv_nsel, lv_nunsel.
    ELSEIF <t>-budat <> lv_budat OR <t>-vkont <> lv_vkont.
      lv_bad = abap_true.
      MESSAGE |Series { <t>-sernum }: documents have different posting date / contract account.|
              TYPE 'S' DISPLAY LIKE 'E'.
    ENDIF.
    IF <t>-sel = abap_true.
      lv_nsel += 1.
    ELSE.
      lv_nunsel += 1.
    ENDIF.
  ENDLOOP.
  IF lv_prev IS NOT INITIAL AND lv_nsel > 0 AND lv_nunsel > 0.     " last group
    lv_bad = abap_true.
    MESSAGE |Series { lv_prev }: select all documents of the series together.|
            TYPE 'S' DISPLAY LIKE 'E'.
  ENDIF.

  IF lv_bad = abap_true.
    cv_ok = abap_false.
  ENDIF.
ENDFORM.

*----------------------------------------------------------------------*
* Background: print every eligible record, skip + log the rest
*----------------------------------------------------------------------*
FORM f_process_background.
  DATA: lv_skip TYPE i,
        lv_elig TYPE i.

  LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<a>).
    IF <a>-elig = abap_true.
      <a>-sel = abap_true.
      lv_elig += 1.
    ELSE.
      lv_skip += 1.
      MESSAGE |Skipped: document { <a>-opbel }, series { <a>-sernum }, status { <a>-status } (cancelled or no series number).|
              TYPE 'S'.
    ENDIF.
  ENDLOOP.

  IF lv_elig = 0.
    MESSAGE 'No eligible records (all are Cancelled or without series number).'
            TYPE 'S' DISPLAY LIKE 'E'.
    RETURN.
  ENDIF.

  PERFORM f_print_records USING abap_true.

  LOOP AT gt_alv ASSIGNING <a> WHERE sel = abap_true AND prstat <> gc_ok_text.
    MESSAGE |Failed: document { <a>-opbel }, series { <a>-sernum } - { <a>-prstat }|
            TYPE 'S' DISPLAY LIKE 'E'.
  ENDLOOP.

  MESSAGE |Background run finished. Printed: { gv_ok }, failed: { gv_err }, skipped: { lv_skip }. Output is in the spool (SP01).|
          TYPE 'S'.
ENDFORM.

*----------------------------------------------------------------------*
* Common print routine (foreground + background)
* Processes rows with SEL = 'X'.  Does NOT touch print count,
* print statistics or print status of the original forms.
*----------------------------------------------------------------------*
FORM f_print_records USING iv_bg TYPE abap_bool.
  DATA: ls_outparams TYPE sfpoutputparams,
        ls_result    TYPE sfpjoboutput,
        lt_log       TYPE STANDARD TABLE OF zdt_m2c_tax_let_log WITH EMPTY KEY,
        lv_guid      TYPE sysuuid_x16,
        lv_msg       TYPE string,
        lv_ok        TYPE abap_bool,
        lv_closerc   TYPE sy-subrc.

  CLEAR: gv_ok, gv_err.

  ls_outparams-nodialog = iv_bg.          " background: no print dialog
  ls_outparams-reqnew   = abap_true.      " new spool request
  ls_outparams-reqimm   = abap_false.     " stay in spool (SP01)
  IF iv_bg = abap_true.
    SELECT SINGLE spld FROM usr01
      WHERE bname = @sy-uname
      INTO @ls_outparams-dest.
    IF ls_outparams-dest IS INITIAL.
      ls_outparams-dest = 'LOCL'.
    ENDIF.
  ENDIF.

  CALL FUNCTION 'FP_JOB_OPEN'
    CHANGING
      ie_outputparams = ls_outparams
    EXCEPTIONS
      cancel          = 1
      usage_error     = 2
      system_error    = 3
      internal_error  = 4
      OTHERS          = 5.
  IF sy-subrc <> 0.
    LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<e>) WHERE sel = abap_true.
      <e>-prstat = COND #( WHEN sy-subrc = 1 THEN 'Print cancelled'
                           ELSE 'Spool job could not be opened' ).
      gv_err += 1.
    ENDLOOP.
    RETURN.
  ENDIF.

  LOOP AT gt_alv ASSIGNING FIELD-SYMBOL(<a>) WHERE sel = abap_true.
    PERFORM f_call_form USING <a> CHANGING lv_ok lv_msg.
    IF lv_ok = abap_true.
      <a>-prstat = gc_ok_text.
      gv_ok += 1.
    ELSE.
      <a>-prstat = lv_msg.
      gv_err += 1.
    ENDIF.
  ENDLOOP.

  CALL FUNCTION 'FP_JOB_CLOSE'
    IMPORTING
      e_result       = ls_result
    EXCEPTIONS
      usage_error    = 1
      system_error   = 2
      internal_error = 3
      OTHERS         = 4.
  lv_closerc = sy-subrc.

  IF lv_closerc <> 0.
    LOOP AT gt_alv ASSIGNING <a> WHERE prstat = gc_ok_text.
      <a>-prstat = 'Spool job could not be closed'.
      gv_ok  -= 1.
      gv_err += 1.
    ENDLOOP.
    RETURN.
  ENDIF.

  " Audit entries - one per printed form
  DATA(lv_spool) = VALUE rspoid( ls_result-spoolids[ 1 ] OPTIONAL ).

  LOOP AT gt_alv ASSIGNING <a> WHERE prstat = gc_ok_text AND sel = abap_true.
    TRY.
        lv_guid = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error.
        CLEAR lv_guid.
    ENDTRY.
    APPEND VALUE zdt_m2c_tax_let_log( log_id      = lv_guid
                                      form_id     = <a>-form_id
                                      bukrs       = <a>-bukrs
                                      bupla       = <a>-bupla
                                      vkont       = <a>-vkont
                                      opbel       = <a>-opbel
                                      series      = <a>-sernum
                                      print_date  = sy-datum
                                      print_time  = sy-uzeit
                                      printed_by  = sy-uname
                                      status      = <a>-status
                                      print_mode  = COND #( WHEN iv_bg = abap_true THEN 'B' ELSE 'F' )
                                      spool       = lv_spool
                                      print_tcode = gc_tcode ) TO lt_log.
    <a>-sel = abap_false.
  ENDLOOP.

  IF lt_log IS NOT INITIAL.
    INSERT zdt_m2c_tax_let_log FROM TABLE @lt_log.
    COMMIT WORK.
  ENDIF.
ENDFORM.

*----------------------------------------------------------------------*
* Call the EXISTING form (original layout) as an original copy.
* Dynamic call -> a wrong interface shows up in Print Status of the row
* instead of dumping.  ADJUST: parameter name GC_P_DATA and the mapping
* of GTY_FORM_KEY to the real interface of the existing forms.
*----------------------------------------------------------------------*
FORM f_call_form USING    is_alv TYPE gty_alv
                 CHANGING cv_ok  TYPE abap_bool
                          cv_msg TYPE string.
  DATA: lv_form      TYPE fpname,
        lv_fm        TYPE funcname,
        ls_docparams TYPE sfpdocparams,
        ls_key       TYPE gty_form_key.

  cv_ok = abap_false.
  CLEAR cv_msg.

  " Technical form name is stored on the record (FORM_NAME / ZZFORM_NAME)
  lv_form = condense( is_alv-form_name ).
  IF lv_form IS INITIAL.
    cv_msg = 'Form name missing on the record'.
    RETURN.
  ENDIF.

  CALL FUNCTION 'FP_FUNCTION_MODULE_NAME'
    EXPORTING
      i_name     = lv_form
    IMPORTING
      e_funcname = lv_fm
    EXCEPTIONS
      OTHERS     = 1.
  IF sy-subrc <> 0.
    cv_msg = |Form { lv_form } not found|.
    RETURN.
  ENDIF.

  ls_docparams-langu = sy-langu.

  " Existing series number is used as stored (also for INVALID forms).
  " PRCNT = 0 + no-watermark -> form is rendered as an original copy.
  ls_key = VALUE #( bukrs   = is_alv-bukrs   vkont  = is_alv-vkont
                    opbel   = is_alv-opbel   budat  = is_alv-budat
                    form_id = is_alv-form_id sernum = is_alv-sernum
                    prcnt   = 0 ).

  DATA(lt_ptab) = VALUE abap_func_parmbind_tab(
    ( name = '/1BCDWB/DOCPARAMS' kind = abap_func_exporting value = REF #( ls_docparams ) )
    ( name = gc_p_data           kind = abap_func_exporting value = REF #( ls_key ) ) ).

  DATA(lt_etab) = VALUE abap_func_excpbind_tab(
    ( name = 'USAGE_ERROR'    value = 1 )
    ( name = 'SYSTEM_ERROR'   value = 2 )
    ( name = 'INTERNAL_ERROR' value = 3 )
    ( name = 'OTHERS'         value = 4 ) ).

  TRY.
      CALL FUNCTION lv_fm
        PARAMETER-TABLE lt_ptab
        EXCEPTION-TABLE lt_etab.
    CATCH cx_sy_dyn_call_error INTO DATA(lx_dyn).
      cv_msg = lx_dyn->get_text( ).
      RETURN.
  ENDTRY.

  IF sy-subrc <> 0.
    cv_msg = |Form { lv_fm } failed (rc { sy-subrc })|.
    RETURN.
  ENDIF.

  cv_ok = abap_true.
ENDFORM.
