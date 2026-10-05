# ============================================================
# ERP P1 PROCUREMENT QUANTITY
# PHYSICAL MAPPING AND DDL EXACT
# ============================================================

status: active
owner: Boss
prepared_by: Zero
module: 11.procurement
phase: P1_PROCUREMENT_QUANTITY

canonical_extension:
ERP_P1_PROCUREMENT_QUANTITY_PHYSICAL_MAPPING_AND_DDL_V1

depends_on:
- 9211000002_PROCUREMENT_QUANTITY_AUTHORITY_AND_LINEAGE_EXACT
- 9211000001_PROCUREMENT_TO_PURCHASE_BOUNDARY_EXACT
- 9210000001_PURCHASE_ORDER_TO_RECEIVING_BOUNDARY_EXACT
- 9213000002_PURCHASE_RECEIVING_INTAKE_EXACT

# ============================================================
# 1. PURPOSE
# ============================================================

purpose:
Define the exact additive physical mapping for P1 Procurement Quantity while
preserving the existing Procurement / Purchase / Warehouse / Inventory
authority boundaries.

# ============================================================
# 2. EXISTING QUANTITY CLASSIFICATION
# ============================================================

purchase.purchase_requisition_detail.qty:
- canonical meaning: requested_quantity
- authority: 11.procurement
- physical column retained
- rename prohibited in P1

purchase.purchase_order_detail.expected_qty:
- canonical meaning: receiving_expected_quantity
- authority source: 10.purchase
- physical column retained
- must not be reinterpreted as ordered_quantity

purchase.purchase_receipt_detail.receipt_qty:
- canonical meaning: observed_quantity compatibility evidence
- physical receiving authority: 13.warehouse
- physical column retained
- must not become confirmed_inventory_quantity

# ============================================================
# 3. ORDERED QUANTITY
# ============================================================

new physical field:
- purchase.purchase_order_detail.ordered_qty

canonical meaning:
- ordered_quantity

rules:
- ordered_qty > 0
- expected_qty remains independently preserved
- receipt does not rewrite ordered_qty
- Inventory does not rewrite ordered_qty

The current purchase_order_detail physical row co-locates:
- Purchase ordered quantity
- Purchase receiving expectation quantity

These meanings remain separate at column level.

# ============================================================
# 4. UOM PHYSICAL EXACTNESS
# ============================================================

UOM authority table:
- master_data.unit_of_measure

physical table primary key:
- unit_of_measure_id

cross-module master reference key:
- master_record_id

Important:
- master_record_id is not classified here as the table primary key
- existing production FKs already reference
  master_data.unit_of_measure(master_record_id)
- P1 follows the existing master-record reference convention

P1 field:
- quantity_uom_record_id

P1 v1:
- silent UOM conversion prohibited
- request -> order lineage must preserve UOM
- order -> receipt lineage must preserve UOM
- explicit conversion requires separately governed conversion logic

# ============================================================
# 5. COMPANY LINEAGE
# ============================================================

purchase_requisition_detail currently lacks company_id.

P1 adds:
- company_id uuid NOT NULL

This permits exact company-preserving lineage from:
- requisition header -> requisition detail
- requisition detail -> Purchase detail
- Purchase header -> Purchase detail
- Purchase detail -> receipt detail
- receipt header -> receipt detail

Cross-company lineage must fail closed.

# ============================================================
# 6. NEW PHYSICAL FIELDS
# ============================================================

purchase.purchase_requisition_detail:
- company_id uuid NOT NULL
- quantity_uom_record_id uuid NOT NULL

purchase.purchase_order_detail:
- purchase_order_id bigint NOT NULL
- line_no integer NOT NULL
- ordered_qty numeric NOT NULL
- source_requisition_detail_id bigint NULL
- quantity_uom_record_id uuid NOT NULL

purchase.purchase_receipt_detail:
- receipt_id bigint NOT NULL
- quantity_uom_record_id uuid NOT NULL

purchase.purchase_receipt_detail:
- source_order_detail_id becomes NOT NULL

# ============================================================
# 7. LINEAGE
# ============================================================

requisition:
purchase_requisition
-> purchase_requisition_detail

procurement_to_purchase:
purchase_requisition_detail
-> purchase_order_detail.source_requisition_detail_id

purchase_header:
purchase_order_header
-> purchase_order_detail.purchase_order_id

