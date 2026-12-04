@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DATA DEFINITION COMPANY CODE ADDRESS'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_COMPANYCODEADDRESS as select from I_CompanyCode as CompanyCode
    left outer join I_OrgAddressDefaultRprstn as _I_OrgAddressDefaultRprstn
      on _I_OrgAddressDefaultRprstn.AddressID = CompanyCode.AddressID
{
  key CompanyCode.CompanyCode                                as CompanyCode,
      CompanyCode.CompanyCodeName                            as CompanyCodeName,
      _I_OrgAddressDefaultRprstn.PostalCode                  as PostalCode,
      _I_OrgAddressDefaultRprstn.CompanyPostalCode           as CompanyPostalCode,
      _I_OrgAddressDefaultRprstn.StreetName                  as StreetName,
      _I_OrgAddressDefaultRprstn.StreetPrefixName1           as StreetPrefixName1,
      _I_OrgAddressDefaultRprstn.StreetPrefixName2           as StreetPrefixName2,
      _I_OrgAddressDefaultRprstn.StreetSuffixName1           as StreetSuffixName1,
      _I_OrgAddressDefaultRprstn.StreetSuffixName2           as StreetSuffixName2,
      _I_OrgAddressDefaultRprstn.HouseNumber                 as HouseNumber,
      _I_OrgAddressDefaultRprstn.Country                     as Country,
      _I_OrgAddressDefaultRprstn.Region                      as Region,
      _I_OrgAddressDefaultRprstn.CareOfName                  as CareOfName,
      _I_OrgAddressDefaultRprstn.AddresseeName1              as AddresseeName1,
      _I_OrgAddressDefaultRprstn.AddresseeName2              as AddresseeName2,

      /* Exposed Associations (Country & Region are already in the select list above) */
      _I_OrgAddressDefaultRprstn._Country                    as _Country,
      _I_OrgAddressDefaultRprstn._Region                     as _Region

    
}
