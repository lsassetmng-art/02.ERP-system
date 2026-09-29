# ============================================================
# ERP P1 PROCUREMENT QUANTITY AUTHORITY AND LINEAGE EXACT
# ============================================================

status: active
owner: Boss
prepared_by: Zero
module: 11.procurement
phase: P1_PROCUREMENT_QUANTITY
canonical_extension: ERP_P1_PROCUREMENT_QUANTITY_AUTHORITY_AND_LINEAGE_V1

related_modules:
- 10.purchase
- 12.inventory
- 13.warehouse
- 17.quality

# ============================================================
# 1. PURPOSE
# ============================================================

purpose:
Fix the canonical meaning, ownership, handoff, and lineage of procurement and
inbound quantities from procurement demand through purchase order execution,
warehouse physical receiving, and inventory receipt acceptance.

This document does not redefine the existing Procurement, Purchase, Warehouse,
Inventory, Quality, or Master Data module boundaries.

This document does not by itself approve physical DB migration.

# ============================================================
# 2. CANONICAL SOURCE BASIS
# ============================================================

source_basis:
- 11.procurement owns procurement demand/request and sourcing decision truth.
- 10.purchase owns purchase order and commercial supplier order truth.
- 13.warehouse owns physical receiving operation and observed quantity truth.
- 12.inventory owns inventory receipt quantity and stock effect truth.
- 17.quality owns quality acceptance/rejection/conditional disposition.
- Purchase receiving expectation is a handoff from Purchase to Warehouse.
- Receiving expectation is not physical receipt.
- Warehouse receipt observation is not inventory balance.
- Warehouse or Inventory feedback must not rewrite PO ordered quantity in place.
- Partial and full receipt progress are valid purchase-side states.
- Remaining open quantity may be cancelled or closed through governed purchase flow.

# ============================================================
# 3. QUANTITY AUTHORITY MODEL
# ============================================================

## 3.1 requested_quantity

canonical_name:
- requested_quantity

authority_module:
- 11.procurement

meaning:
- quantity requested by procurement demand/request truth before Purchase owns
  the supplier order document.

rules:
- requested_quantity is not purchase ordered quantity.
- requested_quantity is not warehouse observed quantity.
- requested_quantity is not inventory stock quantity.
- downstream changes do not silently rewrite procurement request history.

## 3.2 ordered_quantity

canonical_name:
- ordered_quantity

authority_module:
- 10.purchase

meaning:
- quantity commercially ordered on the Purchase Order line.

rules:
- ordered_quantity is Purchase truth.
- ordered_quantity is not received quantity.
- Warehouse discrepancy must not rewrite ordered_quantity in place.
- Inventory receipt must not rewrite ordered_quantity in place.
- Supplier receipt progress may change purchase-side status without changing
  the original ordered quantity except through an explicit governed PO change.

## 3.3 receiving_expected_quantity

canonical_name:
- receiving_expected_quantity

authority_character:
- purchase-to-warehouse handoff projection

source_authority_module:
- 10.purchase

consumer_module:
- 13.warehouse

meaning:
- quantity Warehouse is expected to physically receive for a governed Purchase
  receiving expectation.

rules:
- receiving_expected_quantity is not physical receipt truth.
- receiving_expected_quantity must preserve lineage to Purchase order truth.
- Warehouse may use it for planning and discrepancy comparison.
- Warehouse must not convert it into observed quantity without physical receiving.
- physical persistence and whether this value is stored or projected are decided
  only by the Exact DDL implementation design.

## 3.4 observed_quantity

canonical_name:
- observed_quantity

authority_module:
- 13.warehouse

meaning:
- quantity physically observed by Warehouse during receiving.

rules:
- observed_quantity is Warehouse observation truth.
- observed_quantity may differ from receiving_expected_quantity.
- observed_quantity does not automatically become inventory receipt quantity.
- observed_quantity does not rewrite Purchase ordered_quantity.

## 3.5 accepted_physical_quantity

canonical_name:
- accepted_physical_quantity

authority_module:
- 13.warehouse

