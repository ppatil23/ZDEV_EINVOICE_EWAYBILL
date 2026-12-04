"! Handler for BillingTypeConfig: global authorization, save validation, Excel mass upload.
CLASS lhc_billingtypeconfig DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PUBLIC SECTION.
    "! Values of one configuration row (component names = CDS element names)
    TYPES:
      BEGIN OF ty_values,
        companycode           TYPE c LENGTH 4,
        salesorganization     TYPE c LENGTH 4,
        custombillingtype     TYPE c LENGTH 4,
        distributionchannel   TYPE c LENGTH 2,
        conditiontype         TYPE c LENGTH 4,
        discountconditiontype TYPE c LENGTH 4,
        otherconditiontype    TYPE c LENGTH 4,
        documenttype          TYPE c LENGTH 3,
        category              TYPE c LENGTH 10,
        exportcategory        TYPE c LENGTH 10,
        triangulardeal        TYPE c LENGTH 1,
        cancellationflag      TYPE c LENGTH 1,
        focbillingtypeflag    TYPE c LENGTH 1,
      END OF ty_values,
      BEGIN OF ty_issue,
        field TYPE string,   " CDS element name, e.g. CompanyCode
        text  TYPE string,
      END OF ty_issue,
      tt_issue TYPE STANDARD TABLE OF ty_issue WITH EMPTY KEY.

    "! Checks shared by the Fiori edit (validation) and the Excel upload
    CLASS-METHODS check_values
      IMPORTING is_values       TYPE ty_values
      RETURNING VALUE(rt_issue) TYPE tt_issue.

  PRIVATE SECTION.
    "! One row as sent by the Fiori app (asJSON: upper-case names, all text)
    TYPES:
      BEGIN OF ty_in,
        row_no                  TYPE i,
        company_code            TYPE string,
        sales_org               TYPE string,
        billing_type            TYPE string,
        distribution_channel    TYPE string,
        condition_type          TYPE string,
        discount_condition_type TYPE string,
        other_condition_type    TYPE string,
        document_type           TYPE string,
        category                TYPE string,
        export_category         TYPE string,
        triangular_deal         TYPE string,
        cancellation_flag       TYPE string,
        foc_billing_type_flag   TYPE string,
      END OF ty_in,
      tt_in TYPE STANDARD TABLE OF ty_in WITH EMPTY KEY,

      BEGIN OF ty_len,
        field TYPE string,
        value TYPE string,
        len   TYPE i,
      END OF ty_len,
      tt_len TYPE STANDARD TABLE OF ty_len WITH EMPTY KEY,

      BEGIN OF ty_pending,
        row_no TYPE i,
        cid    TYPE abp_behv_cid,
        values TYPE ty_values,
        update TYPE abap_bool,
      END OF ty_pending,
      tt_pending TYPE STANDARD TABLE OF ty_pending WITH EMPTY KEY.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR BillingTypeConfig RESULT result.

    METHODS validateconfig FOR VALIDATE ON SAVE
      IMPORTING keys FOR BillingTypeConfig~validateConfig.

    METHODS uploadexcel FOR MODIFY
      IMPORTING keys FOR ACTION BillingTypeConfig~uploadExcel RESULT result.

    CLASS-METHODS norm
      IMPORTING iv_value        TYPE string
      RETURNING VALUE(rv_value) TYPE string.

    "! X / Y / YES / TRUE / 1 -> X;  blank / N / NO / FALSE / 0 / - -> blank;  anything else -> as entered
    CLASS-METHODS norm_flag
      IMPORTING iv_value       TYPE string
      RETURNING VALUE(rv_flag) TYPE string.

ENDCLASS.


