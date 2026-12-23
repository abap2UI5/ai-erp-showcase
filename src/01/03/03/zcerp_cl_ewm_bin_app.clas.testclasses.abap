" What a workbook does before it is posted, and the coordinates as typed.

CLASS ltcl_bin_app DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS bins
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_bin_source=>ty_t_bin.
    METHODS types
      RETURNING
        VALUE(result) TYPE zcerp_if_ewm_bin_source=>ty_t_type.

    METHODS coordinate_comma_or_point FOR TESTING.
    METHODS new_changed_and_unchanged FOR TESTING.
    METHODS rows_with_errors FOR TESTING.
    METHODS empty_rows_are_left_out FOR TESTING.
    METHODS change_keeps_the_rest FOR TESTING.
    METHODS grid_columns FOR TESTING.

ENDCLASS.


CLASS ltcl_bin_app IMPLEMENTATION.

  METHOD bins.

    result = VALUE #( ( bin = `01-01-01` storage_type = `0010` section = `001` aisle = `01` x = 1 y = 2 )
                      ( bin = `01-01-02` storage_type = `0010` section = `001` aisle = `01` x = 1 y = 2 occupied = abap_true ) ).

  ENDMETHOD.

  METHOD types.

    result = VALUE #( ( storage_type = `0010` text = `High rack` )
                      ( storage_type = `0020` text = `Picking` ) ).

  ENDMETHOD.

  METHOD coordinate_comma_or_point.

    zcerp_cl_ewm_bin_app=>coordinate_of( EXPORTING val      = ` 12,5 `
                                         IMPORTING result   = DATA(lv_value)
                                                   is_valid = DATA(lv_valid) ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '12.5'
                                        act = lv_value ).

    zcerp_cl_ewm_bin_app=>coordinate_of( EXPORTING val      = `-3.25`
                                         IMPORTING result   = lv_value
                                                   is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '-3.25'
                                        act = lv_value ).

    zcerp_cl_ewm_bin_app=>coordinate_of( EXPORTING val      = `twelve`
                                         IMPORTING is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_false( lv_valid ).

    " empty is 0
    zcerp_cl_ewm_bin_app=>coordinate_of( EXPORTING val      = ``
                                         IMPORTING result   = lv_value
                                                   is_valid = lv_valid ).
    cl_abap_unit_assert=>assert_true( lv_valid ).
    cl_abap_unit_assert=>assert_initial( lv_value ).

  ENDMETHOD.

  METHOD new_changed_and_unchanged.

    DATA(lt_preview) = zcerp_cl_ewm_bin_app=>preview_of(
        rows  = VALUE #( ( bin = `01-01-01` storage_type = `0010` aisle = `01` x = `1` y = `2` )
                         ( bin = `01-01-02` aisle = `01` x = `1,5` y = `2` )
                         ( bin = `pick-10` storage_type = `0020` aisle = `K` x = `30` y = `4` ) )
        bins  = bins( )
        types = types( ) ).

    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_bin_app=>c_action-unchanged
                                        act = lt_preview[ 1 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_bin_app=>c_action-change
                                        act = lt_preview[ 2 ]-action ).
    " the bin is occupied - said, but no error
    cl_abap_unit_assert=>assert_not_initial( lt_preview[ 2 ]-message ).
    cl_abap_unit_assert=>assert_equals( exp = zcerp_cl_ewm_bin_app=>c_action-create
                                        act = lt_preview[ 3 ]-action ).
    cl_abap_unit_assert=>assert_equals( exp = `PICK-10`
                                        act = lt_preview[ 3 ]-bin ).

  ENDMETHOD.

  METHOD rows_with_errors.

    DATA(lt_preview) = zcerp_cl_ewm_bin_app=>preview_of(
        rows  = VALUE #( ( storage_type = `0010` x = `1` )
                         ( bin = `NEW-1` aisle = `01` )
                         ( bin = `NEW-2` storage_type = `0099` )
                         ( bin = `01-01-01` storage_type = `0020` )
                         ( bin = `NEW-3` storage_type = `0010` x = `abc` )
                         ( bin = `NEW-4` storage_type = `0010` )
                         ( bin = `new-4` storage_type = `0010` ) )
        bins  = bins( )
        types = types( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 7
                                        act = lines( lt_preview ) ).
    LOOP AT lt_preview INTO DATA(ls_preview).
      DATA(lv_expected) = COND #( WHEN sy-tabix = 6 THEN zcerp_cl_ewm_bin_app=>c_action-create
                                  ELSE zcerp_cl_ewm_bin_app=>c_action-error ).
      cl_abap_unit_assert=>assert_equals( exp = lv_expected
                                          act = ls_preview-action
                                          msg = |row { sy-tabix }| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD empty_rows_are_left_out.

    DATA(lt_preview) = zcerp_cl_ewm_bin_app=>preview_of(
        rows  = VALUE #( ( ) ( bin = `  ` ) ( bin = `01-01-01` aisle = `01` x = `1` y = `2` ) )
        bins  = bins( )
        types = types( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_preview ) ).

  ENDMETHOD.

  METHOD change_keeps_the_rest.

    DATA(lt_preview) = zcerp_cl_ewm_bin_app=>preview_of(
        rows  = VALUE #( ( bin = `01-01-02` aisle = `02` x = `7` y = `8,25` )
                         ( bin = `NEW-1` storage_type = `0020` aisle = `K` x = `3` ) )
        bins  = bins( )
        types = types( ) ).

    DATA(lt_change) = zcerp_cl_ewm_bin_app=>bins_of_preview( preview = lt_preview
                                                             action  = zcerp_cl_ewm_bin_app=>c_action-change
                                                             bins    = bins( ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_change ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0010`
                                        act = lt_change[ 1 ]-storage_type ).
    cl_abap_unit_assert=>assert_equals( exp = `001`
                                        act = lt_change[ 1 ]-section ).
    cl_abap_unit_assert=>assert_equals( exp = `02`
                                        act = lt_change[ 1 ]-aisle ).
    cl_abap_unit_assert=>assert_equals( exp = '8.25'
                                        act = lt_change[ 1 ]-y ).

    DATA(lt_create) = zcerp_cl_ewm_bin_app=>bins_of_preview( preview = lt_preview
                                                             action  = zcerp_cl_ewm_bin_app=>c_action-create
                                                             bins    = bins( ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0020`
                                        act = lt_create[ 1 ]-storage_type ).

  ENDMETHOD.

  METHOD grid_columns.

    DATA(lt_column) = zcerp_cl_ewm_bin_app=>grid_columns_of( types( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 5
                                        act = lines( lt_column ) ).
    " the storage types of the warehouse to choose from
    cl_abap_unit_assert=>assert_equals( exp = `0010,0020`
                                        act = lt_column[ field = `STORAGE_TYPE` ]-options ).
    cl_abap_unit_assert=>assert_equals( exp = z2ui5_cl_cci_data_grid=>cs_type-select
                                        act = lt_column[ field = `STORAGE_TYPE` ]-type ).
    LOOP AT lt_column INTO DATA(ls_column).
      cl_abap_unit_assert=>assert_true( ls_column-editable ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = `BIN`
                                        act = lt_column[ 1 ]-field ).
    cl_abap_unit_assert=>assert_true( lt_column[ 1 ]-frozen ).

  ENDMETHOD.

ENDCLASS.