meaning:
- physical quantity accepted by the Warehouse receiving operation after physical
  intake processing, before Inventory establishes stock-effect truth.

rules:
- accepted_physical_quantity may be null while receiving is incomplete.
- accepted_physical_quantity is not final inventory stock truth.
- where Quality inspection is required, Quality disposition remains owned by
  17.quality.
- this field must not bypass Inventory acceptance.

## 3.6 confirmed_inventory_quantity

canonical_name:
- confirmed_inventory_quantity

authority_module:
- 12.inventory

meaning:
- quantity accepted by Inventory for inventory receipt / stock effect.

rules:
- confirmed_inventory_quantity is Inventory truth.
- Warehouse observation alone cannot create this authority.
- Purchase does not own this quantity.
- correction requires governed Inventory behavior and must preserve lineage.

## 3.7 shortage_quantity

canonical_name:
- shortage_quantity

authority_module:
- 13.warehouse

meaning:
- Warehouse discrepancy observation representing a physical shortfall against
  the applicable receiving expectation.

rules:
- shortage_quantity is discrepancy observation truth.
- shortage_quantity does not rewrite ordered_quantity.
- Purchase owns supplier/commercial follow-up.
- Inventory owns resulting stock effect.

## 3.8 overage_quantity

canonical_name:
- overage_quantity

authority_module:
- 13.warehouse

meaning:
- Warehouse discrepancy observation representing physically observed quantity
  above the applicable receiving expectation.

rules:
- overage observation is permitted as physical evidence.
- overage_quantity does not rewrite ordered_quantity.
- overage_quantity does not automatically become inventory stock.
- Purchase owns supplier/commercial action.
- Inventory owns acceptance into stock.
- Quality disposition remains separate where applicable.

## 3.9 remaining_open_quantity

canonical_name:
- remaining_open_quantity

authority_character:
- purchase-side receipt progress semantic

meaning:
- quantity still open against governed Purchase receipt progress.

rules:
- partial and full receipt references may update Purchase progress.
- remaining open quantity may be cancelled or closed through governed Purchase flow.
- remaining_open_quantity must not be sourced from an arbitrary mutable Warehouse
  summary or Inventory balance.
- exact calculation inputs, persistence strategy, and physical representation
  remain an Exact DDL implementation decision.
- no redundant stored authority is introduced by this canonical design alone.

## 3.10 quantity_uom

canonical_name:
- quantity_uom

meaning:
- unit context required to interpret a quantity.

rules:
- quantity_uom must accompany canonical inter-module quantity handoffs where the
  quantity cannot be interpreted unambiguously without a unit.
- Warehouse intake requires item / quantity / UOM to be resolvable.
- receiving expectation contains quantity UOM.
- receiving observation and inventory confirmation must preserve compatible UOM
  semantics or use an explicitly governed conversion.
- this design does not create or replace the existing UOM master authority.
- exact physical UOM reference is an Exact DDL implementation decision.

# ============================================================
# 4. QUANTITY SEPARATION INVARIANTS
# ============================================================

canonical_invariants:

- requested_quantity is not ordered_quantity.
- ordered_quantity is not observed_quantity.
- observed_quantity is not confirmed_inventory_quantity.
- receiving_expected_quantity is not physical receipt truth.
- accepted_physical_quantity is not final stock truth.
- shortage_quantity and overage_quantity are discrepancy observations.
- Warehouse must not directly edit Purchase ordered quantity.
- Inventory must not directly edit Purchase ordered quantity.
- Purchase must not directly create Inventory stock effect.
- Warehouse observed quantity must not directly become Inventory balance.
- supplier confirmation must not be treated as physical receipt.
- Purchase receiving expectation must not be treated as physical receipt.
- BI or reporting projections must not become quantity authority.

# ============================================================
# 5. PARTIAL / FULL RECEIPT
# ============================================================

purchase_receipt_progress:
- issued
- supplier_confirmed
- partially_received
- fully_received
- closed