purchase_to_receipt:
purchase_order_detail
-> purchase_receipt_detail.source_order_detail_id

receipt_header:
purchase_receipt
-> purchase_receipt_detail.receipt_id

# ============================================================
# 8. REQUIRED INTEGRITY
# ============================================================

Required positive checks:
- requisition qty > 0
- requisition line_no > 0
- ordered_qty > 0
- Purchase line_no > 0
- existing expected_qty > 0 remains
- existing receipt_qty > 0 remains

Required uniqueness:
- requisition header id + company
- requisition line number within requisition
- requisition detail id + company + UOM
- Purchase header id + company
- Purchase line number within Purchase order
- Purchase detail id + company + UOM
- receipt header id + company

Required FKs:
- requisition detail -> requisition header with company
- requisition UOM -> UOM master_record_id
- Purchase detail -> Purchase header with company
- Purchase source requisition -> requisition detail with company + UOM
- Purchase UOM -> UOM master_record_id
- receipt detail -> receipt header with company
- receipt source Purchase detail -> Purchase detail with company + UOM
- receipt UOM -> UOM master_record_id

FK action:
- ON UPDATE NO ACTION
- ON DELETE NO ACTION
- immediate / nondeferrable

# ============================================================
# 9. PARTIAL RECEIPT
# ============================================================

partial receipt:
- multiple receipt detail records may reference one Purchase detail

remaining_open_quantity:
- derived
- not persisted

calculation:
- ordered_qty minus non-cancelled observed receipt quantity
- floor at zero

reason:
- prevent creation of a second mutable quantity authority

# ============================================================
# 10. OVERAGE / SHORTAGE
# ============================================================

Warehouse discrepancy authority is not duplicated in Purchase.

P1 Purchase physical tables do not create:
- shortage_quantity authority
- overage_quantity authority
- accepted_physical_quantity authority
- confirmed_inventory_quantity authority

Receipt evidence may exceed ordered or expected quantity.

Such evidence:
- does not rewrite Purchase order quantity
- does not automatically create Inventory stock truth

# ============================================================
# 11. COMPATIBILITY PROJECTION
# ============================================================

view:
- purchase.v_p1_procurement_quantity_progress

security:
- security_invoker=true

projection:
- requested_quantity
- ordered_quantity
- receiving_expected_quantity
- observed_quantity
- remaining_open_quantity
- quantity UOM
- lineage identifiers

authority:
- NONE

# ============================================================
# 12. APPLY-TIME PRECONDITIONS
# ============================================================

Before mutation:
- requisition detail row count = 0
- Purchase detail row count = 0
- receipt detail row count = 0
- existing physical shape exact
- existing semantic table comments exact
- UOM reference pattern exact
- policy baseline exact
- function dependency baseline exact
- target columns absent
- target view absent

If any precondition fails:
- stop before DDL mutation

# ============================================================
# 13. MIGRATION CHARACTER
# ============================================================

migration:
- additive
- zero-row gated
- compatibility preserving

prohibited:
- DROP TABLE
- DROP COLUMN
- TRUNCATE
- legacy quantity rewrite
- automatic cross-UOM conversion
- public schema mutation
- Inventory authority creation in Purchase
- Warehouse discrepancy authority creation in Purchase

# ============================================================
# 14. IMPLEMENTATION BUNDLE
# ============================================================

root:
- 04.ERP-development/30.procurement/db/v1

files:
- 000_P1_PROCUREMENT_QUANTITY_IMPLEMENTATION_CONTRACT.md
- 001_P1_PROCUREMENT_QUANTITY_PRECHECK.sql
- 002_P1_PROCUREMENT_QUANTITY_ADDITIVE_DDL.sql
- 003_P1_PROCUREMENT_QUANTITY_CONSTRAINTS_COMMENTS.sql
- 004_P1_PROCUREMENT_QUANTITY_COMPATIBILITY_VIEW.sql
- 005_P1_PROCUREMENT_QUANTITY_ADOPTION_VERIFY.sql
- apply-p1-procurement-quantity.sh

# ============================================================
# 15. GATE
# ============================================================

P1_QUANTITY_EXACT_PHYSICAL_DESIGN:
- DEFINED

P1_QUANTITY_DB_APPLY:
- HOLD_FOR_EXPLICIT_DB_GO
