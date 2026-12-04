
CLASS zcl_hs_generate_irn DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_http_service_extension.

  PRIVATE SECTION.
    "! Which credential keys the CPI/GSP endpoint expects in the JSON body
    CONSTANTS:
      BEGIN OF c_cred_style,
        lower TYPE c LENGTH 1 VALUE 'L', " client_code / user_code / password
        upper TYPE c LENGTH 1 VALUE 'U', " CLIENTCODE / USERCODE / PASSWORD  + client_code / user_code / password
      END OF c_cred_style.

    TYPES:
      BEGIN OF ty_route,
        action     TYPE string,      " upper-case lookup key
        name       TYPE string,      " display name, e.g. GenerateIRN
        cpi_path   TYPE string,      " path on the CPI runtime host
        cred_style TYPE c LENGTH 1,
      END OF ty_route,
      tt_route TYPE SORTED TABLE OF ty_route WITH UNIQUE KEY action,
      tt_route_def TYPE STANDARD TABLE OF ty_route WITH EMPTY KEY,

      BEGIN OF ty_config,
        cpi_base_url    TYPE string,
        cpi_user        TYPE string,
        cpi_password    TYPE string,
        gsp_client_code TYPE string,
        gsp_user_code   TYPE string,
        gsp_password    TYPE string,
        " billing document API (texts) - own tenant, communication user of scenario SAP_COM_0120
        api_base_url    TYPE string,   " https://myXXXXXX-api.s4hana.cloud.sap (blank = derived from this system)
        api_user        TYPE string,
        api_password    TYPE string,
      END OF ty_config,

      " ---- GetBillingTexts ----
      BEGIN OF ty_text,
        billingdocument TYPE string,
        language        TYPE string,
        longtextid      TYPE string,
        longtext        TYPE string,
      END OF ty_text,
      tt_text TYPE STANDARD TABLE OF ty_text WITH EMPTY KEY,
      BEGIN OF ty_text_resp,
        value TYPE tt_text,
      END OF ty_text_resp,

      " ---- GetEInvPricing ----
      BEGIN OF ty_prc_in,
        billing_document    TYPE string,
        custom_billing_type TYPE string,   " YY1_CustomBillingType_BDH (blank -> standard billing type)
      END OF ty_prc_in,
      tt_prc_in TYPE STANDARD TABLE OF ty_prc_in WITH EMPTY KEY,

      "! one line per item + condition type (amounts of several counters are added up)
      BEGIN OF ty_prc_cond,
        item        TYPE string,           " 10, 20 ... (no leading zeros)
        cond_type   TYPE string,
        rate        TYPE decfloat34,       " ConditionRateValue (price or %)
        amount      TYPE decfloat34,       " ConditionAmount in document currency
        statistical TYPE abap_bool,
      END OF ty_prc_cond,
      tt_prc_cond TYPE STANDARD TABLE OF ty_prc_cond WITH EMPTY KEY,

      "! business fields of ZEINV_BTCFG
      BEGIN OF ty_prc_cfg,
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
      END OF ty_prc_cfg,
      tt_prc_cfg TYPE STANDARD TABLE OF ty_prc_cfg WITH EMPTY KEY,

      BEGIN OF ty_prc_doc,
        billing_document     TYPE string,
        found                TYPE abap_bool,   " X = billing document read
        message              TYPE string,
        company_code         TYPE string,
        sales_org            TYPE string,
        distribution_channel TYPE string,
        billing_type         TYPE string,      " standard billing type (F2, G2 ...)
        custom_billing_type  TYPE string,      " key used for ZEINV_BTCFG
        currency             TYPE string,
        exch_rate            TYPE decfloat34,  " AccountingExchangeRate
        configs              TYPE tt_prc_cfg,  " all ZEINV_BTCFG rows for company / sales org / billing type
        conditions           TYPE tt_prc_cond,
      END OF ty_prc_doc,
      tt_prc_doc TYPE STANDARD TABLE OF ty_prc_doc WITH EMPTY KEY.

    METHODS get_routes
      RETURNING VALUE(rt_route) TYPE tt_route.

    METHODS get_config
      RETURNING VALUE(rs_config) TYPE ty_config.

    METHODS get_action
      IMPORTING io_request       TYPE REF TO if_web_http_request
      RETURNING VALUE(rv_action) TYPE string.

    METHODS inject_credentials
      IMPORTING iv_payload        TYPE string
                is_route          TYPE ty_route
                is_config         TYPE ty_config
      RETURNING VALUE(rv_payload) TYPE string.

    METHODS strip
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_text) TYPE string.

    METHODS json_str
      IMPORTING iv_text        TYPE string
      RETURNING VALUE(rv_json) TYPE string.

    METHODS send_json
      IMPORTING io_response TYPE REF TO if_web_http_response
                iv_code     TYPE i
                iv_reason   TYPE string
                iv_json     TYPE string.

    METHODS send_error
      IMPORTING io_response TYPE REF TO if_web_http_response
                iv_code     TYPE i
                iv_reason   TYPE string
                iv_message  TYPE string.

    METHODS close_client
      CHANGING co_client TYPE REF TO if_web_http_client.

    "! SaveEDocument / GetEDocuments - handled here, not forwarded to CPI
    METHODS handle_local
      IMPORTING iv_action   TYPE string
                io_request  TYPE REF TO if_web_http_request
                io_response TYPE REF TO if_web_http_response.

    "! Body {"DATA":{"BILLING_DOCUMENT":"90000095","IRN":"...",...}} (upper-case = field names of ZEINV_EDOC).
    "! Upsert; only non-initial values overwrite the stored row. Returns {"DATA":{stored row}}.
    METHODS save_edocument
      IMPORTING iv_json  TYPE string
      EXPORTING ev_json  TYPE string
                ev_error TYPE string
      RAISING   cx_transformation_error.

    "! Body {"DOCS":["90000095","90000096"]}. Returns {"ITEMS":[rows]}.
    METHODS get_edocuments
      IMPORTING iv_json        TYPE string
      RETURNING VALUE(rv_json) TYPE string
      RAISING   cx_transformation_error.

    "! Body {"DOCS":[{"BILLING_DOCUMENT":"90000095","CUSTOM_BILLING_TYPE":"ZBXF"}]}.
    "! Returns {"DOCS":[{BILLING_DOCUMENT, COMPANY_CODE, ..., CURRENCY, EXCH_RATE, CONFIGS:[...], CONDITIONS:[...]}]}.
    METHODS get_einv_pricing
      IMPORTING iv_json        TYPE string
      RETURNING VALUE(rv_json) TYPE string
      RAISING   cx_transformation_error.

    "! Body {"DOCS":["90000056"],"IDS":["Z006"],"LANGUAGE":"EN"} (IDS empty = all texts, LANGUAGE default EN).
    "! Returns {"value":[{"billingdocument","language","longtextid","longtext"}]} - same shape as ZCL_HTTP_CREATE_PR.
    METHODS get_billing_texts
      IMPORTING iv_json  TYPE string
      EXPORTING ev_json  TYPE string
                ev_error TYPE string
      RAISING   cx_transformation_error.

    "! One API call for up to 40 documents.
    METHODS fetch_texts
      IMPORTING it_docs  TYPE string_table
                it_ids   TYPE string_table
                iv_lang  TYPE string
                is_cfg   TYPE ty_config
      EXPORTING et_text  TYPE tt_text
                ev_error TYPE string.

