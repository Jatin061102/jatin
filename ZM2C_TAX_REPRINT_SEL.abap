*&---------------------------------------------------------------------*
*& Include ZM2C_TAX_REPRINT_SEL - selection screen
*&---------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE gv_tb1.
SELECT-OPTIONS: s_bukrs FOR gv_bukrs OBLIGATORY,
                s_budat FOR gv_budat OBLIGATORY,
                s_vkont FOR gv_vkont,
                s_opbel FOR gv_opbel,
                s_fnum  FOR gv_fnum.
PARAMETERS:     p_bupla TYPE bupla.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE gv_tb2.
PARAMETERS: p_oop RADIOBUTTON GROUP frm DEFAULT 'X',
            p_ack RADIOBUTTON GROUP frm,
            p_cin RADIOBUTTON GROUP frm.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE gv_tb3.
PARAMETERS: p_fore RADIOBUTTON GROUP mod DEFAULT 'X',
            p_back RADIOBUTTON GROUP mod.
SELECTION-SCREEN END OF BLOCK b3.