rules:
- one Purchase order line may receive physical receipt evidence in multiple events.
- partial receipt is a valid state.
- multiple receiving events must preserve lineage to the applicable Purchase line.
- full receipt status requires governed receipt evidence.
- remaining open quantity may be cancelled or closed only through governed
  Purchase behavior.
- receipt progress does not authorize mutation of historical Warehouse observations.

# ============================================================
# 6. DISCREPANCY RULES
# ============================================================

discrepancy_types_in_scope:
- shortage
- overage

rules:
- expected quantity and observed quantity must remain distinguishable.
- discrepancy is Warehouse observation truth.
- Purchase decides supplier/commercial action.
- Inventory decides stock effect after accepted confirmation.
- Quality decides inspection disposition where applicable.
- discrepancy resolution must preserve original observation evidence.
- no discrepancy resolution may silently rewrite the originating Purchase order
  quantity.

# ============================================================
# 7. CANONICAL LINEAGE
# ============================================================

canonical_lineage:

1. Procurement demand/request truth
   -> requested_quantity

2. Authorized Procurement-to-Purchase buying basis
   -> preserves Procurement request lineage

3. Purchase Order line
   -> ordered_quantity

4. Purchase-to-Warehouse receiving expectation
   -> receiving_expected_quantity
   -> preserves Purchase Order line lineage

5. Warehouse receiving operation
   -> observed_quantity
   -> accepted_physical_quantity where applicable
   -> shortage_quantity / overage_quantity where applicable
   -> preserves receiving expectation and Purchase Order line lineage

6. Warehouse-to-Inventory confirmation
   -> confirmed quantity for Inventory intake
   -> preserves Warehouse receiving and Purchase Order lineage

7. Inventory acceptance
   -> confirmed_inventory_quantity
   -> establishes inventory receipt / stock-effect truth

lineage_rules:
- every downstream quantity must preserve the identifier/reference chain required
  to explain its upstream business basis.
- downstream lineage does not transfer upstream ownership.
- lineage is evidence, not authority substitution.
- no cross-module quantity may become authoritative only because identifiers match.

# ============================================================
# 8. EXISTING PHYSICAL DATABASE EVIDENCE
# ============================================================

existing_state_observation_date:
- 2026-09-28

observed_existing_fields:
- purchase.purchase_requisition_detail.qty
- purchase.purchase_order_detail.expected_qty
- purchase.purchase_receipt_detail.receipt_qty
- purchase.purchase_receipt_detail.source_order_detail_id

observed_constraints:
- purchase.purchase_order_detail.expected_qty has CHECK expected_qty > 0
- purchase.purchase_receipt_detail.receipt_qty has CHECK receipt_qty > 0
- item references use master_data.item_core(master_record_id)

observed_data_state:
- purchase.purchase_requisition_detail rows = 0
- purchase.purchase_order_detail rows = 0
- purchase.purchase_receipt_detail rows = 0

classification:
- existing fields are physical implementation evidence.
- existing field names do not by themselves define canonical semantics.
- zero current rows reduce migration risk but do not define authority.

# ============================================================
# 9. EXISTING FIELD MAPPING GATE
# ============================================================

physical_mapping_status:
- REVIEW_REQUIRED

mapping_candidates_not_yet_accepted:
- purchase.purchase_requisition_detail.qty
  -> candidate for requested_quantity mapping
- purchase.purchase_order_detail.expected_qty
  -> mapping to ordered_quantity or receiving_expected_quantity is NOT accepted
     by name alone
- purchase.purchase_receipt_detail.receipt_qty
  -> mapping to observed_quantity or confirmed_inventory_quantity is NOT accepted
     by name alone
- purchase.purchase_receipt_detail.source_order_detail_id
  -> lineage candidate only; exact FK/authority adoption requires Exact DDL review

prohibited_automatic_actions:
- automatic column rename
- automatic semantic repoint
- automatic drop
- automatic destructive migration
- automatic legacy-to-canonical promotion
- automatic creation of redundant quantity authority
- automatic conversion of receipt_qty into inventory authority
- automatic conversion of expected_qty into ordered_quantity authority

