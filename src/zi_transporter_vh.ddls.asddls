@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Transporter (supplier) value help'
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_TRANSPORTER_VH
  as select from I_Supplier
{
  key Supplier,                                   // vendor number
      OrganizationBPName1 as TransporterName,     // name 1
      SupplierName,
      TaxNumber3          as TransporterGSTIN     // tax number 3 = GSTIN / transporter ID
}