ENDCLASS.



CLASS zcl_hs_generate_irn IMPLEMENTATION.


  METHOD if_http_service_extension~handle_request.
    DATA lo_client TYPE REF TO if_web_http_client.

    TRY.
        DATA(lv_method) = to_upper( request->get_method( ) ).

        " ---- GET / HEAD: health check, CSRF token fetch, list of actions ----
        IF lv_method = `GET` OR lv_method = `HEAD`.
          DATA(lt_all) = get_routes( ).
          DATA(lv_list) = ``.
          LOOP AT lt_all INTO DATA(ls_def).
            lv_list = lv_list && COND string( WHEN lv_list IS NOT INITIAL THEN `,` ) && json_str( ls_def-name ).
          ENDLOOP.
          lv_list = lv_list && `,"SaveEDocument","GetEDocuments","GetEInvPricing","GetBillingTexts"`.
          send_json( io_response = response
                     iv_code     = 200
                     iv_reason   = `OK`
                     iv_json     = |\{"usage":"POST ?action=<name>","actions":[{ lv_list }]\}| ).
          RETURN.
        ENDIF.

        IF lv_method <> `POST`.
          send_error( io_response = response iv_code = 405 iv_reason = `Method Not Allowed`
                      iv_message  = `Only GET (action list) and POST are supported` ).
          RETURN.
        ENDIF.

        " ---- 1. Which CPI endpoint? ----
        DATA(lv_action) = get_action( request ).

        " ---- Z table actions (no CPI call) ----
        IF lv_action = `SAVEEDOCUMENT` OR lv_action = `GETEDOCUMENTS` OR lv_action = `GETEINVPRICING`
           OR lv_action = `GETBILLINGTEXTS`.
          handle_local( iv_action = lv_action io_request = request io_response = response ).
          RETURN.
        ENDIF.

        DATA(lt_route)  = get_routes( ).
        DATA(ls_route)  = VALUE ty_route( lt_route[ action = lv_action ] OPTIONAL ).
        IF ls_route IS INITIAL.
          send_error( io_response = response iv_code = 400 iv_reason = `Bad Request`
                      iv_message  = |Unknown or missing action "{ lv_action }". Call GET on this service for the list.| ).
          RETURN.
        ENDIF.

        " ---- 2. Validate the payload ----
        DATA(lv_payload) = strip( request->get_text( ) ).
        DATA(lv_len)     = strlen( lv_payload ).
        IF lv_len < 2
           OR substring( val = lv_payload off = 0          len = 1 ) <> `{`
           OR substring( val = lv_payload off = lv_len - 1 len = 1 ) <> `}`.
          send_error( io_response = response iv_code = 400 iv_reason = `Bad Request`
                      iv_message  = `Body must be a JSON object` ).
          RETURN.
        ENDIF.

        IF find( val = lv_payload pcre = `(?i)"(client_?code|user_?code|password)"\s*:` ) >= 0.
          send_error( io_response = response iv_code = 400 iv_reason = `Bad Request`
                      iv_message  = `Do not send client_code / user_code / password - the server adds them` ).
          RETURN.
        ENDIF.

        " ---- 3. System specific CPI endpoint + credentials ----
        DATA(ls_config) = get_config( ).
        IF ls_config-cpi_base_url IS INITIAL.
          send_error( io_response = response iv_code = 500 iv_reason = `Internal Server Error`
                      iv_message  = |No CPI endpoint configured for system { sy-sysid }| ).
          RETURN.
        ENDIF.

        DATA(lv_outbound) = inject_credentials( iv_payload = lv_payload
                                                is_route   = ls_route
                                                is_config  = ls_config ).

        " ---- 4. Call CPI ----
        DATA(lo_dest) = cl_http_destination_provider=>create_by_url(
                          i_url = ls_config-cpi_base_url && ls_route-cpi_path ).
        lo_client = cl_web_http_client_manager=>create_by_http_destination( i_destination = lo_dest ).

        DATA(lo_request) = lo_client->get_http_request( ).
        lo_request->set_authorization_basic( i_username = ls_config-cpi_user
                                             i_password = ls_config-cpi_password ).
        lo_request->set_header_fields( VALUE #(
          ( name = `Content-Type` value = `application/json; charset=UTF-8` )
          ( name = `Accept`       value = `application/json` ) ) ).
        lo_request->set_text( lv_outbound ).

        DATA(lo_response) = lo_client->execute( i_method = if_web_http_client=>post ).
        DATA(ls_status)   = lo_response->get_status( ).
        DATA(lv_text)     = lo_response->get_text( ).
        close_client( CHANGING co_client = lo_client ).

        " ---- 5. Return the CPI response ----
        " A 401/403 from CPI is about OUR technical user, not the browser session.
        " Passing it through would make the Launchpad think the user's session expired.
        IF ls_status-code = 401 OR ls_status-code = 403.
          send_error( io_response = response iv_code = 502 iv_reason = `Bad Gateway`
                      iv_message  = |CPI rejected the technical user (HTTP { ls_status-code }). Check the CPI client id / secret.| ).
          RETURN.
        ENDIF.

        " Make sure the UI always gets JSON (CPI can answer with an HTML/plain error page)
        DATA(lv_trimmed) = strip( lv_text ).
        IF lv_trimmed IS INITIAL.
          lv_text = |\{"httpStatus":{ ls_status-code },"message":{ json_str( ls_status-reason ) }\}|.
        ELSE.
          DATA(lv_first) = substring( val = lv_trimmed off = 0 len = 1 ).
          IF lv_first <> `{` AND lv_first <> `[`.
            lv_text = |\{"httpStatus":{ ls_status-code },"message":{ json_str( lv_trimmed ) }\}|.
          ENDIF.
        ENDIF.

        send_json( io_response = response
                   iv_code     = ls_status-code
                   iv_reason   = ls_status-reason
                   iv_json     = lv_text ).

      CATCH cx_http_dest_provider_error INTO DATA(lx_dest).
        close_client( CHANGING co_client = lo_client ).
        send_error( io_response = response iv_code = 500 iv_reason = `Internal Server Error`
                    iv_message  = |Destination error: { lx_dest->get_text( ) }| ).

      CATCH cx_web_http_client_error INTO DATA(lx_http).
        close_client( CHANGING co_client = lo_client ).
        send_error( io_response = response iv_code = 502 iv_reason = `Bad Gateway`
                    iv_message  = |CPI call failed: { lx_http->get_text( ) }| ).

      CATCH cx_root INTO DATA(lx_root).
        close_client( CHANGING co_client = lo_client ).
        send_error( io_response = response iv_code = 500 iv_reason = `Internal Server Error`
                    iv_message  = lx_root->get_text( ) ).
    ENDTRY.
  ENDMETHOD.


  METHOD get_routes.
    " name = what the UI sends in ?action=  |  cpi_path = iFlow address on CPI
    " cred_style taken from the Postman collections (two key styles exist)
    DATA(lt_def) = VALUE tt_route_def(
      " ---------------- e-Invoice (IRN) ----------------
      ( name = `GenerateIRN`               cpi_path = `/http/GenerateIRN`                cred_style = c_cred_style-lower )
      ( name = `GenerateIRNForERPTypeBYD`  cpi_path = `/http/GenerateIRNForERPTypeBYD`   cred_style = c_cred_style-lower )
      ( name = `GenerateEwayBillByIRN`     cpi_path = `/http/GenerateEwayBillByIRN`      cred_style = c_cred_style-lower )
      ( name = `CancelIRN`                 cpi_path = `/http/CancelIRN`                  cred_style = c_cred_style-upper )
      ( name = `GetIRNDetails`             cpi_path = `/http/GetIRNDetails`              cred_style = c_cred_style-upper )
      ( name = `GetEwayBillDetailsByIRN`   cpi_path = `/http/GetEwayBillDetailsByIRN`    cred_style = c_cred_style-upper )
      ( name = `GetIRNDetailsByDocumentNo` cpi_path = `/http/GetIRNDetailsByDocumentNo`  cred_style = c_cred_style-upper )
      ( name = `CancelEwayBillByIRN`       cpi_path = `/http/CancelEwayBillByIRN`        cred_style = c_cred_style-upper )
      ( name = `CancelEwayBillAndIRN`      cpi_path = `/http/CancelEwayBillAndIRN`       cred_style = c_cred_style-upper )
      ( name = `GetDecryptedSignedQRCode`  cpi_path = `/http/GetDecryptedSignedQRCode`   cred_style = c_cred_style-upper )
      " ---------------- e-Way Bill (direct) ----------------
      ( name = `GenerateEwayBill`          cpi_path = `/http/generateewaybill`           cred_style = c_cred_style-upper )
      ( name = `UpdateVehicle`             cpi_path = `/http/updatevehicle`              cred_style = c_cred_style-upper )
      ( name = `CancelEwayBill`            cpi_path = `/http/cancelewaybill`             cred_style = c_cred_style-upper )
      ( name = `UpdateTransporterID`       cpi_path = `/http/updatetransportid`          cred_style = c_cred_style-upper )
      ( name = `ExtendEwayBillValidity`    cpi_path = `/http/extendewaybillvalidity`     cred_style = c_cred_style-upper )
      ( name = `GetTransporterDetails`     cpi_path = `/http/GetTransporterDetails`      cred_style = c_cred_style-upper )
      ( name = `GetHSNDetails`             cpi_path = `/http/GetHSNDetails`              cred_style = c_cred_style-upper )
      ( name = `GetGSTINDetails`           cpi_path = `/http/GetGSTINDetails`            cred_style = c_cred_style-upper ) ).

    rt_route = VALUE #( FOR ls_def IN lt_def
                        ( VALUE ty_route( BASE ls_def action = to_upper( ls_def-name ) ) ) ).
  ENDMETHOD.


  METHOD get_config.
    " TODO (security): these secrets were shared in plain text - rotate them, then move them
    "      into a Communication Arrangement / destination and use
    "      cl_http_destination_provider=>create_by_comm_arrangement( ) instead of create_by_url( ).
    " TODO: IEI and L2S currently point to the SAME CPI tenant and the GSP *demo* user.
    "      Put the production CPI host + production GSP user on the productive system.
    CASE sy-sysid.
      WHEN 'IEI'.
        rs_config = VALUE #(
          cpi_base_url    = `https://integration-suite-qrshjyyn.it-cpi049-rt.cfapps.eu10-003.hana.ondemand.com`
          cpi_user        = `sb-606b0c61-c35a-4e34-8ef5-8555152958d5!b728305|it-rt-integration-suite-qrshjyyn!b641068`
          cpi_password    = `8c0608b0-5eb8-4b21-94f1-8a9a37397af6$Z7hqI2iwGbd_Nxh3TQK99FC2-jS1FkuXswS-x0rZnBo=`
          gsp_client_code = `Lrfq5`
          gsp_user_code   = `PERFORMANCE_DEMO`
          gsp_password    = `SHIVAPHARMA@123`
          " TODO: communication user of THIS tenant (communication arrangement for SAP_COM_0120)
          api_base_url    = ``                                  " blank = derived from this system's URL
          api_user        = `DEV_EXT`
          api_password    = `6NyfN7+pHNaC&FvSGJ)S4n6Km+bTP}xBoaJ~>)eT` ).

      WHEN 'L2S'.
        rs_config = VALUE #(
          cpi_base_url    = `https://integration-suite-qrshjyyn.it-cpi049-rt.cfapps.eu10-003.hana.ondemand.com`
          cpi_user        = `sb-606b0c61-c35a-4e34-8ef5-8555152958d5!b728305|it-rt-integration-suite-qrshjyyn!b641068`
          cpi_password    = `8c0608b0-5eb8-4b21-94f1-8a9a37397af6$Z7hqI2iwGbd_Nxh3TQK99FC2-jS1FkuXswS-x0rZnBo=`
          gsp_client_code = `Lrfq5`
          gsp_user_code   = `PERFORMANCE_DEMO`
          gsp_password    = `SHIVAPHARMA@123`
          " TODO: communication user of THIS tenant (communication arrangement for SAP_COM_0120)
          api_base_url    = ``
          api_user        = `QAS_EXT`
          api_password    = `J@WbaD}%{nEE%Xr#pql5Xu6Qu5$X8]#hZou>lE7G` ).

      WHEN OTHERS.
        CLEAR rs_config. " -> 500 "No CPI endpoint configured"
    ENDCASE.
  ENDMETHOD.


  METHOD get_action.
    " 1) ?action=GenerateIRN
    rv_action = io_request->get_form_field( i_name = `action` ).

    " 2) header X-EInv-Action: GenerateIRN
    IF rv_action IS INITIAL.
      rv_action = io_request->get_header_field( i_name = `X-EInv-Action` ).
    ENDIF.

    " 3) path suffix: /sap/bc/http/sap/<service>/GenerateIRN
    IF rv_action IS INITIAL.
      DATA(lv_path) = io_request->get_header_field( i_name = `~path_info` ).
      SPLIT lv_path AT `/` INTO TABLE DATA(lt_segment).
      DELETE lt_segment WHERE table_line IS INITIAL.
      IF lt_segment IS NOT INITIAL.
        rv_action = lt_segment[ lines( lt_segment ) ].
      ENDIF.
    ENDIF.

    rv_action = to_upper( strip( rv_action ) ).
  ENDMETHOD.


  METHOD inject_credentials.
    " Caller already checked that iv_payload is "{ ... }" and holds no credential keys.
    DATA(lv_body)  = strip( iv_payload ).
    DATA(lv_inner) = strip( substring( val = lv_body off = 1 len = strlen( lv_body ) - 2 ) ).

    DATA(lv_creds) = COND string(
      WHEN is_route-cred_style = c_cred_style-lower
      THEN |"client_code":{ json_str( is_config-gsp_client_code ) },|
        && |"user_code":{ json_str( is_config-gsp_user_code ) },|
        && |"password":{ json_str( is_config-gsp_password ) }|
      " The Postman samples use upper-case keys here, but the GSP answered CancelIRN with
      " "Invalid Client code!" -> send both spellings; the GSP picks the one it knows, ignores the other.
      ELSE |"CLIENTCODE":{ json_str( is_config-gsp_client_code ) },|
        && |"USERCODE":{ json_str( is_config-gsp_user_code ) },|
        && |"PASSWORD":{ json_str( is_config-gsp_password ) },|
        && |"client_code":{ json_str( is_config-gsp_client_code ) },|
        && |"user_code":{ json_str( is_config-gsp_user_code ) },|
        && |"password":{ json_str( is_config-gsp_password ) }| ).

    rv_payload = COND #( WHEN lv_inner IS INITIAL
                         THEN |\{{ lv_creds }\}|
                         ELSE |\{{ lv_creds },{ lv_inner }\}| ).
  ENDMETHOD.


  METHOD strip.
    " remove leading/trailing blanks, tabs and line breaks (inner content untouched)
    rv_text = replace( val = iv_text pcre = `^\s+|\s+$` with = `` occ = 0 ).
  ENDMETHOD.


  METHOD json_str.
    rv_json = |"{ escape( val = iv_text format = cl_abap_format=>e_json_string ) }"|.
  ENDMETHOD.


  METHOD send_json.
    TRY.
        io_response->set_status( i_code = iv_code i_reason = iv_reason ).
        io_response->set_header_field( i_name = `Content-Type` i_value = `application/json; charset=UTF-8` ).
        io_response->set_header_field( i_name = `Cache-Control` i_value = `no-store` ).
        io_response->set_text( iv_json ).
      CATCH cx_root ##NO_HANDLER.
        " nothing more we can do - the response object itself failed
    ENDTRY.
  ENDMETHOD.


  METHOD send_error.
    send_json( io_response = io_response
               iv_code     = iv_code
               iv_reason   = iv_reason
               iv_json     = |\{"status":"error","httpStatus":{ iv_code },"message":{ json_str( iv_message ) }\}| ).
  ENDMETHOD.


  METHOD handle_local.
    TRY.
        DATA(lv_body) = strip( io_request->get_text( ) ).
        IF lv_body IS INITIAL.
          lv_body = `{}`.
        ENDIF.

        CASE iv_action.
          WHEN `SAVEEDOCUMENT`.
            save_edocument( EXPORTING iv_json  = lv_body
                            IMPORTING ev_json  = DATA(lv_json)
                                      ev_error = DATA(lv_error) ).
            IF lv_error IS NOT INITIAL.
              send_error( io_response = io_response iv_code = 400 iv_reason = `Bad Request` iv_message = lv_error ).
            ELSE.
              send_json( io_response = io_response iv_code = 200 iv_reason = `OK` iv_json = lv_json ).
            ENDIF.

          WHEN `GETEDOCUMENTS`.
            send_json( io_response = io_response iv_code = 200 iv_reason = `OK`
                       iv_json     = get_edocuments( lv_body ) ).

          WHEN `GETEINVPRICING`.
            send_json( io_response = io_response iv_code = 200 iv_reason = `OK`
                       iv_json     = get_einv_pricing( lv_body ) ).

          WHEN `GETBILLINGTEXTS`.
            get_billing_texts( EXPORTING iv_json  = lv_body
                               IMPORTING ev_json  = DATA(lv_txt_json)
                                         ev_error = DATA(lv_txt_error) ).
            IF lv_txt_error IS NOT INITIAL.
              send_error( io_response = io_response iv_code = 502 iv_reason = `Bad Gateway` iv_message = lv_txt_error ).
            ELSE.
              send_json( io_response = io_response iv_code = 200 iv_reason = `OK` iv_json = lv_txt_json ).
            ENDIF.
        ENDCASE.

      CATCH cx_transformation_error INTO DATA(lx_trans).
        send_error( io_response = io_response iv_code = 400 iv_reason = `Bad Request`
                    iv_message  = |Invalid JSON for { iv_action } (field names must be ZEINV_EDOC fields in upper case): { lx_trans->get_text( ) }| ).
      CATCH cx_root INTO DATA(lx_root).
        ROLLBACK WORK.
        send_error( io_response = io_response iv_code = 500 iv_reason = `Internal Server Error`
                    iv_message  = |{ iv_action }: { lx_root->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD save_edocument.
    DATA ls_in TYPE zeinv_edoc.
    CLEAR: ev_json, ev_error.

    " asJSON: {"DATA":{"BILLING_DOCUMENT":"...", ...}}
    CALL TRANSFORMATION id SOURCE XML iv_json RESULT data = ls_in.

    ls_in-billing_document = condense( ls_in-billing_document ).
    IF ls_in-billing_document IS INITIAL.
      ev_error = `DATA.BILLING_DOCUMENT is required`.
      RETURN.
    ENDIF.

    SELECT SINGLE * FROM zeinv_edoc
      WHERE billing_document = @ls_in-billing_document
      INTO @DATA(ls_db).
    DATA(lv_new) = xsdbool( sy-subrc <> 0 ).

    " merge: every non-initial incoming field overwrites the stored value
    DATA(lo_struct) = CAST cl_abap_structdescr( cl_abap_typedescr=>describe_by_data( ls_in ) ).
    LOOP AT lo_struct->components INTO DATA(ls_comp)
         WHERE name <> 'CLIENT'
           AND name <> 'CREATED_BY' AND name <> 'CREATED_AT'
           AND name <> 'CHANGED_BY' AND name <> 'CHANGED_AT'.
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE ls_in TO FIELD-SYMBOL(<lv_in>).
      ASSIGN COMPONENT ls_comp-name OF STRUCTURE ls_db TO FIELD-SYMBOL(<lv_db>).
      IF <lv_in> IS ASSIGNED AND <lv_db> IS ASSIGNED AND <lv_in> IS NOT INITIAL.
        <lv_db> = <lv_in>.
      ENDIF.
      UNASSIGN: <lv_in>, <lv_db>.
    ENDLOOP.

    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).
    DATA(lv_now)  = utclong_current( ).
    ls_db-billing_document = ls_in-billing_document.
    IF lv_new = abap_true.
      ls_db-created_by = lv_user.
      ls_db-created_at = lv_now.
    ENDIF.
    ls_db-changed_by = lv_user.
    ls_db-changed_at = lv_now.

    MODIFY zeinv_edoc FROM @ls_db.
    COMMIT WORK.

    DATA(lo_writer) = cl_sxml_string_writer=>create( type = if_sxml=>co_xt_json ).
    CALL TRANSFORMATION id SOURCE data = ls_db RESULT XML lo_writer.
    ev_json = cl_abap_conv_codepage=>create_in( )->convert( lo_writer->get_output( ) ).
  ENDMETHOD.


  METHOD get_edocuments.
    TYPES tt_doc_range TYPE RANGE OF zeinv_edoc-billing_document.
    DATA lt_docs TYPE string_table.
    DATA lt_rows TYPE STANDARD TABLE OF zeinv_edoc WITH EMPTY KEY.

    " asJSON: {"DOCS":["90000095","90000096"]}
    CALL TRANSFORMATION id SOURCE XML iv_json RESULT docs = lt_docs.

    DATA(lt_range) = VALUE tt_doc_range( FOR lv_doc IN lt_docs WHERE ( table_line IS NOT INITIAL )
                                         ( sign = 'I' option = 'EQ' low = condense( lv_doc ) ) ).
    " an empty range would select EVERYTHING - only read when documents were given
    IF lt_range IS NOT INITIAL.
      SELECT * FROM zeinv_edoc
        WHERE billing_document IN @lt_range
        INTO TABLE @lt_rows.
    ENDIF.

    DATA(lo_writer) = cl_sxml_string_writer=>create( type = if_sxml=>co_xt_json ).
    CALL TRANSFORMATION id SOURCE items = lt_rows RESULT XML lo_writer.
    rv_json = cl_abap_conv_codepage=>create_in( )->convert( lo_writer->get_output( ) ).
  ENDMETHOD.


  METHOD get_einv_pricing.
    DATA lt_in  TYPE tt_prc_in.
    DATA lt_out TYPE tt_prc_doc.
    DATA lv_doc TYPE I_BillingDocument-BillingDocument.

    " asJSON: {"DOCS":[{"BILLING_DOCUMENT":"90000095","CUSTOM_BILLING_TYPE":"ZBXF"}]}
    CALL TRANSFORMATION id SOURCE XML iv_json RESULT docs = lt_in.

    LOOP AT lt_in INTO DATA(ls_in).
      DATA(ls_doc) = VALUE ty_prc_doc( billing_document = condense( ls_in-billing_document ) ).
      lv_doc = ls_doc-billing_document.
      lv_doc = |{ lv_doc ALPHA = IN }|.                   " 90000095 -> 0090000095

      " ---- header
      SELECT SINGLE CompanyCode, SalesOrganization, DistributionChannel, BillingDocumentType,
                    TransactionCurrency, AccountingExchangeRate
        FROM I_BillingDocument
        WHERE BillingDocument = @lv_doc
        INTO @DATA(ls_bd).
      IF sy-subrc <> 0.
        ls_doc-message = |Billing document { ls_doc-billing_document } not found|.
        APPEND ls_doc TO lt_out.
        CONTINUE.
      ENDIF.

      ls_doc-found                = abap_true.
      ls_doc-company_code         = ls_bd-CompanyCode.
      ls_doc-sales_org            = ls_bd-SalesOrganization.
      ls_doc-distribution_channel = ls_bd-DistributionChannel.
      ls_doc-billing_type         = ls_bd-BillingDocumentType.
      ls_doc-currency             = ls_bd-TransactionCurrency.
      ls_doc-exch_rate            = ls_bd-AccountingExchangeRate.
      ls_doc-custom_billing_type  = to_upper( condense( ls_in-custom_billing_type ) ).
      IF ls_doc-custom_billing_type IS INITIAL.
        ls_doc-custom_billing_type = ls_bd-BillingDocumentType.
      ENDIF.

      " ---- billing type configuration: every row for company code / sales org / billing type
      "      (the UI picks the row by distribution channel, supply type, triangular deal)
      SELECT company_code, sales_org, billing_type, distribution_channel, condition_type,
             discount_condition_type, other_condition_type, document_type, category,
             export_category, triangular_deal, cancellation_flag, foc_billing_type_flag
        FROM zeinv_btcfg
        WHERE company_code = @ls_bd-CompanyCode
          AND sales_org    = @ls_bd-SalesOrganization
          AND billing_type = @ls_doc-custom_billing_type
        INTO CORRESPONDING FIELDS OF TABLE @ls_doc-configs.

      " ---- pricing conditions of all items (inactive conditions are skipped)
      SELECT BillingDocumentItem, ConditionType, ConditionRateValue, ConditionAmount,
             ConditionIsForStatistics, ConditionInactiveReason
        FROM I_BillingDocItemPrcgElmntBasic
        WHERE BillingDocument = @lv_doc
        INTO TABLE @DATA(lt_el).

      LOOP AT lt_el INTO DATA(ls_el) WHERE ConditionInactiveReason IS INITIAL.
        DATA(lv_item) = |{ ls_el-BillingDocumentItem ALPHA = OUT }|.
        DATA(lv_type) = CONV string( ls_el-ConditionType ).
        ASSIGN ls_doc-conditions[ item = lv_item cond_type = lv_type ] TO FIELD-SYMBOL(<ls_cond>).
        IF sy-subrc <> 0.
          APPEND VALUE #( item = lv_item cond_type = lv_type ) TO ls_doc-conditions ASSIGNING <ls_cond>.
        ENDIF.
        <ls_cond>-amount = <ls_cond>-amount + ls_el-ConditionAmount.
        IF <ls_cond>-rate IS INITIAL.
          <ls_cond>-rate = ls_el-ConditionRateValue.
        ENDIF.
        IF ls_el-ConditionIsForStatistics = abap_true.
          <ls_cond>-statistical = abap_true.
        ENDIF.
        UNASSIGN <ls_cond>.
      ENDLOOP.

      IF ls_doc-configs IS INITIAL.
        ls_doc-message = |No billing type configuration for { ls_doc-company_code } / { ls_doc-sales_org } / { ls_doc-custom_billing_type }|.
      ENDIF.
      APPEND ls_doc TO lt_out.
      CLEAR: ls_bd, lt_el.
    ENDLOOP.

    DATA(lo_writer) = cl_sxml_string_writer=>create( type = if_sxml=>co_xt_json ).
    CALL TRANSFORMATION id SOURCE docs = lt_out RESULT XML lo_writer.
    rv_json = cl_abap_conv_codepage=>create_in( )->convert( lo_writer->get_output( ) ).
  ENDMETHOD.


  METHOD get_billing_texts.
    CONSTANTS lc_chunk TYPE i VALUE 40.
    DATA lt_docs  TYPE string_table.
    DATA lt_ids   TYPE string_table.
    DATA lt_chunk TYPE string_table.
    DATA lv_doc10 TYPE c LENGTH 10.
    DATA ls_out   TYPE ty_text_resp.
    DATA lv_lang  TYPE string.

    CLEAR: ev_json, ev_error.

    " asJSON: {"DOCS":["90000056"],"IDS":["Z006"],"LANGUAGE":"EN"}
    CALL TRANSFORMATION id SOURCE XML iv_json RESULT docs = lt_docs ids = lt_ids language = lv_lang.

    lv_lang = COND #( WHEN lv_lang IS INITIAL THEN `EN` ELSE to_upper( condense( lv_lang ) ) ).

    " billing document numbers in internal format (10 digits), no duplicates
    LOOP AT lt_docs ASSIGNING FIELD-SYMBOL(<lv_doc>).
      lv_doc10 = condense( <lv_doc> ).
      <lv_doc> = |{ lv_doc10 ALPHA = IN }|.
    ENDLOOP.
    DELETE lt_docs WHERE table_line IS INITIAL.
    SORT lt_docs.
    DELETE ADJACENT DUPLICATES FROM lt_docs.
    LOOP AT lt_ids ASSIGNING FIELD-SYMBOL(<lv_id>).
      <lv_id> = to_upper( condense( <lv_id> ) ).
    ENDLOOP.
    DELETE lt_ids WHERE table_line IS INITIAL.

    IF lt_docs IS INITIAL.
      ev_error = `DOCS (billing documents) is required`.
      RETURN.
    ENDIF.

    DATA(ls_cfg) = get_config( ).
    IF ls_cfg-api_user IS INITIAL.
      ev_error = |No communication user for the billing document API configured for system { sy-sysid }|.
      RETURN.
    ENDIF.

    DATA(lv_total) = lines( lt_docs ).
    LOOP AT lt_docs INTO DATA(lv_d).
      DATA(lv_idx) = sy-tabix.
      APPEND lv_d TO lt_chunk.
      IF lines( lt_chunk ) = lc_chunk OR lv_idx = lv_total.
        fetch_texts( EXPORTING it_docs  = lt_chunk
                               it_ids   = lt_ids
                               iv_lang  = lv_lang
                               is_cfg   = ls_cfg
                     IMPORTING et_text  = DATA(lt_text)
                               ev_error = ev_error ).
        IF ev_error IS NOT INITIAL.
          RETURN.
        ENDIF.
        APPEND LINES OF lt_text TO ls_out-value.
        CLEAR: lt_chunk, lt_text.
      ENDIF.
    ENDLOOP.

    ev_json = /ui2/cl_json=>serialize( data        = ls_out
                                       pretty_name = /ui2/cl_json=>pretty_mode-low_case ).
  ENDMETHOD.


  METHOD fetch_texts.
    DATA ls_resp   TYPE ty_text_resp.
    DATA lo_client TYPE REF TO if_web_http_client.

    CLEAR: et_text, ev_error.

    " ---- $filter: (doc or doc ...) and Language and (id or id ...)
    DATA(lv_docs) = ``.
    LOOP AT it_docs INTO DATA(lv_doc).
      lv_docs = lv_docs && COND string( WHEN lv_docs IS NOT INITIAL THEN ` or ` ) && |BillingDocument eq '{ lv_doc }'|.
    ENDLOOP.
    DATA(lv_filter) = |({ lv_docs }) and Language eq '{ iv_lang }'|.
    IF it_ids IS NOT INITIAL.
      DATA(lv_ids) = ``.
      LOOP AT it_ids INTO DATA(lv_id).
        lv_ids = lv_ids && COND string( WHEN lv_ids IS NOT INITIAL THEN ` or ` ) && |LongTextID eq '{ lv_id }'|.
      ENDLOOP.
      lv_filter = |{ lv_filter } and ({ lv_ids })|.
    ENDIF.

    " ---- API host: configured, or this tenant's host with "-api" (my442473.s4hana... -> my442473-api.s4hana...)
    DATA(lv_base) = is_cfg-api_base_url.
    IF lv_base IS INITIAL.
      TRY.
          DATA(lv_host) = cl_abap_context_info=>get_system_url( ).
        CATCH cx_abap_context_info_error INTO DATA(lx_ctx).
          ev_error = |System URL could not be determined: { lx_ctx->get_text( ) }|.
          RETURN.
      ENDTRY.
      lv_host = replace( val = lv_host pcre = `^https?://` with = `` ).
      IF find( val = lv_host sub = `-api.` ) < 0.
        lv_host = replace( val = lv_host sub = `.` with = `-api.` ).   " first dot only
      ENDIF.
      lv_base = |https://{ lv_host }|.
    ENDIF.

    DATA(lv_url) = lv_base && `/sap/opu/odata4/sap/api_billingdocument/srvd_a2x/sap/billingdocument/0001/`
                   && |BillingDocumentText?$top=5000&$filter={ cl_web_http_utility=>escape_url( lv_filter ) }|.

    TRY.
        DATA(lo_dest) = cl_http_destination_provider=>create_by_url( i_url = lv_url ).
        lo_client = cl_web_http_client_manager=>create_by_http_destination( i_destination = lo_dest ).
        DATA(lo_req) = lo_client->get_http_request( ).
        lo_req->set_authorization_basic( i_username = is_cfg-api_user
                                         i_password = is_cfg-api_password ).
        lo_req->set_header_field( i_name = `Accept` i_value = `application/json` ).

        DATA(lo_resp) = lo_client->execute( if_web_http_client=>get ).
        DATA(lv_code) = lo_resp->get_status( )-code.
        DATA(lv_json) = lo_resp->get_text( ).
        close_client( CHANGING co_client = lo_client ).

      CATCH cx_http_dest_provider_error cx_web_http_client_error INTO DATA(lx_http).
        close_client( CHANGING co_client = lo_client ).
        ev_error = |Billing document API call failed: { lx_http->get_text( ) }|.
        RETURN.
    ENDTRY.

    IF lv_json CS `<html`.
      ev_error = `Billing document API: login page returned - check the -api host and the communication user`.
      RETURN.
    ENDIF.
    IF lv_code <> 200.
      ev_error = |Billing document API error { lv_code }: { substring( val = lv_json len = nmin( val1 = strlen( lv_json ) val2 = 500 ) ) }|.
      RETURN.
    ENDIF.

    /ui2/cl_json=>deserialize( EXPORTING json = lv_json
                               CHANGING  data = ls_resp ).

    " clean the text: line breaks -> blanks, condensed
    LOOP AT ls_resp-value INTO DATA(ls_text).
      ls_text-longtext = replace( val = ls_text-longtext pcre = `[\r\n]+` with = ` ` occ = 0 ).
      ls_text-longtext = condense( ls_text-longtext ).
      APPEND ls_text TO et_text.
    ENDLOOP.
  ENDMETHOD.


  METHOD close_client.
    IF co_client IS BOUND.
      TRY.
          co_client->close( ).
        CATCH cx_web_http_client_error ##NO_HANDLER.
      ENDTRY.
      CLEAR co_client.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

