" The host of the maintenance processes under ABAP Unit: the profile of a
" device of the round.

CLASS ltcl_host DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS device_reads_text FOR TESTING.

ENDCLASS.


CLASS ltcl_host IMPLEMENTATION.

  METHOD device_reads_text.

    " every device reads printed text; the rest are the defaults
    DATA(ls_device) = NEW z2ui5_cl_mob_device( )->get( io_settings  = NEW zcerp_cl_pm_mob_host( )
                                                          iv_warehouse = `1000`
                                                          iv_device    = `meter-01` ).

    DATA(ls_exp) = z2ui5_cl_mob_device=>default( `METER-01` ).
    ls_exp-set_up = abap_true.
    ls_exp-ocr    = abap_true.
    cl_abap_unit_assert=>assert_equals( act = ls_device
                                        exp = ls_exp ).

  ENDMETHOD.

ENDCLASS.
