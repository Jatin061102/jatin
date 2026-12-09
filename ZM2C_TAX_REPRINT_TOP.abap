*&---------------------------------------------------------------------*
*& Include ZM2C_TAX_REPRINT_TOP - types, data, constants, handler class
*&---------------------------------------------------------------------*

*----------------------------------------------------------------------*
* Types
*----------------------------------------------------------------------*
* Record read from ZDT_M2C_ORD_LETT / ZDT_M2C_ACK_CINV (aggregated per
* document, because both tables carry item-level keys OPUPW/OPUPK/OPUPZ)
TYPES: BEGIN OF gty_letter,
         bukrs     TYPE bukrs,
         vkont     TYPE vkont_kk,
         opbel     TYPE opbel_kk,
         bupla     TYPE bupla,
         budat     TYPE budat,
         doctyp    TYPE char2,          " BLART: CF / GD / BA
         form_id   TYPE char4,
         form_name TYPE char255,
         sernum    TYPE char16,         " ZZOOPNUM / ZZACKNUM / ZZCINVNUM
         status    TYPE char10,
         prcnt     TYPE n LENGTH 2,
         betrw     TYPE p LENGTH 13 DECIMALS 2,
         waers     TYPE waers,
       END OF gty_letter,
       gty_t_letter TYPE STANDARD TABLE OF gty_letter WITH EMPTY KEY.

* ALV output row
TYPES: BEGIN OF gty_alv,
         sel       TYPE char1,
         vkont     TYPE vkont_kk,
         opbel     TYPE opbel_kk,
         doctyp    TYPE char2,
         budat     TYPE budat,
         form_id   TYPE char4,
         form_name TYPE char255,
         sernum    TYPE char16,
         bukrs     TYPE bukrs,
         bupla     TYPE bupla,
         status    TYPE char10,
         prcnt     TYPE n LENGTH 2,
         prstat    TYPE char80,
         betrw     TYPE p LENGTH 13 DECIMALS 2,
         waers     TYPE waers,
         elig      TYPE char1,          " eligible for printing
         rowcolor  TYPE char4,
         cellstyle TYPE lvc_t_styl,
       END OF gty_alv,
       gty_t_alv TYPE STANDARD TABLE OF gty_alv WITH EMPTY KEY.

* Key data handed to the existing form
TYPES: BEGIN OF gty_form_key,
         bukrs   TYPE bukrs,
         vkont   TYPE vkont_kk,
         opbel   TYPE opbel_kk,
         budat   TYPE budat,
         form_id TYPE char4,
         sernum  TYPE char16,
         prcnt   TYPE n LENGTH 2,       " always 0 -> original copy
       END OF gty_form_key.

*----------------------------------------------------------------------*
* Constants - CONFIRM the values marked (*) in SE11 / with functional
*----------------------------------------------------------------------*
CONSTANTS: gc_tcode      TYPE sy-tcode VALUE 'ZTR_M2C_TAX_REPRINT',
* (*) fixed values of domain behind ZDE_M2C_STATUS
           gc_st_valid   TYPE char10   VALUE 'VALID',
           gc_st_valmax  TYPE char10   VALUE 'VALID MAX',
           gc_st_invalid TYPE char10   VALUE 'INVALID',
* (*) FORM_ID values used in ZDT_M2C_ACK_CINV-ZZFORMID
           gc_fid_ar     TYPE char4    VALUE 'AR',
           gc_fid_cin    TYPE char4    VALUE 'CI',
* (*) parameter of the form interface that receives the key data
           gc_p_data     TYPE abap_parmname VALUE 'IS_LETTER',
           gc_ok_text    TYPE char80   VALUE 'Printed without watermark'.

*----------------------------------------------------------------------*
* Global data
*----------------------------------------------------------------------*
DATA: gt_letter TYPE gty_t_letter,
      gt_alv    TYPE gty_t_alv,
      gt_fcat   TYPE lvc_t_fcat,
      gv_ok     TYPE i,
      gv_err    TYPE i.

* Anchors for selection-screen fields
DATA: gv_bukrs TYPE bukrs,
      gv_budat TYPE budat,
      gv_vkont TYPE vkont_kk,
      gv_opbel TYPE opbel_kk,
      gv_fnum  TYPE char16,
      gv_tb1   TYPE char80,
      gv_tb2   TYPE char80,
      gv_tb3   TYPE char80.

*----------------------------------------------------------------------*
* ALV (foreground) handler
*----------------------------------------------------------------------*
CLASS gcl_handler DEFINITION FINAL.
  PUBLIC SECTION.
    METHODS on_toolbar
      FOR EVENT toolbar OF cl_gui_alv_grid
      IMPORTING e_object e_interactive.
    METHODS on_user_command
      FOR EVENT user_command OF cl_gui_alv_grid
      IMPORTING e_ucomm.
ENDCLASS.

DATA: go_grid    TYPE REF TO cl_gui_alv_grid,
      go_handler TYPE REF TO gcl_handler.
