INTERFACE zabaputil_if_bus_pm_order
  PUBLIC.

    TYPES:
      "! The header of a maintenance or service order: fields of BAPI_ALM_ORDER_HEADER_E
      BEGIN OF ty_s_order_header,
        orderid     TYPE c LENGTH 12,
        order_type  TYPE c LENGTH 4,
        planplant   TYPE c LENGTH 4,
        bus_area    TYPE c LENGTH 4,
        mn_wk_ctr   TYPE c LENGTH 8,
        plant       TYPE c LENGTH 4,
        mn_wkctr_id TYPE n LENGTH 8,
        pmacttype   TYPE c LENGTH 3,
        plangroup   TYPE c LENGTH 3,
        systcond    TYPE c LENGTH 1,
        funct_loc   TYPE c LENGTH 40,
        equipment   TYPE c LENGTH 18,
        serialno    TYPE c LENGTH 18,
        material    TYPE c LENGTH 18,
        assembly    TYPE c LENGTH 18,
        maintplant  TYPE c LENGTH 4,
        maintloc    TYPE c LENGTH 10,
        maintroom   TYPE c LENGTH 8,
        plsectn     TYPE c LENGTH 3,
        priotype    TYPE c LENGTH 2,
        priority    TYPE c LENGTH 1,
        start_date  TYPE d,
        finish_date TYPE d,
        basicstart  TYPE t,
        basic_fin   TYPE t,
        short_text  TYPE c LENGTH 40,
        notif_no    TYPE c LENGTH 12,
        entered_by  TYPE c LENGTH 12,
        enter_date  TYPE d,
        changed_by  TYPE c LENGTH 12,
        change_date TYPE d,
        sys_status  TYPE c LENGTH 40,
        userstatus  TYPE c LENGTH 40,
        object_no   TYPE c LENGTH 22,
        routing_no  TYPE n LENGTH 10,
        reserv_no   TYPE n LENGTH 10,
        currency    TYPE c LENGTH 5,
        co_area     TYPE c LENGTH 4,
        comp_code   TYPE c LENGTH 4,
        profit_ctr  TYPE c LENGTH 10,
        respcctr    TYPE c LENGTH 10,
        sales_ord   TYPE c LENGTH 10,
        s_ord_item  TYPE n LENGTH 6,
        revision    TYPE c LENGTH 8,
      END OF ty_s_order_header.

    TYPES:
      "! An operation of a maintenance or service order: fields of BAPI_ALM_ORDER_OPERATION_E
      BEGIN OF ty_s_order_operation,
        routing_no            TYPE n LENGTH 10,
        counter               TYPE n LENGTH 8,
        activity              TYPE c LENGTH 4,
        sub_activity          TYPE c LENGTH 4,
        control_key           TYPE c LENGTH 4,
        work_cntr             TYPE c LENGTH 8,
        plant                 TYPE c LENGTH 4,
        standard_text_key     TYPE c LENGTH 7,
        description           TYPE c LENGTH 40,
        vendor_no             TYPE c LENGTH 10,
        quantity              TYPE p LENGTH 13 DECIMALS 3,
        base_uom              TYPE c LENGTH 3,
        pers_no               TYPE n LENGTH 8,
        work_activity         TYPE p LENGTH 7 DECIMALS 1,
        un_work               TYPE c LENGTH 3,
        number_of_capacities  TYPE i,
        duration_normal       TYPE p LENGTH 5 DECIMALS 1,
        duration_normal_unit  TYPE c LENGTH 3,
        acttype               TYPE c LENGTH 6,
        calc_key              TYPE c LENGTH 1,
        earl_sched_start_date TYPE d,
        earl_sched_start_time TYPE t,
        earl_sched_fin_date   TYPE d,
        earl_sched_fin_time   TYPE t,
        late_sched_start_date TYPE d,
        late_sched_start_time TYPE t,
        late_sched_fin_date   TYPE d,
        late_sched_fin_time   TYPE t,
        equipment             TYPE c LENGTH 18,
        funct_loc             TYPE c LENGTH 40,
        assembly              TYPE c LENGTH 18,
        system_status_text    TYPE c LENGTH 40,
        complete              TYPE c LENGTH 1,
      END OF ty_s_order_operation.
    "! Operations of a maintenance or service order
    TYPES ty_t_order_operation TYPE STANDARD TABLE OF ty_s_order_operation WITH EMPTY KEY.

    TYPES:
      "! A component of a maintenance or service order: fields of BAPI_ALM_ORDER_COMPONENT_E
      BEGIN OF ty_s_order_component,
        reserv_no                 TYPE n LENGTH 10,
        res_item                  TYPE n LENGTH 4,
        res_type                  TYPE c LENGTH 1,
        material                  TYPE c LENGTH 18,
        material_long             TYPE c LENGTH 40,
        plant                     TYPE c LENGTH 4,
        stge_loc                  TYPE c LENGTH 4,
        batch                     TYPE c LENGTH 10,
        item_cat                  TYPE c LENGTH 1,
        item_number               TYPE c LENGTH 4,
        activity                  TYPE c LENGTH 4,
        requirement_quantity      TYPE p LENGTH 13 DECIMALS 3,
        requirement_quantity_unit TYPE c LENGTH 3,
        matl_desc                 TYPE c LENGTH 40,
        req_date                  TYPE d,
        req_time                  TYPE t,
        withd_quan                TYPE p LENGTH 13 DECIMALS 3,
        move_type                 TYPE c LENGTH 3,
        special_stock             TYPE c LENGTH 1,
        delete_ind                TYPE c LENGTH 1,
        withdrawn                 TYPE c LENGTH 1,
        backflush                 TYPE c LENGTH 1,
        preq_no                   TYPE c LENGTH 10,
        preq_item                 TYPE n LENGTH 5,
        gl_account                TYPE c LENGTH 10,
        unload_pt                 TYPE c LENGTH 25,
        gr_rcpt                   TYPE c LENGTH 12,
        pur_group                 TYPE c LENGTH 3,
        vendor_no                 TYPE c LENGTH 10,
        routing_no                TYPE n LENGTH 10,
        counter                   TYPE n LENGTH 8,
      END OF ty_s_order_component.
    "! Components of a maintenance or service order
    TYPES ty_t_order_component TYPE STANDARD TABLE OF ty_s_order_component WITH EMPTY KEY.

    TYPES:
      "! The number an order was saved with: fields of BAPI_ALM_NUMBERS
      BEGIN OF ty_s_order_number,
        aufnr_new TYPE c LENGTH 12,
        aufnr_in  TYPE c LENGTH 12,
      END OF ty_s_order_number.
    "! The numbers the orders were saved with
    TYPES ty_t_order_number TYPE STANDARD TABLE OF ty_s_order_number WITH EMPTY KEY.

    TYPES:
      "! The header of an order: fields of AUFK
      BEGIN OF ty_s_aufk,
        aufnr     TYPE c LENGTH 12,
        auart     TYPE c LENGTH 4,
        autyp     TYPE n LENGTH 2,
        refnr     TYPE c LENGTH 12,
        ernam     TYPE c LENGTH 12,
        erdat     TYPE d,
        aenam     TYPE c LENGTH 12,
        aedat     TYPE d,
        ktext     TYPE c LENGTH 40,
        ltext     TYPE c LENGTH 1,
        bukrs     TYPE c LENGTH 4,
        werks     TYPE c LENGTH 4,
        gsber     TYPE c LENGTH 4,
        kokrs     TYPE c LENGTH 4,
        kostv     TYPE c LENGTH 10,
        stort     TYPE c LENGTH 10,
        sowrk     TYPE c LENGTH 4,
        astkz     TYPE c LENGTH 1,
        waers     TYPE c LENGTH 5,
        astnr     TYPE n LENGTH 2,
        stdat     TYPE d,
        estnr     TYPE n LENGTH 2,
        phas0     TYPE c LENGTH 1,
        phas1     TYPE c LENGTH 1,
        phas2     TYPE c LENGTH 1,
        phas3     TYPE c LENGTH 1,
        pdat1     TYPE d,
        pdat2     TYPE d,
        pdat3     TYPE d,
        idat1     TYPE d,
        idat2     TYPE d,
        idat3     TYPE d,
        objnr     TYPE c LENGTH 22,
        prctr     TYPE c LENGTH 10,
        pspel     TYPE n LENGTH 8,
        kostl     TYPE c LENGTH 10,
        loekz     TYPE c LENGTH 1,
        zschl     TYPE c LENGTH 6,
        func_area TYPE c LENGTH 16,
        scope     TYPE c LENGTH 2,
        vaplz     TYPE c LENGTH 8,
        wawrk     TYPE c LENGTH 4,
        kdauf     TYPE c LENGTH 10,
        kdpos     TYPE n LENGTH 6,
      END OF ty_s_aufk.
    "! Headers of orders
    TYPES ty_t_aufk TYPE STANDARD TABLE OF ty_s_aufk WITH EMPTY KEY.

    "! Reads a maintenance or service order with its operations and components (BAPI_ALM_ORDER_GET_DETAIL)
    "! @parameter es_header | the header
    "! @parameter et_operations | the operations
    "! @parameter et_components | the components
    METHODS read
      IMPORTING
        iv_aufnr      TYPE clike
      EXPORTING
        es_header     TYPE ty_s_order_header
        et_operations TYPE ty_t_order_operation
        et_components TYPE ty_t_order_component
        ev_is_error   TYPE abap_bool
        et_bapiret    TYPE bapirettab.
    "! Creates and changes maintenance and service orders (BAPI_ALM_ORDER_MAINTAIN): it_methods names,
    "! row by row, the object (HEADER, OPERATION, COMPONENT), the method (CREATE, CHANGE, RELEASE, TECHNICALCOMPLETE)
    "! and the key of the row it applies to, and ends with the method SAVE. A new order has a temporary
    "! number (%00000000001), et_numbers returns the one it was saved with.
    "! @parameter it_methods | rows with fields named like those of BAPI_ALM_ORDER_METHOD
    "! @parameter it_header | rows with fields named like those of BAPI_ALM_ORDER_HEADERS_I
    "! @parameter it_header_up | rows with fields named like those of BAPI_ALM_ORDER_HEADERS_UP
    "! @parameter it_operation | rows with fields named like those of BAPI_ALM_ORDER_OPERATION
    "! @parameter it_operation_up | rows with fields named like those of BAPI_ALM_ORDER_OPERATION_UP
    "! @parameter it_component | rows with fields named like those of BAPI_ALM_ORDER_COMPONENT
    "! @parameter it_component_up | rows with fields named like those of BAPI_ALM_ORDER_COMPONENT_UP
    "! @parameter et_numbers | the temporary number and the number the order was saved with
    METHODS maintain
      IMPORTING
        it_methods      TYPE STANDARD TABLE
        it_header       TYPE STANDARD TABLE OPTIONAL
        it_header_up    TYPE STANDARD TABLE OPTIONAL
        it_operation    TYPE STANDARD TABLE OPTIONAL
        it_operation_up TYPE STANDARD TABLE OPTIONAL
        it_component    TYPE STANDARD TABLE OPTIONAL
        it_component_up TYPE STANDARD TABLE OPTIONAL
        iv_commit       TYPE abap_bool DEFAULT abap_false
      EXPORTING
        et_numbers      TYPE ty_t_order_number
        ev_is_error     TYPE abap_bool
        et_bapiret      TYPE bapirettab.

    "! Reads order headers - AUTYP 30 is a maintenance or service order (AUFK) by ranges - an empty range does not restrict its field
    "! @parameter it_selopt   | ranges for any other field of AUFK, by field name
    "! @parameter iv_max_rows | at most that many rows - 0: all, then a range is required
    "! @parameter et_aufk | the headers
    METHODS read_list
      IMPORTING
        it_aufnr     TYPE STANDARD TABLE OPTIONAL
        it_auart     TYPE STANDARD TABLE OPTIONAL
        it_autyp     TYPE STANDARD TABLE OPTIONAL
        it_werks     TYPE STANDARD TABLE OPTIONAL
        it_erdat     TYPE STANDARD TABLE OPTIONAL
        it_selopt    TYPE zabaputil_cl_util_util_context=>ty_t_filter_multi OPTIONAL
        iv_max_rows  TYPE i DEFAULT 0
      EXPORTING
        et_aufk      TYPE ty_t_aufk
        ev_is_error  TYPE abap_bool
        et_bapiret   TYPE bapirettab.

ENDINTERFACE.