# ============================================================
# 10. PERSISTENCE DECISIONS RESERVED FOR EXACT DDL
# ============================================================

exact_ddl_review_required_for:
- physical requested_quantity representation
- physical ordered_quantity representation
- physical receiving_expected_quantity representation
- physical observed_quantity representation
- physical accepted_physical_quantity representation
- physical confirmed_inventory_quantity representation
- remaining_open_quantity calculation and persistence strategy
- quantity_uom physical reference
- UOM conversion behavior
- requisition-to-Purchase lineage
- Purchase-to-receiving-expectation lineage
- receiving-to-Inventory lineage
- FK exactness
- CHECK constraint exactness
- partial receipt aggregation
- cancellation effect on open quantity
- overage acceptance policy
- shortage close policy

# ============================================================
# 11. P1 ACCEPTANCE CRITERIA
# ============================================================

P1 Procurement Quantity canonical acceptance requires:

- requested quantity authority is explicit.
- ordered quantity authority is explicit.
- receiving expectation quantity is distinct from physical receipt.
- Warehouse observed quantity authority is explicit.
- Inventory confirmed quantity authority is explicit.
- partial receipt is supported.
- full receipt is supported.
- shortage and overage remain discrepancy observations.
- Warehouse cannot rewrite Purchase ordered quantity.
- Inventory cannot rewrite Purchase ordered quantity.
- Purchase cannot directly create stock quantity.
- quantity UOM is preserved through relevant handoffs.
- downstream quantities preserve lineage.
- existing physical fields are not promoted by name alone.
- existing zero-row state is treated as migration evidence only.
- Exact DDL remains a separate reviewed implementation gate.
- DB mutation requires explicit GO.
- 04 implementation requires separate reviewed GO.

# ============================================================
# 12. IMPLEMENTATION SEQUENCE
# ============================================================

After this canonical design is reviewed and accepted:

1. prepare P1 exact physical DDL / compatibility design;
2. classify each existing purchase quantity field;
3. define exact quantity and UOM constraints;
4. define exact lineage FKs / compatibility behavior;
5. define partial/full receipt calculation behavior;
6. define overage / shortage acceptance behavior;
7. prepare exact implementation bundle under 04.ERP-development;
8. perform READ ONLY implementation review;
9. obtain explicit DB GO;
10. apply approved additive / compatibility migration;
11. verify quantity authority and lineage;
12. verify Purchase / Warehouse / Inventory boundary preservation;
13. accept P1 Procurement Quantity implementation.

# ============================================================
# 13. GATES
# ============================================================

P0_MASTER_PHASE:
- CLOSED

LOGIN_AUTH_IMPLEMENTATION:
- COMPLETE

P1_PROCUREMENT_QUANTITY_CANONICAL_DESIGN:
- OPEN

P1_PROCUREMENT_QUANTITY_DB_IMPLEMENTATION:
- HOLD_UNTIL_CANONICAL_AND_EXACT_DDL_ACCEPTANCE

P1_PROCUREMENT_QUANTITY_04_IMPLEMENTATION:
- HOLD_UNTIL_CANONICAL_IMPLEMENTATION_DESIGN_ACCEPTANCE

# ============================================================
# 14. NON-GOALS
# ============================================================

This canonical change does not:

- change existing DB tables;
- rename existing DB columns;
- create new DB columns;
- create or drop FKs;
- migrate data;
- modify Purchase Order values;
- modify Warehouse receipt values;
- modify Inventory values;
- resolve unrelated procurement semantics;
- alter Login/Auth;
- modify the two existing 9211000001 files;
- stage, commit, or push Git changes.

# ============================================================
# 15. COMPLETION STATE
# ============================================================

completion_state:
- P1 Procurement Quantity authority model defined
- quantity ownership separated across Procurement / Purchase / Warehouse / Inventory
- partial/full receipt semantics fixed
- discrepancy ownership fixed
- lineage chain fixed at canonical level
- existing physical field mapping explicitly held for Exact DDL review
- implementation and DB mutation remain gated
