@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'DATA DEFINITION PLANT ADDRESS'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_PlantAddress   as select from I_Plant

  association [0..1] to I_Address_2 as _I_Address_2
    on _I_Address_2.AddressID = I_Plant.AddressID
{
      @EndUserText.label: 'Plant'
  key I_Plant.Plant,                                                            // 1  CHAR(4)

      @EndUserText.label: 'Plant Name'
      I_Plant.PlantName,                                                        // 2  CHAR(30)

      @EndUserText.label: 'PlantStreet 2'
      _I_Address_2.StreetPrefixName1 as PlantStreetPrefixName1,                 // 3  CHAR(40)

      @EndUserText.label: 'PlantStreet 3'
      _I_Address_2.StreetPrefixName2 as PlantStreetPrefixName2,                 // 4  CHAR(40)

      @EndUserText.label: 'PlantStreet 4'
      _I_Address_2.StreetSuffixName1 as PlantStreetSuffixName1,                 // 5  CHAR(40)

      @EndUserText.label: 'PlantStreet 5'
      _I_Address_2.StreetSuffixName2 as PlantStreetSuffixName2,                 // 6  CHAR(40)

      @EndUserText.label: 'Plant c/o'
      _I_Address_2.CareOfName        as PlantCareOfName,                        // 7  CHAR(40)

      @EndUserText.label: 'PlantStreet'
      _I_Address_2.StreetName        as PlantStreetName,                        // 8  CHAR(60)

      @EndUserText.label: 'PlantEmail Address'
      _I_Address_2._EmailAddress.EmailAddress as PlantEmailAddress,             // 9  CHAR(241)

      @EndUserText.label: 'PlantDistrict'
      _I_Address_2.DistrictName      as PlantDistrictName,                      // 10 CHAR(40)

      @EndUserText.label: 'City'
      _I_Address_2.CityName          as CityName,                               // 11 CHAR(40)

      @EndUserText.label: 'PlantPostal Code'
      _I_Address_2.PostalCode        as PlantPostalCode,                        // 12 CHAR(10)

      @EndUserText.label: 'PlantCountry/Region Name'
      _I_Address_2._Country._Text[1: Language = $session.system_language].CountryName
                                     as PlantCountryName,                       // 13 CHAR(50)

      @EndUserText.label: 'PlantRegionDescription'
      _I_Address_2._Region.Region as PlantRegionCode,                        // 14 CHAR(20)
                               

      @EndUserText.label: 'PlantTelephone Number'
      _I_Address_2._PhoneNumber.InternationalPhoneNumber
                                     as PlantPhoneNumber                        // 15 CHAR(30)
                                     
}
