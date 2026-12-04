@EndUserText.label: 'Excel upload: result per row'
define abstract entity ZD_EINV_BTCFG_UPL_R
{
  RowNo               : abap.int4;
  CompanyCode         : abap.char(4);
  SalesOrganization   : abap.char(4);
  CustomBillingType   : abap.char(4);
  DistributionChannel : abap.char(2);
  Status              : abap.char(1);   // C = created, S = already exists (skipped), E = error
  Message             : abap.char(255);
}
