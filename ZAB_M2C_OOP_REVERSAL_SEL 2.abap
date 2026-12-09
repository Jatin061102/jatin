*&---------------------------------------------------------------------*
*& Include ZAB_M2C_OOP_REVERSAL_SEL
*&---------------------------------------------------------------------*
*& Text symbols  : TEXT-001 = Selection Criteria
*& Selection texts: S_BUDAT  = Posting Date
*&                  S_VKONT  = Contract Account
*&                  S_OOPNUM = Form Number (Series Number)
*&---------------------------------------------------------------------*

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: s_budat  FOR dfkkko-budat OBLIGATORY,
                  s_vkont  FOR dfkkop-vkont OBLIGATORY,
                  s_oopnum FOR dfkkko-zzoopnum.
SELECTION-SCREEN END OF BLOCK b1.
