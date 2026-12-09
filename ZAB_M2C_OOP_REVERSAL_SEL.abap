*&---------------------------------------------------------------------*
*& Include ZAB_M2C_OOP_REVERSAL_SEL
*&---------------------------------------------------------------------*
*& Text symbols  : TEXT-001 = Selection Criteria
*&                 TEXT-002 = Reversal Parameters
*& Selection texts: S_BUDAT = Posting Date
*&                  S_VKONT = Contract Account
*&                  S_OOPNUM = Form Number (Series Number)
*&                  P_RDATE = Reversal Posting Date
*&                  P_FIKEY = Reconciliation Key
*&---------------------------------------------------------------------*

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: s_budat  FOR dfkkko-budat OBLIGATORY,
                  s_vkont  FOR dfkkop-vkont OBLIGATORY,
                  s_oopnum FOR dfkkko-zzoopnum.
SELECTION-SCREEN END OF BLOCK b1.

* Posting data for reversal / clearing reset documents
SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_rdate TYPE dfkkko-budat DEFAULT sy-datum OBLIGATORY,
              p_fikey TYPE dfkkko-fikey OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b2.
