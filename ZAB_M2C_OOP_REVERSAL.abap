*&---------------------------------------------------------------------*
*& Report ZAB_M2C_OOP_REVERSAL
*&---------------------------------------------------------------------*
*& Object      : DID_M2C_00G - Reversal of CF and GD
*& T-Code      : ZTR_M2C_OOP_REVERSAL
*& Description : Reverses all FI-CA documents (Doc Type CF / GD) of an
*&               Order of Payment (Contract Account + Series Number) as
*&               one group. Resets clearing first if a document is
*&               already cleared. All-or-nothing per group.
*&               Program is maintained in TVARVC ZTV_M2C_REV_BYPASS_PROG
*&               so that FI-CA Event 0070 (Z_M2C_EVENT_0070) lets it pass.
*&---------------------------------------------------------------------*
*& Change Log
*& Date        Author      Description
*& 26.11.2026  Jatin       Initial version
*&---------------------------------------------------------------------*
REPORT zab_m2c_oop_reversal.

INCLUDE zab_m2c_oop_reversal_top.   "Global data / types / constants
INCLUDE zab_m2c_oop_reversal_sel.   "Selection screen
INCLUDE zab_m2c_oop_reversal_f01.   "Subroutines
INCLUDE zab_m2c_oop_reversal_e01.   "Events
