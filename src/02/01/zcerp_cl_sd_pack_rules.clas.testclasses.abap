" The rules of the packing desk under ABAP Unit: quantities, the checks
" before a posting, what a scan means and the order of the handling units.

CLASS ltcl_rules DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA ms_header   TYPE zcerp_if_sd_pack_source=>ty_s_delivery.
    DATA mt_items    TYPE zcerp_if_sd_pack_source=>ty_t_item.
    DATA mt_hus      TYPE zcerp_if_sd_pack_source=>ty_t_hu.
    DATA mt_contents TYPE zcerp_if_sd_pack_source=>ty_t_content.

    METHODS setup.

    METHODS packed_and_open      FOR TESTING RAISING cx_static_check.
    METHODS pack_allowed         FOR TESTING RAISING cx_static_check.
    METHODS pack_too_much        FOR TESTING RAISING cx_static_check.
    METHODS pack_without_hu      FOR TESTING RAISING cx_static_check.
    METHODS pack_after_gi        FOR TESTING RAISING cx_static_check.
    METHODS unpack_more_than_in  FOR TESTING RAISING cx_static_check.
    METHODS hu_into_hu           FOR TESTING RAISING cx_static_check.
    METHODS hu_into_itself       FOR TESTING RAISING cx_static_check.
    METHODS hu_into_its_child    FOR TESTING RAISING cx_static_check.
    METHODS hu_lying_elsewhere   FOR TESTING RAISING cx_static_check.
    METHODS hu_out_of_parent     FOR TESTING RAISING cx_static_check.
    METHODS delete_only_empty    FOR TESTING RAISING cx_static_check.
    METHODS scan_finds_item      FOR TESTING RAISING cx_static_check.
    METHODS tree_order           FOR TESTING RAISING cx_static_check.
    METHODS keys_compared        FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_rules IMPLEMENTATION.

  METHOD setup.

    ms_header = VALUE #( delivery = `80012008` ).
    mt_items = VALUE #(
      ( item = `10` material = `P-109` quantity = 3 unit = `ST` )
      ( item = `20` material = `V-500` quantity = 15 unit = `ST` )
      ( item = `30` material = `V-500` quantity = 5 unit = `ST` ) ).
    " a pallet with a carton on it, and a second carton
    mt_hus = VALUE #(
      ( handling_unit = `P1` packaging = `PAL-EU` )
      ( handling_unit = `K1` packaging = `BOX-L`    parent = `P1` )
      ( handling_unit = `K2` packaging = `BOX-L`    ) ).
    mt_contents = VALUE #(
      ( handling_unit = `K1` kind = zcerp_if_sd_pack_source=>cs_kind-material item = `10` material = `P-109`
        quantity = 2 unit = `ST` )
      ( handling_unit = `K2` kind = zcerp_if_sd_pack_source=>cs_kind-material item = `20` material = `V-500`
        quantity = 15 unit = `ST` )
      ( handling_unit = `P1` kind = zcerp_if_sd_pack_source=>cs_kind-hu sub_hu = `K1` quantity = 1 ) ).

  ENDMETHOD.

  METHOD packed_and_open.

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = zcerp_cl_sd_pack_rules=>packed_quantity( contents = mt_contents
                                                                                      item     = `10` ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = zcerp_cl_sd_pack_rules=>open_quantity( items    = mt_items
                                                                                    contents = mt_contents
                                                                                    item     = `10` ) ).
    " an item with leading zeros is the same item
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_sd_pack_rules=>open_quantity( items    = mt_items
                                                                                    contents = mt_contents
                                                                                    item     = `000020` ) ).
    " in one handling unit only
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = zcerp_cl_sd_pack_rules=>packed_quantity( contents      = mt_contents
                                                                                      item          = `10`
                                                                                      handling_unit = `K2` ) ).

  ENDMETHOD.

  METHOD pack_allowed.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                                             items         = mt_items
                                                                             hus           = mt_hus
                                                                             contents      = mt_contents
                                                                             handling_unit = `K2`
                                                                             item          = `10`
                                                                             quantity      = 1 ) ).

  ENDMETHOD.

  METHOD pack_too_much.

    DATA(lv_text) = zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                        items         = mt_items
                                                        hus           = mt_hus
                                                        contents      = mt_contents
                                                        handling_unit = `K2`
                                                        item          = `10`
                                                        quantity      = 2 ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*only 1 ST open*`
                                         act = lv_text ).
    " nothing at all is refused as well
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                                                 items         = mt_items
                                                                                 hus           = mt_hus
                                                                                 contents      = mt_contents
                                                                                 handling_unit = `K2`
                                                                                 item          = `10`
                                                                                 quantity      = 0 ) ).
    " an item the delivery does not have
    cl_abap_unit_assert=>assert_char_cp( exp = `*99*not*`
                                         act = zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                                                   items         = mt_items
                                                                                   hus           = mt_hus
                                                                                   contents      = mt_contents
                                                                                   handling_unit = `K2`
                                                                                   item          = `99`
                                                                                   quantity      = 1 ) ).

  ENDMETHOD.

  METHOD pack_without_hu.

    cl_abap_unit_assert=>assert_char_cp( exp = `*handling unit first*`
                                         act = zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                                                   items         = mt_items
                                                                                   hus           = mt_hus
                                                                                   contents      = mt_contents
                                                                                   handling_unit = ``
                                                                                   item          = `10`
                                                                                   quantity      = 1 ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*X9*does not belong*`
                                         act = zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                                                   items         = mt_items
                                                                                   hus           = mt_hus
                                                                                   contents      = mt_contents
                                                                                   handling_unit = `X9`
                                                                                   item          = `10`
                                                                                   quantity      = 1 ) ).

  ENDMETHOD.

  METHOD pack_after_gi.

    ms_header-gi_posted = abap_true.
    cl_abap_unit_assert=>assert_char_cp( exp = `*goods issue*posted*`
                                         act = zcerp_cl_sd_pack_rules=>pack_check( header        = ms_header
                                                                                   items         = mt_items
                                                                                   hus           = mt_hus
                                                                                   contents      = mt_contents
                                                                                   handling_unit = `K2`
                                                                                   item          = `10`
                                                                                   quantity      = 1 ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_sd_pack_rules=>delete_check( header        = ms_header
                                                                                   hus           = mt_hus
                                                                                   contents      = VALUE #( )
                                                                                   handling_unit = `K2` ) ).

  ENDMETHOD.

  METHOD unpack_more_than_in.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_pack_rules=>unpack_check( header        = ms_header
                                                                               contents      = mt_contents
                                                                               handling_unit = `K1`
                                                                               item          = `10`
                                                                               quantity      = 2 ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_sd_pack_rules=>unpack_check( header        = ms_header
                                                                                   contents      = mt_contents
                                                                                   handling_unit = `K1`
                                                                                   item          = `10`
                                                                                   quantity      = 3 ) ).
    " not from a handling unit that does not hold the item
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_sd_pack_rules=>unpack_check( header        = ms_header
                                                                                   contents      = mt_contents
                                                                                   handling_unit = `K2`
                                                                                   item          = `10`
                                                                                   quantity      = 1 ) ).

  ENDMETHOD.

  METHOD hu_into_hu.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_pack_rules=>hu_pack_check( header        = ms_header
                                                                                hus           = mt_hus
                                                                                handling_unit = `P1`
                                                                                sub_hu        = `K2` ) ).

  ENDMETHOD.

  METHOD hu_into_itself.

    cl_abap_unit_assert=>assert_char_cp( exp = `*itself*`
                                         act = zcerp_cl_sd_pack_rules=>hu_pack_check( header        = ms_header
                                                                                      hus           = mt_hus
                                                                                      handling_unit = `K2`
                                                                                      sub_hu        = `K2` ) ).

  ENDMETHOD.

  METHOD hu_into_its_child.

    " the pallet onto the carton that lies on it
    cl_abap_unit_assert=>assert_char_cp( exp = `*K1 is itself in P1*`
                                         act = zcerp_cl_sd_pack_rules=>hu_pack_check( header        = ms_header
                                                                                      hus           = mt_hus
                                                                                      handling_unit = `K1`
                                                                                      sub_hu        = `P1` ) ).
    cl_abap_unit_assert=>assert_true( zcerp_cl_sd_pack_rules=>is_inside( hus           = mt_hus
                                                                         handling_unit = `K1`
                                                                         ancestor      = `P1` ) ).
    cl_abap_unit_assert=>assert_false( zcerp_cl_sd_pack_rules=>is_inside( hus           = mt_hus
                                                                          handling_unit = `K2`
                                                                          ancestor      = `P1` ) ).

  ENDMETHOD.

  METHOD hu_lying_elsewhere.

    cl_abap_unit_assert=>assert_char_cp( exp = `*unpack it first*`
                                         act = zcerp_cl_sd_pack_rules=>hu_pack_check( header        = ms_header
                                                                                      hus           = mt_hus
                                                                                      handling_unit = `K2`
                                                                                      sub_hu        = `K1` ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*already in*`
                                         act = zcerp_cl_sd_pack_rules=>hu_pack_check( header        = ms_header
                                                                                      hus           = mt_hus
                                                                                      handling_unit = `P1`
                                                                                      sub_hu        = `K1` ) ).

  ENDMETHOD.

  METHOD hu_out_of_parent.

    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_pack_rules=>hu_unpack_check( header        = ms_header
                                                                                  hus           = mt_hus
                                                                                  handling_unit = `P1`
                                                                                  sub_hu        = `K1` ) ).
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_sd_pack_rules=>hu_unpack_check( header        = ms_header
                                                                                      hus           = mt_hus
                                                                                      handling_unit = `P1`
                                                                                      sub_hu        = `K2` ) ).

  ENDMETHOD.

  METHOD delete_only_empty.

    cl_abap_unit_assert=>assert_char_cp( exp = `*not empty*`
                                         act = zcerp_cl_sd_pack_rules=>delete_check( header        = ms_header
                                                                                     hus           = mt_hus
                                                                                     contents      = mt_contents
                                                                                     handling_unit = `K2` ) ).
    " the pallet holds the carton
    cl_abap_unit_assert=>assert_not_initial( zcerp_cl_sd_pack_rules=>delete_check( header        = ms_header
                                                                                   hus           = mt_hus
                                                                                   contents      = mt_contents
                                                                                   handling_unit = `P1` ) ).
    DELETE mt_contents WHERE handling_unit = `K2`.
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_pack_rules=>delete_check( header        = ms_header
                                                                               hus           = mt_hus
                                                                               contents      = mt_contents
                                                                               handling_unit = `K2` ) ).

  ENDMETHOD.

  METHOD scan_finds_item.

    " the first item of the material with something open: 20 is packed, 30 not
    cl_abap_unit_assert=>assert_equals( exp = `30`
                                        act = zcerp_cl_sd_pack_rules=>item_of_scan( items    = mt_items
                                                                                   contents = mt_contents
                                                                                   scan     = ` v-500 ` ) ).
    " the number of an item
    cl_abap_unit_assert=>assert_equals( exp = `10`
                                        act = zcerp_cl_sd_pack_rules=>item_of_scan( items    = mt_items
                                                                                   contents = mt_contents
                                                                                   scan     = `0010` ) ).
    cl_abap_unit_assert=>assert_initial( zcerp_cl_sd_pack_rules=>item_of_scan( items    = mt_items
                                                                               contents = mt_contents
                                                                               scan     = `S-400` ) ).
    " everything of the material packed: still its item, the check then says so
    mt_contents = VALUE #( BASE mt_contents
      ( handling_unit = `K2` kind = zcerp_if_sd_pack_source=>cs_kind-material item = `30` material = `V-500`
        quantity = 5 unit = `ST` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `20`
                                        act = zcerp_cl_sd_pack_rules=>item_of_scan( items    = mt_items
                                                                                   contents = mt_contents
                                                                                   scan     = `V-500` ) ).

  ENDMETHOD.

  METHOD tree_order.

    DATA(lt_node) = zcerp_cl_sd_pack_rules=>tree( mt_hus ).
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = lines( lt_node ) ).
    " the carton right below its pallet, one level deeper
    cl_abap_unit_assert=>assert_equals( exp = `P1`
                                        act = lt_node[ 1 ]-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = `K1`
                                        act = lt_node[ 2 ]-handling_unit ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lt_node[ 2 ]-level ).
    cl_abap_unit_assert=>assert_equals( exp = `K2`
                                        act = lt_node[ 3 ]-handling_unit ).

    " a parent that is not in the list: the handling unit is shown on top
    DATA(lt_alone) = zcerp_cl_sd_pack_rules=>tree( VALUE #( ( handling_unit = `K5` parent = `GONE` ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_alone ) ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = lt_alone[ 1 ]-level ).

  ENDMETHOD.

  METHOD keys_compared.

    cl_abap_unit_assert=>assert_equals( exp = `80012008`
                                        act = zcerp_cl_sd_pack_rules=>key_of( ` 0080012008 ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `P-109`
                                        act = zcerp_cl_sd_pack_rules=>key_of( `p-109` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `0`
                                        act = zcerp_cl_sd_pack_rules=>key_of( `000` ) ).

  ENDMETHOD.

ENDCLASS.
