CLASS ltcl_carrier DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    METHODS only_demo FOR TESTING RAISING cx_static_check.
ENDCLASS.

CLASS ltcl_carrier IMPLEMENTATION.
  METHOD only_demo.
    DATA source TYPE REF TO zcerp_if_sd_car_source.
    source = NEW zcerp_cl_sd_car_source_live( ).
    DATA(carriers) = source->carriers_read( ).
    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( carriers ) ).
    cl_abap_unit_assert=>assert_equals( exp = `DEMO` act = carriers[ 1 ]-id ).
    cl_abap_unit_assert=>assert_bound( source->carrier_get( `DEMO` ) ).
    cl_abap_unit_assert=>assert_not_bound( source->carrier_get( `EXTERNAL` ) ).
  ENDMETHOD.
ENDCLASS.
