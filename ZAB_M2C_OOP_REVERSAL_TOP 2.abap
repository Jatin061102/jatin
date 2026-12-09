*&---------------------------------------------------------------------*
*& Include ZAB_M2C_OOP_REVERSAL_TOP
*&---------------------------------------------------------------------*

TABLES: dfkkko, dfkkop.

*----------------------------------------------------------------------*
* Types
*----------------------------------------------------------------------*
* Order of Payment table record (ZDT_M2C_ORD_LETT)
* Note: table is at item level (OPUPW/OPUPK/OPUPZ in key), so one
*       FI-CA document can have several rows.
TYPES: BEGIN OF gty_letter,
         bukrs        TYPE zdt_m2c_ord_lett-bukrs,
         vkont        TYPE zdt_m2c_ord_lett-vkont,
         zzoopnum     TYPE zdt_m2c_ord_lett-zzoopnum,
         opbel        TYPE zdt_m2c_ord_lett-opbel,
         blart        TYPE zdt_m2c_ord_lett-blart,
         bupla        TYPE zdt_m2c_ord_lett-bupla,
         betrw        TYPE zdt_m2c_ord_lett-betrw,
         form_name    TYPE zdt_m2c_ord_lett-form_name,
         no_of_prints TYPE zdt_m2c_ord_lett-no_of_prints,
         print_status TYPE zdt_m2c_ord_lett-print_status,
       END OF gty_letter,
       gty_t_letter TYPE STANDARD TABLE OF gty_letter WITH DEFAULT KEY.

* Group key (Contract Account + Series Number)
TYPES: BEGIN OF gty_key,
         vkont    TYPE zdt_m2c_ord_lett-vkont,
         zzoopnum TYPE zdt_m2c_ord_lett-zzoopnum,
       END OF gty_key,
       gty_t_key  TYPE STANDARD TABLE OF gty_key WITH DEFAULT KEY,
       gty_ts_key TYPE SORTED TABLE OF gty_key WITH UNIQUE KEY vkont zzoopnum.

* Cleared items of a document (DFKKOP)
TYPES: BEGIN OF gty_clr,
         opbel TYPE dfkkop-opbel,
         augbl TYPE dfkkop-augbl,
       END OF gty_clr,
       gty_t_clr TYPE SORTED TABLE OF gty_clr
                 WITH NON-UNIQUE KEY opbel augbl.

* ALV output - one row per FI-CA document
TYPES: BEGIN OF gty_alv,
         check        TYPE xfeld,
         bukrs        TYPE zdt_m2c_ord_lett-bukrs,
         vkont        TYPE zdt_m2c_ord_lett-vkont,
         zzoopnum     TYPE zdt_m2c_ord_lett-zzoopnum,
         opbel        TYPE zdt_m2c_ord_lett-opbel,
         blart        TYPE zdt_m2c_ord_lett-blart,
         form_name    TYPE zdt_m2c_ord_lett-form_name,
         bupla        TYPE zdt_m2c_ord_lett-bupla,
         betrw        TYPE zdt_m2c_ord_lett-betrw,
         no_of_prints TYPE zdt_m2c_ord_lett-no_of_prints,
         print_status TYPE zdt_m2c_ord_lett-print_status,
         revstat      TYPE bapi_msg,
         celltab      TYPE lvc_t_styl,
       END OF gty_alv,
       gty_t_alv TYPE STANDARD TABLE OF gty_alv WITH DEFAULT KEY.

*----------------------------------------------------------------------*
* Constants
*----------------------------------------------------------------------*
CONSTANTS:
  gc_blart_cf     TYPE blart_kk  VALUE 'CF',
  gc_blart_gd     TYPE blart_kk  VALUE 'GD',
* PRINT_STATUS values (domain of ZDE_M2C_STATUS)
  gc_stat_valid   TYPE zdt_m2c_ord_lett-print_status VALUE 'VALID',
  gc_stat_vmax    TYPE zdt_m2c_ord_lett-print_status VALUE 'VALID MAX',
  gc_stat_invalid TYPE zdt_m2c_ord_lett-print_status VALUE 'INVALID',
  gc_stat_cancel  TYPE zdt_m2c_ord_lett-print_status VALUE 'CANCELLED',
  gc_augst_clr    TYPE augst_kk  VALUE '9',          "Item cleared
* Reversal document (confirmed from existing reversals in DFKKKO/DFKKOP)
  gc_doctyp_rev   TYPE blart_kk  VALUE 'RD',         "Reversal Document
  gc_herkf_rev    TYPE herkf_kk  VALUE '02',         "Origin: Reversal
  gc_clr_reas_rev TYPE augrd_kk  VALUE '05',         "Clearing reason: Reversal
* Clearing reset document
  gc_doctyp_rst   TYPE blart_kk  VALUE 'RC',         "Reset Clearing
  gc_clr_reas_rst TYPE augrd_kk  VALUE '05',         "<< confirm with functional
  gc_success      TYPE bapi_msg  VALUE 'Success',
  gc_fc_reverse   TYPE sy-ucomm  VALUE 'REVERSE',
  gc_pfstatus     TYPE char20    VALUE 'ZSTANDARD',
  gc_check        TYPE lvc_fname VALUE 'CHECK'.

*----------------------------------------------------------------------*
* Global data
*----------------------------------------------------------------------*
DATA: gt_letter TYPE gty_t_letter,
      gt_alv    TYPE gty_t_alv,
      gt_fcat   TYPE lvc_t_fcat,
      gs_layout TYPE lvc_s_layo.
