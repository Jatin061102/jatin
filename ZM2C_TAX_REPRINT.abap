*&---------------------------------------------------------------------*
*& Report  ZM2C_TAX_REPRINT
*&---------------------------------------------------------------------*
*& FS      : DID_M2C_00E - Exception Handling - Tax forms Reprint
*& T-code  : ZTR_M2C_TAX_REPRINT
*& Purpose : Reprint Order of Payment / Charge Invoice /
*&           Acknowledgement Receipt / Cash Invoice WITHOUT watermark,
*&           foreground (ALV) or background (spool), with audit log.
*&---------------------------------------------------------------------*
REPORT zm2c_tax_reprint.

INCLUDE zm2c_tax_reprint_top.
INCLUDE zm2c_tax_reprint_sel.
INCLUDE zm2c_tax_reprint_e01.
INCLUDE zm2c_tax_reprint_f01.
