*&---------------------------------------------------------------------*
*& Include ZAB_M2C_OOP_REVERSAL_TOP
*&---------------------------------------------------------------------*
*& NOTE: Order of Payment letters table and its field names below are
*&       taken from the FS / 00E build. Verify in SE11 and adjust
*&       where marked  "<< verify".
*&---------------------------------------------------------------------*

TABLES: dfkkko, dfkkop.

*----------------------------------------------------------------------*
* Types
*----------------------------------------------------------------------*
* Order of Payment letters table record
TYPES: BEGIN OF gty_letter,
         bukrs     TYPE zdt_m2c_ord_lett-bukrs,      "<< verify
         vkont     TYPE zdt_m2c_ord_lett-vkont,      "<< verify
         zzoopnum  TYPE zdt_m2c_ord_lett-zzoopnum,   "<< verify
         opbel     TYPE zdt_m2c_ord_lett-opbel,      "<< verify
         blart     TYPE zdt_m2c_ord_lett-blart,      "<< verify
         bupla     TYPE zdt_m2c_ord_lett-bupla,      "<< verify
         augbw     TYPE zdt_m2c_ord_lett-augbw,      "<< verify
         zznoprint TYPE zdt_m2c_ord_lett-zznoprint,  "<< verify (No. of prints)
         zzstatus  TYPE zdt_m2c_ord_lett-zzstatus,   "<< verify (Print status)
       END OF gty_letter,
       gty_t_letter TYPE STANDARD TABLE OF gty_letter WITH DEFAULT KEY.

* Group key (Contract Account + Series Number)
TYPES: BEGIN OF gty_key,
         vkont    TYPE gty_letter-vkont,
         zzoopnum TYPE gty_letter-zzoopnum,
       END OF gty_key,
       gty_t_key TYPE STANDARD TABLE OF gty_key WITH DEFAULT KEY.

* Cleared items of a document (DFKKOP)
TYPES: BEGIN OF gty_clr,
         opbel TYPE dfkkop-opbel,
         augbl TYPE dfkkop-augbl,
       END OF gty_clr,
       gty_t_clr TYPE SORTED TABLE OF gty_clr
                 WITH NON-UNIQUE KEY opbel augbl.

* ALV output - one row per Contract Account + Series Number
TYPES: BEGIN OF gty_alv,
         check     TYPE xfeld,
         bukrs     TYPE gty_letter-bukrs,
         vkont     TYPE gty_letter-vkont,
         zzoopnum  TYPE gty_letter-zzoopnum,
         docs      TYPE char255,
         rectype   TYPE char40,
         bupla     TYPE gty_letter-bupla,
         augbw     TYPE gty_letter-augbw,
         zznoprint TYPE gty_letter-zznoprint,
         zzstatus  TYPE gty_letter-zzstatus,
         revstat   TYPE bapi_msg,
         celltab   TYPE lvc_t_styl,
       END OF gty_alv,
       gty_t_alv TYPE STANDARD TABLE OF gty_alv WITH DEFAULT KEY.

*----------------------------------------------------------------------*
* Constants
*----------------------------------------------------------------------*
CONSTANTS:
  gc_blart_cf     TYPE blart_kk   VALUE 'CF',
  gc_blart_gd     TYPE blart_kk   VALUE 'GD',
  gc_stat_cancel  TYPE gty_letter-zzstatus VALUE 'CANCELLED', "<< verify value
  gc_augst_clr    TYPE augst_kk   VALUE '9',          "Item cleared
  gc_clr_reas_rev TYPE augrd_kk   VALUE '05',         "<< confirm: clearing reason for reversal
  gc_clr_reas_rst TYPE augrd_kk   VALUE '05',         "<< confirm: clearing reason for reset doc
  gc_doctyp_rst   TYPE blart_kk   VALUE 'AB',         "<< confirm: doc type of reset document
  gc_rectype      TYPE char40     VALUE 'Order Of Payment',
  gc_success      TYPE bapi_msg   VALUE 'Success',
  gc_fc_reverse   TYPE sy-ucomm   VALUE 'REVERSE',
  gc_pfstatus     TYPE char20     VALUE 'ZSTANDARD',
  gc_check        TYPE lvc_fname  VALUE 'CHECK'.

*----------------------------------------------------------------------*
* Global data
*----------------------------------------------------------------------*
DATA: gt_letter TYPE gty_t_letter,
      gt_alv    TYPE gty_t_alv,
      gt_fcat   TYPE lvc_t_fcat,
      gs_layout TYPE lvc_s_layo.
