"! <p class="shorttext synchronized" lang="en">Equipment - the technical objects of the system</p>
"!
"! Reads technical objects through business-api:
"! <ul>
"! <li>the structure: the functional locations of the plant
"! (zabaputil_if_bus_pm_funcloc=>read_list, IFLOT, and read for the text
"! and the superior location), its equipments (zabaputil_if_bus_pm_equi=>
"! read_list by the plant of EQUI, and read for the text, the location and
"! the superior equipment) and the open notifications
"! (zabaputil_if_bus_pm_notif=>read_list without completion date, and read
"! for the object and the priority)</li>
"! <li>one equipment: read, its measuring points
"! (zabaputil_if_bus_pm_measure=>read_points_list by its object number IE
"! and the equipment) with their last reading (read_last), and its
"! notifications of the last year</li>
"! <li>the readings of a point (read_documents_list, IMRG)</li>
"! </ul>
"! An equipment is selected by the plant of EQUI; the maintenance plant
"! is in ILOA, which business-api does not read yet. Without
"! a system (source=demo, and the unit tests) the same calls are answered
"! by the mock of business-api: plant 1000 with eight functional locations
"! and eight equipments.
CLASS zcerp_cl_pm_equi_source_live DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zcerp_if_pm_equi_source.

    "! At most that many objects and notifications are read
    CONSTANTS c_max_rows TYPE i VALUE 500.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.


