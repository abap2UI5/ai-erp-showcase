"! Showcase services share their in-memory data through zabaputil_cl_bus_mock.
CLASS zabaputil_cl_bus_factory DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    "! CA attachments of business objects
    CLASS-METHODS ca_attach
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_attach.

    "! CA classification
    CLASS-METHODS ca_classif
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_classif.

    "! CA RFC destinations
    CLASS-METHODS ca_dest
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_dest.

    "! CA application logs
    CLASS-METHODS ca_log
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_log.

    "! CA organizational units and their texts
    CLASS-METHODS ca_org
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_org.

    "! CA output message
    CLASS-METHODS ca_output
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_output.

    "! CA customer, address, business partner
    CLASS-METHODS ca_partner
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_partner.

    "! CA object status
    CLASS-METHODS ca_status
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_status.

    "! CA tables of the application
    CLASS-METHODS ca_table
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_table.

    "! CA time segment
    CLASS-METHODS ca_timeseg
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_timeseg.

    "! CA user parameters
    CLASS-METHODS ca_user
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ca_user.

    "! CO activity allocation
    CLASS-METHODS co_alloc
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_co_alloc.

    "! CO cost center: master data, plan and actual, activity prices
    CLASS-METHODS co_cctr
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_co_cctr.

    "! CO internal order
    CLASS-METHODS co_order
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_co_order.

    "! EWM storage bin
    CLASS-METHODS ewm_bin
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_bin.

    "! EWM customizing
    CLASS-METHODS ewm_cust
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_cust.

    "! EWM delivery
    CLASS-METHODS ewm_dlv
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_dlv.

    "! EWM handling unit
    CLASS-METHODS ewm_hu
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_hu.

    "! EWM production supply
    CLASS-METHODS ewm_mfg
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_mfg.

    "! EWM physical inventory
    CLASS-METHODS ewm_pi
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_pi.

    "! EWM resource
    CLASS-METHODS ewm_rsrc
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_rsrc.

    "! EWM stock and storage bin
    CLASS-METHODS ewm_stock
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_stock.

    "! EWM transportation unit
    CLASS-METHODS ewm_tu
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_tu.

    "! EWM warehouse order
    CLASS-METHODS ewm_who
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_who.

    "! EWM warehouse task
    CLASS-METHODS ewm_wt
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_ewm_wt.

    "! MM bill of material
    CLASS-METHODS mm_bom
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_bom.

    "! MM goods movement
    CLASS-METHODS mm_gmvt
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_gmvt.

    "! MM physical inventory (IM)
    CLASS-METHODS mm_inv
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_inv.

    "! MM material master
    CLASS-METHODS mm_mat
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_mat.

    "! MM purchase order
    CLASS-METHODS mm_po
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_po.

    "! MM purchase requisition
    CLASS-METHODS mm_preq
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_preq.

    "! MM scheduling agreement
    CLASS-METHODS mm_sa
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_mm_sa.

    "! PM equipment
    CLASS-METHODS pm_equi
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pm_equi.

    "! PM functional location
    CLASS-METHODS pm_funcloc
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pm_funcloc.

    "! PM measurement document
    CLASS-METHODS pm_measure
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pm_measure.

    "! PM maintenance notification
    CLASS-METHODS pm_notif
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pm_notif.

    "! PM maintenance and service order
    CLASS-METHODS pm_order
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pm_order.

    "! PP confirmation
    CLASS-METHODS pp_confirm
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pp_confirm.

    "! PP kanban
    CLASS-METHODS pp_kanban
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pp_kanban.

    "! PP production order
    CLASS-METHODS pp_order
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_pp_order.

    "! QM inspection lot
    CLASS-METHODS qm_lot
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_qm_lot.

    "! QM quality notification
    CLASS-METHODS qm_notif
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_qm_notif.

    "! SD billing document
    CLASS-METHODS sd_bill
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_sd_bill.

    "! SD outbound delivery
    CLASS-METHODS sd_dlv
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_sd_dlv.

    "! SD handling unit
    CLASS-METHODS sd_hu
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_sd_hu.

    "! SD sales order
    CLASS-METHODS sd_order
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_sd_order.

    "! SD serial numbers
    CLASS-METHODS sd_serial
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_sd_serial.

    "! SD shipment
    CLASS-METHODS sd_ship
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_sd_ship.

    "! LE-WM physical inventory
    CLASS-METHODS wm_inv
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_wm_inv.

    "! LE-WM stock
    CLASS-METHODS wm_stock
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_wm_stock.

    "! WM storage unit (LE-WM)
    CLASS-METHODS wm_su
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_wm_su.

    "! WM transfer order (LE-WM)
    CLASS-METHODS wm_to
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_wm_to.

    "! WM transfer requirement (LE-WM)
    CLASS-METHODS wm_tr
      RETURNING
        VALUE(result) TYPE REF TO zabaputil_if_bus_wm_tr.

