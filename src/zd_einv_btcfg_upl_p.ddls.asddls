@EndUserText.label: 'Excel upload: parameter'
define abstract entity ZD_EINV_BTCFG_UPL_P
{
  // {"ROWS":[{"ROW_NO":2,"COMPANY_CODE":"1001",...}]} - built by the Fiori app from the Excel file
  RowsJson : abap.string(0);
}