CLASS zcerp_cl_pm_equi_source_live IMPLEMENTATION.

  METHOD zcerp_if_pm_equi_source~structure_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: objects, messages.

    IF plant IS INITIAL.
      INSERT `Please enter a plant.` INTO TABLE messages.
      RETURN.
    ENDIF.
    DATA(lt_plant) = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = to_upper( plant ) ) ).

    DATA(lo_funcloc) = zabaputil_cl_bus_factory=>pm_funcloc( ).
    lo_funcloc->read_list( EXPORTING it_iwerk    = lt_plant
                                     iv_max_rows = c_max_rows
                           IMPORTING et_iflot    = DATA(lt_iflot)
                                     ev_is_error = lv_error
                                     et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    LOOP AT lt_iflot INTO DATA(ls_iflot) WHERE lvorm IS INITIAL.
      lo_funcloc->read( EXPORTING iv_tplnr   = ls_iflot-tplnr
                        IMPORTING es_general = DATA(ls_floc) ).
      INSERT VALUE #( key    = ls_iflot-tplnr
                      kind   = zcerp_if_pm_equi_source=>c_kind-funct_loc
                      parent = ls_iflot-tplma
                      text   = ls_floc-descript
                      type   = ls_iflot-tplkz ) INTO TABLE objects.
    ENDLOOP.

    DATA(lo_equi) = zabaputil_cl_bus_factory=>pm_equi( ).
    lo_equi->read_list( EXPORTING it_selopt   = VALUE #( ( name    = `WERK`
                                                           t_range = lt_plant ) )
                                  iv_max_rows = c_max_rows
                        IMPORTING et_equi     = DATA(lt_equi)
                                  ev_is_error = lv_error
                                  et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      CLEAR objects.
      RETURN.
    ENDIF.
    LOOP AT lt_equi INTO DATA(ls_equi) WHERE lvorm IS INITIAL.
      lo_equi->read( EXPORTING iv_equnr    = ls_equi-equnr
                     IMPORTING es_general  = DATA(ls_general)
                               es_specific = DATA(ls_specific) ).
      INSERT VALUE #( key    = zabaputil_cl_util_util_context=>conv_alpha_out( ls_equi-equnr )
                      kind   = zcerp_if_pm_equi_source=>c_kind-equipment
                      parent = COND #( WHEN ls_specific-read_supeq IS NOT INITIAL
                                       THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_specific-read_supeq )
                                       ELSE ls_specific-read_floc )
                      text   = ls_general-descript
                      type   = ls_equi-eqart ) INTO TABLE objects.
    ENDLOOP.

    " the open notifications: no completion date
    DATA(lo_notif) = zabaputil_cl_bus_factory=>pm_notif( ).
    lo_notif->read_list( EXPORTING it_selopt   = VALUE #( ( name    = `QMDAB`
                                                            t_range = VALUE #( ( sign = `I` option = `EQ` low = `00000000` ) ) ) )
                                   iv_max_rows = c_max_rows
                         IMPORTING et_qmel     = DATA(lt_qmel) ).
    LOOP AT lt_qmel INTO DATA(ls_qmel).
      lo_notif->read( EXPORTING iv_qmnum    = ls_qmel-qmnum
                      IMPORTING es_header   = DATA(ls_header)
                                ev_is_error = lv_error ).
      IF lv_error = abap_true OR ls_header-sys_status CS `NOCO`.
        CONTINUE.
      ENDIF.
      DATA(lv_key) = COND string( WHEN ls_header-equipment IS NOT INITIAL
                                  THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_header-equipment )
                                  ELSE ls_header-funct_loc ).
      READ TABLE objects ASSIGNING FIELD-SYMBOL(<ls_object>) WITH KEY key = lv_key.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      <ls_object>-open_notifs = <ls_object>-open_notifs + 1.
      IF <ls_object>-priority IS INITIAL OR ( ls_header-priority IS NOT INITIAL AND ls_header-priority < <ls_object>-priority ).
        <ls_object>-priority = ls_header-priority.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD zcerp_if_pm_equi_source~equipment_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: header, points, notifs, messages.

    DATA(lv_equnr) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = to_upper( equipment )
                                                                    iv_length = 18 ).
    zabaputil_cl_bus_factory=>pm_equi( )->read( EXPORTING iv_equnr    = lv_equnr
                                                IMPORTING es_general  = DATA(ls_general)
                                                          es_specific = DATA(ls_specific)
                                                          ev_is_error = lv_error
                                                          et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    header = VALUE #( equipment    = zabaputil_cl_util_util_context=>conv_alpha_out( lv_equnr )
                      text         = ls_general-descript
                      type         = ls_general-objecttype
                      manufacturer = ls_general-manfacture
                      model        = ls_general-manmodel
                      serial       = ls_general-manserno
                      built        = COND #( WHEN ls_general-constyear IS NOT INITIAL
                                             THEN COND #( WHEN ls_general-constmonth IS NOT INITIAL
                                                          THEN |{ ls_general-constmonth }/{ ls_general-constyear }|
                                                          ELSE ls_general-constyear ) )
                      funct_loc    = ls_specific-read_floc
                      superior     = COND #( WHEN ls_specific-read_supeq IS NOT INITIAL
                                             THEN zabaputil_cl_util_util_context=>conv_alpha_out( ls_specific-read_supeq ) )
                      plant        = ls_general-maintplant
                      abc          = ls_general-abcindic
                      acquired_on  = ls_general-acqdate
                      value        = ls_general-acquisval
                      currency     = ls_general-currency
                      weight       = ls_general-obj_weight
                      weight_unit  = ls_general-unit_of_wt ).

    " the measuring points of the equipment and their last reading
    DATA(lo_measure) = zabaputil_cl_bus_factory=>pm_measure( ).
    lo_measure->read_points_list( EXPORTING it_mpobj = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = |IE{ lv_equnr }| ) )
                                  IMPORTING et_imptt = DATA(lt_point) ).
    LOOP AT lt_point INTO DATA(ls_point) WHERE inact IS INITIAL AND lvorm IS INITIAL.
      DATA(ls_out) = VALUE zcerp_if_pm_equi_source=>ty_s_point( point      = zabaputil_cl_util_util_context=>conv_alpha_out( ls_point-point )
                                                                text       = ls_point-pttxt
                                                                unit       = ls_point-mrngu
                                                                is_counter = ls_point-indct
                                                                has_min    = ls_point-mrmini
                                                                has_max    = ls_point-mrmaxi ).
      ls_out-min    = ls_point-mrmin.
      ls_out-max    = ls_point-mrmax.
      ls_out-target = ls_point-desir.
      lo_measure->read_last( EXPORTING iv_point    = ls_point-point
                             IMPORTING es_imrg     = DATA(ls_last)
                                       ev_is_error = lv_error ).
      IF lv_error = abap_false.
        ls_out-last_date  = ls_last-idate.
        ls_out-last_value = COND #( WHEN ls_point-indct = abap_true THEN ls_last-cntrr ELSE ls_last-recdv ).
      ENDIF.
      INSERT ls_out INTO TABLE points.
    ENDLOOP.

    " the notifications of the last year that concern the equipment
    DATA(lo_notif) = zabaputil_cl_bus_factory=>pm_notif( ).
    lo_notif->read_list( EXPORTING it_qmdat    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `GE` low = CONV d( zabaputil_cl_util_util_context=>time_get_user_now( )-date - 365 ) ) )
                                   iv_max_rows = c_max_rows
                         IMPORTING et_qmel     = DATA(lt_qmel) ).
    LOOP AT lt_qmel INTO DATA(ls_qmel).
      lo_notif->read( EXPORTING iv_qmnum    = ls_qmel-qmnum
                      IMPORTING es_header   = DATA(ls_notif)
                                et_item     = DATA(lt_item)
                                ev_is_error = lv_error ).
      IF lv_error = abap_true OR ls_notif-equipment <> lv_equnr.
        CONTINUE.
      ENDIF.
      DATA(ls_item) = VALUE #( lt_item[ 1 ] OPTIONAL ).
      INSERT VALUE #( notif     = zabaputil_cl_util_util_context=>conv_alpha_out( ls_notif-notif_no )
                      text      = ls_notif-short_text
                      date      = ls_notif-notif_date
                      priority  = ls_notif-priority
                      damage    = ls_item-txt_probcd
                      part_code = ls_item-dl_code
                      part      = ls_item-txt_objptcd
                      completed = xsdbool( ls_notif-sys_status CS `NOCO` ) ) INTO TABLE notifs.
    ENDLOOP.
    SORT notifs BY date DESCENDING notif DESCENDING.

  ENDMETHOD.

  METHOD zcerp_if_pm_equi_source~readings_read.

    DATA lt_bapiret TYPE zabaputil_cl_util_util_context=>ty_t_bapiret.
    DATA lv_error   TYPE abap_bool.

    CLEAR: readings, messages.

    DATA(lv_point) = zabaputil_cl_util_util_context=>conv_alpha_in( iv_value  = point
                                                                    iv_length = 12 ).
    DATA(lo_measure) = zabaputil_cl_bus_factory=>pm_measure( ).
    lo_measure->read_point( EXPORTING iv_point    = lv_point
                            IMPORTING es_impt     = DATA(ls_point)
                                      ev_is_error = lv_error
                                      et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.

    lo_measure->read_documents_list( EXPORTING it_point    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `EQ` low = lv_point ) )
                                               it_idate    = VALUE zabaputil_cl_util_util_context=>ty_t_range( ( sign = `I` option = `GE` low = from ) )
                                               iv_max_rows = c_max_rows
                                     IMPORTING et_imrg     = DATA(lt_imrg)
                                               ev_is_error = lv_error
                                               et_bapiret  = lt_bapiret ).
    IF lv_error = abap_true.
      messages = zabaputil_cl_util_util_context=>msg_get_texts( lt_bapiret ).
      RETURN.
    ENDIF.
    SORT lt_imrg BY idate itime.

    " a counter: what was used between two readings
    LOOP AT lt_imrg INTO DATA(ls_imrg) WHERE cancl IS INITIAL.
      IF ls_point-indct = abap_true AND ls_imrg-cdiffi IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(ls_reading) = VALUE zcerp_if_pm_equi_source=>ty_s_reading( date = ls_imrg-idate
                                                                      time = ls_imrg-itime ).
      ls_reading-value = COND #( WHEN ls_point-indct = abap_true THEN ls_imrg-cdiff ELSE ls_imrg-recdv ).
      INSERT ls_reading INTO TABLE readings.
    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
