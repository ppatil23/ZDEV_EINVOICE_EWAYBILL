@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DATA DEFINITION EINVOICE DETAILS'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_EINVOICE_EWAYBILL_DETAILS
  as select from I_BillingDocumentItem as BillItem

  // ---- Header Company / Plant ----
  
     association [0..1] to ZI_COMPANYCODEADDRESS as _YY1_SD_CompanyCode   // custom plant address view
     on  _YY1_SD_CompanyCode.CompanyCode = BillItem.CompanyCode
  
     association [0..1] to ZI_PlantAddress as _YY1_PlantAddress   // custom plant address view
     on  _YY1_PlantAddress.Plant = $projection.Plant
     
  // ---- Bill-To Partner Association ----
  association [0..1] to ZI_PARTNERADDRESS as BillToParty
    on  BillToParty.BusinessPartner = BillItem.BillToParty
    and BillToParty.Customer        = BillItem.BillToParty

  // ---- Ship-To Partner Association ----
  association [0..1] to ZI_PARTNERADDRESS as ShipToParty
    on  ShipToParty.BusinessPartner = BillItem.ShipToParty
    and ShipToParty.Customer        = BillItem.ShipToParty



  // ---- Associations used for field lookups ----
  association [0..1] to I_ProductPlantIntlTrd as _I_ProductPlantIntlTrd
    on  _I_ProductPlantIntlTrd.Product = $projection.Product
    and _I_ProductPlantIntlTrd.Plant   = $projection.Plant

  association [0..1] to I_BusinessPlace as _I_BusinessPlace
    on  _I_BusinessPlace.CompanyCode   = BillItem.CompanyCode
    and _I_BusinessPlace.BusinessPlace = BillItem.Plant   // adjust if plant -> business place mapping differs



  // ---- Pricing condition associations (one per condition type) ----
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _ZPRO
    on  _ZPRO.BillingDocument = $projection.BillingDocument and _ZPRO.BillingDocumentItem = $projection.BillingDocumentItem and _ZPRO.ConditionType = 'ZPRO'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _ZPRX
    on  _ZPRX.BillingDocument = $projection.BillingDocument and _ZPRX.BillingDocumentItem = $projection.BillingDocumentItem and _ZPRX.ConditionType = 'ZPRX'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _ZASS
    on  _ZASS.BillingDocument = $projection.BillingDocument and _ZASS.BillingDocumentItem = $projection.BillingDocumentItem and _ZASS.ConditionType = 'ZASS'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _JOCG
    on  _JOCG.BillingDocument = $projection.BillingDocument and _JOCG.BillingDocumentItem = $projection.BillingDocumentItem and _JOCG.ConditionType = 'JOCG'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _JOSG
    on  _JOSG.BillingDocument = $projection.BillingDocument and _JOSG.BillingDocumentItem = $projection.BillingDocumentItem and _JOSG.ConditionType = 'JOSG'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _JOIG
    on  _JOIG.BillingDocument = $projection.BillingDocument and _JOIG.BillingDocumentItem = $projection.BillingDocumentItem and _JOIG.ConditionType = 'JOIG'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _ZYOF
    on  _ZYOF.BillingDocument = $projection.BillingDocument and _ZYOF.BillingDocumentItem = $projection.BillingDocumentItem and _ZYOF.ConditionType = 'ZYOF'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _ZYPN
    on  _ZYPN.BillingDocument = $projection.BillingDocument and _ZYPN.BillingDocumentItem = $projection.BillingDocumentItem and _ZYPN.ConditionType = 'ZYPN'
  association [0..1] to I_BillingDocumentItemPrcgElmnt as _ZTCH
    on  _ZTCH.BillingDocument = $projection.BillingDocument and _ZTCH.BillingDocumentItem = $projection.BillingDocumentItem and _ZTCH.ConditionType = 'ZTCH'
{
      // ===================== Item level (1-14) =====================
  key BillItem.BillingDocument,                                   // 1  CHAR(10)  Billing Document
  key BillItem.BillingDocumentItem,                               // 2  NUMC(6)   Item
      BillItem.BillingDocumentItemText,                           // 3  CHAR(40)  Item Description
      BillItem.Product,                                           // 4  CHAR(40)  Product
      BillItem.ProductGroup,                                      // 5  CHAR(9)   Product Group
      BillItem.Plant,                                             // 6  CHAR(4)   Plant

      @Semantics.quantity.unitOfMeasure: 'BillingQuantityUnit'
      BillItem.BillingQuantity,                                   // 7  QUAN(13,3) Invoiced Quantity
      BillItem.BillingQuantityUnit,                               // 8  UNIT(3)   Sales Unit

      @Semantics.amount.currencyCode: 'TransactionCurrency'
      BillItem.NetAmount,                                         // 9  CURR(15,2) Net Value
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      BillItem.TaxAmount,                                         // 10 CURR(13,2) Tax Amount
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      BillItem.GrossAmount,                                       // 11 CURR(15,2) Gross Value
      BillItem.TransactionCurrency,                               // 12 CUKY(5)   Document Currency
      BillItem.ReferenceSDDocument,                               // 13 CHAR(10)  Reference Document
      BillItem.SalesDocument,                                     // 14 CHAR(10)  Sales Document

      // ===================== Header level (15-33) =====================
      BillItem._BillingDocument.BillingDocumentType,              // 15 CHAR(4)   Billing Type
      BillItem._BillingDocument.SalesOrganization,                // 16 CHAR(4)   Sales Organization
      BillItem._BillingDocument.DistributionChannel,              // 17 CHAR(2)   Distribution Channel
      BillItem._BillingDocument.Division,                         // 18 CHAR(2)   Division
      BillItem._BillingDocument.BillingDocumentDate,              // 19 DATS(8)   Billing Date
      BillItem._BillingDocument.BillingDocumentIsCancelled,       // 20 CHAR(1)   Cancelled

      @Semantics.amount.currencyCode: 'TransactionCurrency'
      BillItem._BillingDocument.TotalNetAmount,                   // 21 CURR(15,2) Net Value
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      BillItem._BillingDocument.TotalTaxAmount,                   // 22 CURR(13,2) Tax Amount

      BillItem._BillingDocument.CompanyCode,                      // 23 CHAR(4)   Company Code
      BillItem._BillingDocument.FiscalYear,                       // 24 NUMC(4)   Fiscal Year
      BillItem._BillingDocument.AccountingDocument,               // 25 CHAR(10)  Document Number
      BillItem._BillingDocument.YY1_CustomBillingType_BDH,        // 26 CHAR(4)   CustomBillingType
     //  BillItem._BillingDocument._AccountingDocument.PostingDate,  // 27 DATS(8)   Posting Date
      BillItem._BillingDocument.AccountingPostingStatus,          // 28 CHAR(1)   Posting Status
      BillItem._BillingDocument.CreationDate,                     // 29 DATS(8)   Created On
      BillItem._BillingDocument.CreationTime,                     // 30 TIMS(6)   Time
      BillItem._BillingDocument.CreatedByUser,                    // 31 CHAR(12)  Created By
      BillItem._BillingDocument.AccountingExchangeRate,           // 32 DEC(9,5)  Accounting Exchange Rate
      _I_ProductPlantIntlTrd.ConsumptionTaxCtrlCode,              // 33 CHAR(16)  Control Code

      // ===================== Bill-To Party (34-47) =====================
      BillToParty.OrganizationName1    as BillToPartyName1,       // 34 CHAR(40)
      BillToParty.OrganizationName2    as BillToPartyName2,       // 35 CHAR(40)
      BillToParty.CityName             as BillToPartyCity,        // 36 CHAR(40)
      BillToParty.StreetPrefixName1    as BillToPartyStreet2,     // 38 CHAR(40)
      BillToParty.StreetPrefixName2    as BillToPartyStreet3,     // 39 CHAR(40)
      BillToParty.StreetSuffixName1    as BillToPartyStreet4,     // 40 CHAR(40)
      BillToParty.StreetSuffixName2    as BillToPartyStreet5,     // 41 CHAR(40)
      BillToParty.CareOfName           as BillToPartyCareOfName,  // 42 CHAR(40)
      BillToParty.HouseNumber          as BillToPartyHouseNumber, // 43 CHAR(10)
      BillToParty.Country              as BillToPartyCountry,     // 44 CHAR(3)
      BillToParty.Region               as BillToPartyRegion,      // 45 CHAR(3)
      BillToParty.PostalCode           as BillToPartyPostalCode,  // 46 CHAR(10)
      BillToParty.TaxNumber3            as BillToPartyBPTaxNumber, // 47 CHAR(20)

      // ===================== Plant GST (48) =====================
      _I_BusinessPlace.IN_GSTIdentificationNumber as PlantGSTIN, // 48 CHAR(18)

      // ===================== Ship-To Party (49-63) =====================
      ShipToParty.OrganizationName1    as ShipToPartyName1,       // 49 CHAR(40)
      ShipToParty.OrganizationName2    as ShipToPartyName2,       // 50 CHAR(40)
      ShipToParty.CityName             as ShipToPartyCity,        // 51 CHAR(40)
      ShipToParty.StreetName           as ShipToPartyStreet,      // 52 CHAR(60)
      ShipToParty.StreetPrefixName1    as ShipToPartyStreet2,     // 53 CHAR(40)
      ShipToParty.StreetPrefixName2    as ShipToPartyStreet3,     // 54 CHAR(40)
      ShipToParty.StreetSuffixName1    as ShipToPartyStreet4,     // 55 CHAR(40)
      ShipToParty.StreetSuffixName2    as ShipToPartyStreet5,     // 56 CHAR(40)
      ShipToParty.CareOfName           as ShipToPartyCareOfName,  // 57 CHAR(40)
      ShipToParty.HouseNumber          as ShipToPartyHouseNumber, // 58 CHAR(10)
      ShipToParty.Country              as ShipToPartyCountry,     // 59 CHAR(3)
      ShipToParty.Region               as ShipToPartyRegion,      // 60 CHAR(3)
      ShipToParty.PostalCode           as ShipToPartyPostalCode,  // 61 CHAR(10)
      ShipToParty.TaxNumber3            as ShipToPartyTaxNumber1,  // 62 CHAR(20)
      ShipToParty.Customer           as ShipToParty_Customer,   // 63 CHAR(10)  Ship To Party

      // ===================== Pricing conditions (64-84) =====================
      _ZPRO.ConditionRateValue         as ZPRORate,               // 64 DEC(24,9)
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _ZPRO.ConditionAmount            as ZPROAmount,             // 65 CURR(25,2)

      BillItem._BillingDocument.YY1_ZEU_TriangularDeal_BDH,       // 66 CHAR(1)   ZEU_Triangular Deal
      BillItem.CancelledBillingDocument,                          // 67 CHAR(10)  Canceled Bill. Doc.
    //  BillItem._BillingDocument._YY1_CustomBillingType_BDH_Text.Description
     //                                  as CustomBillingTypeDescription, // 68 CHAR(60)

      _ZPRX.ConditionRateValue         as ZPRXRate,               // 69
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _ZPRX.ConditionAmount            as ZPRXAmount,             // 70
      _ZASS.ConditionRateValue         as ZASSRate,               // 71
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _ZASS.ConditionAmount            as ZASSAmount,             // 72
      _JOCG.ConditionRateValue         as JOCGRate,               // 73
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _JOCG.ConditionAmount            as JOCGAmount,             // 74
      _JOSG.ConditionRateValue         as JOSGRate,               // 75
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _JOSG.ConditionAmount            as JOSGAmount,             // 76
      _JOIG.ConditionRateValue         as JOIGRate,               // 77
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _JOIG.ConditionAmount            as JOIGAmount,             // 78
      _ZYOF.ConditionRateValue         as ZYOFRate,               // 79
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _ZYOF.ConditionAmount            as ZYOFAmount,             // 80
      _ZYPN.ConditionRateValue         as ZYPNRate,               // 81
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _ZYPN.ConditionAmount            as ZYPNAmount,             // 82
      _ZTCH.ConditionRateValue         as ZTCHRate,               // 83
      @Semantics.amount.currencyCode: 'TransactionCurrency'
      _ZTCH.ConditionAmount            as ZTCHAmount,             // 84
      
     _YY1_SD_CompanyCode.AddresseeName1 as ComapanyCodeName1,

      // ===================== Plant address (85-91) =====================
       _YY1_PlantAddress.PlantName,                                // 85 CHAR(30)
       _YY1_PlantAddress.PlantStreetName,                          // 86 CHAR(60)
       _YY1_PlantAddress.PlantCareOfName,                          // 87 CHAR(40)
       _YY1_PlantAddress.CityName,                                 // 88 CHAR(40)
       _YY1_PlantAddress.PlantPostalCode,                          // 89 CHAR(10)
       _YY1_PlantAddress.PlantCountryName,                         // 90 CHAR(50)
       _YY1_PlantAddress.PlantRegionCode,                          // 91 CHAR(20)

      // ===================== Exposed associations (92-109) =====================
      BillItem._BillingDocument,                                  // 92
      BillItem._Product,                                          // 93
      BillItem._ProductText,                                      // 94
      BillItem._ProductGroup,                                     // 95
      BillItem._Plant,                                            // 96
      BillItem._BillingQuantityUnit,                              // 97
      BillItem._TransactionCurrency,                              // 98
      BillItem._SalesDocument,                                    // 99
      BillItem._BillingDocument._DistributionChannel,             // 100
      BillItem._BillingDocument._SalesOrganization,               // 101
      BillItem._BillingDocument._BillingDocumentType,             // 102
      BillItem._BillingDocument._Division,                        // 103
     
     // BillItem._BillingDocument._YY1_CancelledBillingType_BDH,    // 107
     // BillItem._BillingDocument._AccountingPostingStatus_1,       // 108
      BillItem._CancelledBillingDocument                          // 109
}
