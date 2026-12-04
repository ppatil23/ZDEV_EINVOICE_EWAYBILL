@AccessControl.authorizationCheck: #NOT_REQUIRED
@Metadata.allowExtensions: true
@EndUserText.label: 'e-Invoice billing type configuration'
@ObjectModel.semanticKey: [ 'CompanyCode', 'SalesOrganization', 'CustomBillingType', 'DistributionChannel', 'DocumentType' ]
@Search.searchable: true
define root view entity ZC_EINV_BTCFG
  provider contract transactional_query
  as projection on ZR_EINV_BTCFG
{
      @EndUserText.label: 'Company Code'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CompanyCode', element: 'CompanyCode' } }]
      @Search.defaultSearchElement: true
  key CompanyCode,

      @EndUserText.label: 'Sales Organization'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_SalesOrganization', element: 'SalesOrganization' } }]
  key SalesOrganization,

      @EndUserText.label: 'Billing Type'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_BillingDocumentType', element: 'BillingDocumentType' } }]
      @Search.defaultSearchElement: true
  key CustomBillingType,

      @EndUserText.label: 'Distribution Channel'
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_DistributionChannel', element: 'DistributionChannel' } }]
  key DistributionChannel,

      @EndUserText.label: 'Condition Type'
  key ConditionType,
      @EndUserText.label: 'Discount Condition Type'
  key DiscountConditionType,
      @EndUserText.label: 'Other Condition Type'
  key OtherConditionType,
      @EndUserText.label: 'Document Type (INV/CRN/DBN)'
  key DocumentType,
      @EndUserText.label: 'Category (Supply Type)'
  key Category,
      @EndUserText.label: 'Export Category'
  key ExportCategory,
      @EndUserText.label: 'Triangular Deal within the EU'
  key TriangularDeal,
      @EndUserText.label: 'Cancellation Flag'
  key CancellationFlag,
      @EndUserText.label: 'FOC Billing Type'
  key FocBillingTypeFlag,

      CreatedBy,
      CreatedAt,
      LastChangedBy,
      LocalLastChangedAt,
      LastChangedAt
}