ENDCLASS.


CLASS zabaputil_cl_bus_factory IMPLEMENTATION.

  METHOD ca_attach.

    result = NEW zabaputil_cl_bus_ca_attach_m( ).

  ENDMETHOD.

  METHOD ca_classif.

    result = NEW zabaputil_cl_bus_ca_classif_m( ).

  ENDMETHOD.

  METHOD ca_dest.

    result = NEW zabaputil_cl_bus_ca_dest_m( ).

  ENDMETHOD.

  METHOD ca_log.

    result = NEW zabaputil_cl_bus_ca_log_m( ).

  ENDMETHOD.

  METHOD ca_org.

    result = NEW zabaputil_cl_bus_ca_org_m( ).

  ENDMETHOD.

  METHOD ca_output.

    result = NEW zabaputil_cl_bus_ca_output_m( ).

  ENDMETHOD.

  METHOD ca_partner.

    result = NEW zabaputil_cl_bus_ca_partner_m( ).

  ENDMETHOD.

  METHOD ca_status.

    result = NEW zabaputil_cl_bus_ca_status_m( ).

  ENDMETHOD.

  METHOD ca_timeseg.

    result = NEW zabaputil_cl_bus_ca_timeseg_m( ).

  ENDMETHOD.

  METHOD ca_table.

    result = NEW zabaputil_cl_bus_ca_table_m( ).

  ENDMETHOD.

  METHOD ca_user.

    result = NEW zabaputil_cl_bus_ca_user_m( ).

  ENDMETHOD.

  METHOD co_alloc.

    result = NEW zabaputil_cl_bus_co_alloc_m( ).

  ENDMETHOD.

  METHOD co_cctr.

    result = NEW zabaputil_cl_bus_co_cctr_m( ).

  ENDMETHOD.

  METHOD co_order.

    result = NEW zabaputil_cl_bus_co_order_m( ).

  ENDMETHOD.

  METHOD ewm_bin.

    result = NEW zabaputil_cl_bus_ewm_bin_m( ).

  ENDMETHOD.

  METHOD ewm_cust.

    result = NEW zabaputil_cl_bus_ewm_cust_m( ).

  ENDMETHOD.

  METHOD ewm_dlv.

    result = NEW zabaputil_cl_bus_ewm_dlv_m( ).

  ENDMETHOD.

  METHOD ewm_hu.

    result = NEW zabaputil_cl_bus_ewm_hu_m( ).

  ENDMETHOD.

  METHOD ewm_mfg.

    result = NEW zabaputil_cl_bus_ewm_mfg_m( ).

  ENDMETHOD.

  METHOD ewm_pi.

    result = NEW zabaputil_cl_bus_ewm_pi_m( ).

  ENDMETHOD.

  METHOD ewm_rsrc.

    result = NEW zabaputil_cl_bus_ewm_rsrc_m( ).

  ENDMETHOD.

  METHOD ewm_stock.

    result = NEW zabaputil_cl_bus_ewm_stock_m( ).

  ENDMETHOD.

  METHOD ewm_tu.

    result = NEW zabaputil_cl_bus_ewm_tu_m( ).

  ENDMETHOD.

  METHOD ewm_who.

    result = NEW zabaputil_cl_bus_ewm_who_m( ).

  ENDMETHOD.

  METHOD ewm_wt.

    result = NEW zabaputil_cl_bus_ewm_wt_m( ).

  ENDMETHOD.

  METHOD mm_bom.

    result = NEW zabaputil_cl_bus_mm_bom_m( ).

  ENDMETHOD.

  METHOD mm_gmvt.

    result = NEW zabaputil_cl_bus_mm_gmvt_m( ).

  ENDMETHOD.

  METHOD mm_inv.

    result = NEW zabaputil_cl_bus_mm_inv_m( ).

  ENDMETHOD.

  METHOD mm_mat.

    result = NEW zabaputil_cl_bus_mm_mat_m( ).

  ENDMETHOD.

  METHOD mm_po.

    result = NEW zabaputil_cl_bus_mm_po_m( ).

  ENDMETHOD.

  METHOD mm_preq.

    result = NEW zabaputil_cl_bus_mm_preq_m( ).

  ENDMETHOD.

  METHOD mm_sa.

    result = NEW zabaputil_cl_bus_mm_sa_m( ).

  ENDMETHOD.

  METHOD pm_equi.

    result = NEW zabaputil_cl_bus_pm_equi_m( ).

  ENDMETHOD.

  METHOD pm_funcloc.

    result = NEW zabaputil_cl_bus_pm_funcloc_m( ).

  ENDMETHOD.

  METHOD pm_measure.

    result = NEW zabaputil_cl_bus_pm_measure_m( ).

  ENDMETHOD.

  METHOD pm_notif.

    result = NEW zabaputil_cl_bus_pm_notif_m( ).

  ENDMETHOD.

  METHOD pm_order.

    result = NEW zabaputil_cl_bus_pm_order_m( ).

  ENDMETHOD.

  METHOD pp_confirm.

    result = NEW zabaputil_cl_bus_pp_confirm_m( ).

  ENDMETHOD.

  METHOD pp_kanban.

    result = NEW zabaputil_cl_bus_pp_kanban_m( ).

  ENDMETHOD.

  METHOD pp_order.

    result = NEW zabaputil_cl_bus_pp_order_m( ).

  ENDMETHOD.

  METHOD qm_lot.

    result = NEW zabaputil_cl_bus_qm_lot_m( ).

  ENDMETHOD.

  METHOD qm_notif.

    result = NEW zabaputil_cl_bus_qm_notif_m( ).

  ENDMETHOD.

  METHOD sd_bill.

    result = NEW zabaputil_cl_bus_sd_bill_m( ).

  ENDMETHOD.

  METHOD sd_dlv.

    result = NEW zabaputil_cl_bus_sd_dlv_m( ).

  ENDMETHOD.

  METHOD sd_hu.

    result = NEW zabaputil_cl_bus_sd_hu_m( ).

  ENDMETHOD.

  METHOD sd_order.

    result = NEW zabaputil_cl_bus_sd_order_m( ).

  ENDMETHOD.

  METHOD sd_serial.

    result = NEW zabaputil_cl_bus_sd_serial_m( ).

  ENDMETHOD.

  METHOD sd_ship.

    result = NEW zabaputil_cl_bus_sd_ship_m( ).

  ENDMETHOD.

  METHOD wm_inv.

    result = NEW zabaputil_cl_bus_wm_inv_m( ).

  ENDMETHOD.

  METHOD wm_stock.

    result = NEW zabaputil_cl_bus_wm_stock_m( ).

  ENDMETHOD.

  METHOD wm_su.

    result = NEW zabaputil_cl_bus_wm_su_m( ).

  ENDMETHOD.

  METHOD wm_to.

    result = NEW zabaputil_cl_bus_wm_to_m( ).

  ENDMETHOD.

  METHOD wm_tr.

    result = NEW zabaputil_cl_bus_wm_tr_m( ).

  ENDMETHOD.

ENDCLASS.