CLASS lhc_billingtypeconfig IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Everything allowed (same as the ADT-generated default).
    " TODO: add an AUTHORITY-CHECK on your custom authorization object for create/update/delete/uploadExcel.
  ENDMETHOD.


  METHOD check_values.
    " No business checks: values are saved as entered (no master data check against
    " company code, sales organization, billing type, distribution channel, and no
    " required fields / allowed value lists). Add checks here again if needed later –
    " they are used by both the app (validation) and the Excel upload.
    CLEAR rt_issue.
    IF is_values IS INITIAL.
      RETURN.
    ENDIF.
  ENDMETHOD.


  METHOD validateconfig.
    READ ENTITIES OF zr_einv_btcfg IN LOCAL MODE
      ENTITY BillingTypeConfig
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_config).

    LOOP AT lt_config INTO DATA(ls_config).
      " clear old messages of this validation
      APPEND VALUE #( %tky = ls_config-%tky %state_area = 'VALIDATE_CONFIG' ) TO reported-billingtypeconfig.

      DATA(lt_issue) = check_values( CORRESPONDING #( ls_config ) ).
      IF lt_issue IS INITIAL.
        CONTINUE.
      ENDIF.

      APPEND VALUE #( %tky = ls_config-%tky ) TO failed-billingtypeconfig.
      LOOP AT lt_issue INTO DATA(ls_issue).
        DATA ls_rep LIKE LINE OF reported-billingtypeconfig.
        CLEAR ls_rep.
        ls_rep-%tky        = ls_config-%tky.
        ls_rep-%state_area = 'VALIDATE_CONFIG'.
        ls_rep-%msg        = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                    text     = ls_issue-text ).
        " highlight the field on the object page
        ASSIGN COMPONENT to_upper( ls_issue-field ) OF STRUCTURE ls_rep-%element TO FIELD-SYMBOL(<lv_element>).
        IF sy-subrc = 0.
          <lv_element> = if_abap_behv=>mk-on.
        ENDIF.
        UNASSIGN <lv_element>.
        APPEND ls_rep TO reported-billingtypeconfig.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD uploadexcel.
    DATA lt_in      TYPE tt_in.
    DATA lt_pending TYPE tt_pending.
    DATA lt_create  TYPE TABLE FOR CREATE zr_einv_btcfg.
    DATA lt_seen    TYPE SORTED TABLE OF string WITH UNIQUE KEY table_line.

    LOOP AT keys INTO DATA(ls_key).
      CLEAR: lt_in, lt_pending, lt_create, lt_seen.

      " ---- 1. read the rows {"ROWS":[{...}]}
      TRY.
          CALL TRANSFORMATION id SOURCE XML ls_key-%param-RowsJson RESULT rows = lt_in.
        CATCH cx_transformation_error INTO DATA(lx_trans).
          APPEND VALUE #( %cid  = ls_key-%cid
                          %param = VALUE #( Status = 'E' Message = |File content could not be read: { lx_trans->get_text( ) }| ) )
                 TO result.
          CONTINUE.
      ENDTRY.

      " ---- 2. normalize + check every row
      LOOP AT lt_in INTO DATA(ls_in).
        DATA(lv_dc) = norm( ls_in-distribution_channel ).
        IF strlen( lv_dc ) = 1 AND lv_dc CO '0123456789'.
          lv_dc = |0{ lv_dc }|.              " Excel drops the leading zero: 1 -> 01
        ENDIF.

        " length check before the values go into fixed-length fields
        DATA(lt_len) = VALUE tt_len(
          ( field = `CompanyCode`           value = norm( ls_in-company_code )            len = 4 )
          ( field = `SalesOrganization`     value = norm( ls_in-sales_org )               len = 4 )
          ( field = `CustomBillingType`     value = norm( ls_in-billing_type )            len = 4 )
          ( field = `DistributionChannel`   value = lv_dc                                 len = 2 )
          ( field = `ConditionType`         value = norm( ls_in-condition_type )          len = 4 )
          ( field = `DiscountConditionType` value = norm( ls_in-discount_condition_type ) len = 4 )
          ( field = `OtherConditionType`    value = norm( ls_in-other_condition_type )    len = 4 )
          ( field = `DocumentType`          value = norm( ls_in-document_type )           len = 3 )
          ( field = `Category`              value = norm( ls_in-category )                len = 10 )
          ( field = `ExportCategory`        value = norm( ls_in-export_category )         len = 10 )
          ( field = `TriangularDeal`        value = norm_flag( ls_in-triangular_deal )       len = 1 )
          ( field = `CancellationFlag`      value = norm_flag( ls_in-cancellation_flag )     len = 1 )
          ( field = `FocBillingTypeFlag`    value = norm_flag( ls_in-foc_billing_type_flag ) len = 1 ) ).
        DATA(lt_issue) = VALUE tt_issue( ).
        LOOP AT lt_len INTO DATA(ls_l) WHERE value IS NOT INITIAL.
          IF strlen( ls_l-value ) > ls_l-len.
            APPEND VALUE #( field = ls_l-field
                            text  = |{ ls_l-field } '{ ls_l-value }' is longer than { ls_l-len } characters| ) TO lt_issue.
          ENDIF.
        ENDLOOP.

        DATA(ls_values) = VALUE ty_values(
          companycode           = norm( ls_in-company_code )
          salesorganization     = norm( ls_in-sales_org )
          custombillingtype     = norm( ls_in-billing_type )
          distributionchannel   = lv_dc
          conditiontype         = norm( ls_in-condition_type )
          discountconditiontype = norm( ls_in-discount_condition_type )
          otherconditiontype    = norm( ls_in-other_condition_type )
          documenttype          = norm( ls_in-document_type )
          category              = norm( ls_in-category )
          exportcategory        = norm( ls_in-export_category )
          triangulardeal        = norm_flag( ls_in-triangular_deal )
          cancellationflag      = norm_flag( ls_in-cancellation_flag )
          focbillingtypeflag    = norm_flag( ls_in-foc_billing_type_flag ) ).

        IF lt_issue IS INITIAL.
          lt_issue = check_values( ls_values ).
        ENDIF.

        " same key twice in the file
        " all 13 fields are the key
        DATA(lv_key) = |{ ls_values-companycode }/{ ls_values-salesorganization }/{ ls_values-custombillingtype }/{ ls_values-distributionchannel }/| &&
                       |{ ls_values-conditiontype }/{ ls_values-discountconditiontype }/{ ls_values-otherconditiontype }/{ ls_values-documenttype }/| &&
                       |{ ls_values-category }/{ ls_values-exportcategory }/{ ls_values-triangulardeal }/{ ls_values-cancellationflag }/{ ls_values-focbillingtypeflag }|.
        IF lt_issue IS INITIAL.
          INSERT lv_key INTO TABLE lt_seen.
          IF sy-subrc <> 0.
            APPEND VALUE #( field = `` text = `The same row (all columns identical) appears more than once in the file` ) TO lt_issue.
          ENDIF.
        ENDIF.

        " key open in a draft by someone -> cannot be changed now
        IF lt_issue IS INITIAL.
          SELECT SINGLE @abap_true FROM zeinv_btcfg_d
            WHERE companycode         = @ls_values-companycode
              AND salesorganization   = @ls_values-salesorganization
              AND custombillingtype   = @ls_values-custombillingtype
              AND distributionchannel   = @ls_values-distributionchannel
              AND conditiontype         = @ls_values-conditiontype
              AND discountconditiontype = @ls_values-discountconditiontype
              AND otherconditiontype    = @ls_values-otherconditiontype
              AND documenttype          = @ls_values-documenttype
              AND category              = @ls_values-category
              AND exportcategory        = @ls_values-exportcategory
              AND triangulardeal        = @ls_values-triangulardeal
              AND cancellationflag      = @ls_values-cancellationflag
              AND focbillingtypeflag    = @ls_values-focbillingtypeflag
            INTO @DATA(lv_in_draft).
          IF lv_in_draft = abap_true.
            APPEND VALUE #( field = `` text = `This row is being edited in the app (open draft) – save or discard the draft first` ) TO lt_issue.
          ENDIF.
          CLEAR lv_in_draft.
        ENDIF.

        IF lt_issue IS NOT INITIAL.
          APPEND VALUE #( %cid   = ls_key-%cid
                          %param = VALUE #( RowNo               = ls_in-row_no
                                            CompanyCode         = ls_values-companycode
                                            SalesOrganization   = ls_values-salesorganization
                                            CustomBillingType   = ls_values-custombillingtype
                                            DistributionChannel = ls_values-distributionchannel
                                            Status              = 'E'
                                            Message             = REDUCE string( INIT t = `` FOR ls_i IN lt_issue
                                                                                 NEXT t = COND #( WHEN t IS INITIAL THEN ls_i-text ELSE |{ t }; { ls_i-text }| ) ) ) )
                 TO result.
          CONTINUE.
        ENDIF.

        " ---- 3. exact row already in the table? (all fields = key -> nothing to update, skip it)
        SELECT SINGLE @abap_true FROM zeinv_btcfg
          WHERE company_code            = @ls_values-companycode
            AND sales_org               = @ls_values-salesorganization
            AND billing_type            = @ls_values-custombillingtype
            AND distribution_channel    = @ls_values-distributionchannel
            AND condition_type          = @ls_values-conditiontype
            AND discount_condition_type = @ls_values-discountconditiontype
            AND other_condition_type    = @ls_values-otherconditiontype
            AND document_type           = @ls_values-documenttype
            AND category                = @ls_values-category
            AND export_category         = @ls_values-exportcategory
            AND triangular_deal         = @ls_values-triangulardeal
            AND cancellation_flag       = @ls_values-cancellationflag
            AND foc_billing_type_flag   = @ls_values-focbillingtypeflag
          INTO @DATA(lv_exists).

        APPEND VALUE #( row_no = ls_in-row_no
                        cid    = |ROW{ ls_in-row_no }|
                        values = ls_values
                        update = lv_exists ) TO lt_pending.
        CLEAR lv_exists.
      ENDLOOP.

      " ---- 4. write active instances directly (no draft); existing rows are skipped
      LOOP AT lt_pending INTO DATA(ls_p) WHERE update = abap_false.
        APPEND VALUE #( %cid                  = ls_p-cid
                        %is_draft             = if_abap_behv=>mk-off
                        CompanyCode           = ls_p-values-companycode
                        SalesOrganization     = ls_p-values-salesorganization
                        CustomBillingType     = ls_p-values-custombillingtype
                        DistributionChannel   = ls_p-values-distributionchannel
                        ConditionType         = ls_p-values-conditiontype
                        DiscountConditionType = ls_p-values-discountconditiontype
                        OtherConditionType    = ls_p-values-otherconditiontype
                        DocumentType          = ls_p-values-documenttype
                        Category              = ls_p-values-category
                        ExportCategory        = ls_p-values-exportcategory
                        TriangularDeal        = ls_p-values-triangulardeal
                        CancellationFlag      = ls_p-values-cancellationflag
                        FocBillingTypeFlag    = ls_p-values-focbillingtypeflag ) TO lt_create.
      ENDLOOP.

      DATA ls_failed   TYPE RESPONSE FOR FAILED EARLY zr_einv_btcfg.
      DATA ls_reported TYPE RESPONSE FOR REPORTED EARLY zr_einv_btcfg.
      CLEAR: ls_failed, ls_reported.

      IF lt_create IS NOT INITIAL.
        MODIFY ENTITIES OF zr_einv_btcfg IN LOCAL MODE
          ENTITY BillingTypeConfig
            CREATE FIELDS ( CompanyCode SalesOrganization CustomBillingType DistributionChannel
                            ConditionType DiscountConditionType OtherConditionType DocumentType
                            Category ExportCategory TriangularDeal CancellationFlag FocBillingTypeFlag )
              WITH lt_create
          FAILED ls_failed
          REPORTED ls_reported.
      ENDIF.

      " ---- 5. result per row
      LOOP AT lt_pending INTO ls_p.
        DATA(lv_failed) = abap_false.
        DATA(lv_msg)    = ``.

        IF ls_p-update = abap_false.
          lv_failed = xsdbool( line_exists( ls_failed-billingtypeconfig[ %cid = ls_p-cid ] ) ).
          LOOP AT ls_reported-billingtypeconfig INTO DATA(ls_r) WHERE %cid = ls_p-cid.
            IF ls_r-%msg IS BOUND.
              lv_msg = ls_r-%msg->if_message~get_text( ).
            ENDIF.
          ENDLOOP.
        ENDIF.

        APPEND VALUE #( %cid   = ls_key-%cid
                        %param = VALUE #( RowNo               = ls_p-row_no
                                          CompanyCode         = ls_p-values-companycode
                                          SalesOrganization   = ls_p-values-salesorganization
                                          CustomBillingType   = ls_p-values-custombillingtype
                                          DistributionChannel = ls_p-values-distributionchannel
                                          Status              = COND #( WHEN lv_failed = abap_true THEN 'E'
                                                                        WHEN ls_p-update = abap_true THEN 'S'
                                                                        ELSE 'C' )
                                          Message             = COND #( WHEN lv_failed = abap_true
                                                                        THEN COND #( WHEN lv_msg IS INITIAL THEN `Could not be saved (locked?)` ELSE lv_msg )
                                                                        WHEN ls_p-update = abap_true THEN `Already exists – skipped`
                                                                        ELSE `Created` ) ) )
               TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD norm.
    rv_value = to_upper( condense( iv_value ) ).
  ENDMETHOD.


  METHOD norm_flag.
    DATA(lv) = norm( iv_value ).
    CASE lv.
      WHEN `X` OR `Y` OR `YES` OR `TRUE` OR `1`.
        rv_flag = `X`.
      WHEN `` OR `N` OR `NO` OR `FALSE` OR `0` OR `-`.
        rv_flag = ``.
      WHEN OTHERS.
        rv_flag = lv.    " saved as entered (no validation)
    ENDCASE.
  ENDMETHOD.

ENDCLASS.

