@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'e-Invoice billing type configuration'
define root view entity ZR_EINV_BTCFG
  as select from zeinv_btcfg
{
  key company_code            as CompanyCode,
  key sales_org               as SalesOrganization,
  key billing_type            as CustomBillingType,
  key distribution_channel    as DistributionChannel,
  key condition_type          as ConditionType,
  key discount_condition_type as DiscountConditionType,
  key other_condition_type    as OtherConditionType,
  key document_type           as DocumentType,
  key category                as Category,
  key export_category         as ExportCategory,
  key triangular_deal         as TriangularDeal,
  key cancellation_flag       as CancellationFlag,
  key foc_billing_type_flag   as FocBillingTypeFlag,

      @Semantics.user.createdBy: true
      created_by              as CreatedBy,
      @Semantics.systemDateTime.createdAt: true
      created_at              as CreatedAt,
      @Semantics.user.localInstanceLastChangedBy: true
      last_changed_by         as LastChangedBy,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at   as LocalLastChangedAt,
      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at         as LastChangedAt
}
