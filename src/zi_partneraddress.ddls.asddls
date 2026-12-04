@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DATA DEFINITION PARTNERADDRESS'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_PARTNERADDRESS
  as select from I_BusinessPartnerCustomer as Customer
    left outer join I_Address_2                as _I_Address_2
      on _I_Address_2.AddressID = Customer.AddressID
    left outer join I_Businesspartnertaxnumber as _I_Businesspartnertaxnumber
      on _I_Businesspartnertaxnumber.BusinessPartner = Customer.BusinessPartner
{
   key Customer.Customer                             as Customer,
  key Customer.BusinessPartner                      as BusinessPartner,
      _I_Address_2.OrganizationName1                                 as OrganizationName1,
      _I_Address_2.OrganizationName2                                 as OrganizationName2,
      _I_Address_2.CityName                                          as CityName,
      _I_Address_2.Street                                            as Street,
      _I_Address_2.StreetName                                        as StreetName,
      _I_Address_2.StreetPrefixName1                                 as StreetPrefixName1,
      _I_Address_2.StreetPrefixName2                                 as StreetPrefixName2,
      _I_Address_2.StreetSuffixName1                                 as StreetSuffixName1,
      _I_Address_2.StreetSuffixName2                                 as StreetSuffixName2,
      _I_Address_2.CareOfName                                        as CareOfName,
      _I_Address_2.HouseNumber                                       as HouseNumber,
      _I_Address_2.Country                                           as Country,
      _I_Address_2.Region                                            as Region,
      _I_Address_2.OrganizationName3                                 as OrganizationName3,
      _I_Address_2.OrganizationName4                                 as OrganizationName4,
      _I_Address_2.AddressID                                         as AddressID,
      _I_Address_2.CorrespondenceLanguage                            as CorrespondenceLanguage,
      _I_Address_2._Country._Text.CountryName                        as CountryName,
      _I_Address_2.PostalCode                                        as PostalCode,
      _I_Address_2.DistrictName                                      as DistrictName,
      _I_Businesspartnertaxnumber.BPTaxNumber                        as TaxNumber3,
      _I_Businesspartnertaxnumber.BPTaxType                          as BPTaxType,

      /* Exposed Associations */
      Customer._BusinessPartner                     as _BusinessPartner
   
}
