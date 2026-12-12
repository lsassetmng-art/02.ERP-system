# Order Management — Authority and Contract Gate

status: active (authority boundary only)

## Owned / excluded
Accepted order, revision/change, hold/release, allocation request, fulfillment orchestration and remaining-open cancellation. Customer returns/authorization/order and downstream return basis belong to this module; exact v1 breadth requires contract decision. Physical stock, warehouse/logistics execution, invoice and journal remain external.

## API and UI source perimeter
060: create order, release, place hold, cancel open quantity. 120 additionally requires revision, hold release, list/detail/search/monitor. 9204000001/0002/0003 define accepted order intake, inventory/billing/feedback and return lifecycle. CommonOS table/form/dialog/attachment/queue/conflict; exact 120 screens and frontend modules.

## Unresolved exact contract
C2-C04: 030 om_sales_order / confirmed / released vs active 920 sales_order / accepted / allocation_requested / fulfillment_requested. Resolve identity, status dimensions and transition/hold semantics without replacing downstream execution truth. 060 create-order request must not bypass the 9204000002 authorized intake requirements. 060 billable summary does not equal 9204000001 order_to_billing_invoice_request with trigger/reference/line/policy/lineage set. Resolve Billing consumption contract and UOM/quantity lineage. Physical candidates: sales.order_header, sales.order_detail, sales.return_header, sales.return_detail; sales.shipping_* are not OM execution truth by name. Baseline accounting/billing schema matches do not establish OM physical authority.

## Acceptance requirements
No release under blocking hold; no accepted quote without required basis/evidence; fulfilled + cancelled <= ordered; no cancellation of already fulfilled quantity via remaining-open command; no duplicate order on repeated handoff; source feedback lineage retained. AWS UI: order entry, revision compare, hold/release, allocation/fulfillment/shipment monitors, cancellation, invalid quantity and offline conflicts. Bind 100 scopes to adopted security authority.

## Pinned source references

- `04.order-management/010.constitution/0104000001_ORDER_MANAGEMENT_MODULE_CONSTITUTION.md` (blob `61306574e95a3d63b63d157d1a2e6486ab603b8b`)
- `04.order-management/020.architecture/0204000001_ORDER_MANAGEMENT_MODULE_ARCHITECTURE.md` (blob `6ea1b8491890befee7ba1724564ea6a9109bfe1f`)
- `04.order-management/030.model/0304000001_ORDER_MANAGEMENT_MODULE_CANONICAL_MODEL.md` (blob `6ce55c75cb90414450e464e2ad58b3571e48e981`)
- `04.order-management/050.flow/0504000001_ORDER_TO_FULFILLMENT_PROGRESS_FLOW.md` (blob `f3deb086a71a34f1f19faea20310a11927599272`)
- `04.order-management/060.integration/0604000001_ORDER_MANAGEMENT_INTEGRATION_AND_EXACT_PAYLOAD.md` (blob `bda7f77585d5dbc1c425a91bf4a5633db117cf07`)
- `04.order-management/070.operations/0704000001_ORDER_MANAGEMENT_OPERATIONS_RUNBOOK.md` (blob `9830a11168ee8c5b2f4a86175f7c061b40d7d36f`)
- `04.order-management/080.policy/0804000001_ORDER_MANAGEMENT_POLICY_AND_BOUNDARY.md` (blob `adb8cae3b6dae0d3efef72a19b11b6cbad8d5a3e`)
- `04.order-management/100.security/1004000001_ORDER_MANAGEMENT_SECURITY_AND_ACCESS_CONTROL.md` (blob `7d6247408aa458720b50e81f86f0ef36f0d2c705`)
- `04.order-management/110.infrastructure/1104000001_ORDER_MANAGEMENT_INFRASTRUCTURE_AND_STORAGE.md` (blob `c03f9cfcf72cf755953f354c7ce7e4298cd1d034`)
- `04.order-management/120.implementation/1204000001_ORDER_MANAGEMENT_SCREEN_API_AND_STATE_IMPLEMENTATION_DESIGN.md` (blob `b92cef6ff15379cd962ab800c77029ee877055dc`)
- `04.order-management/130.development/1304000001_ORDER_MANAGEMENT_DEVELOPMENT_PLAN_AND_ACCEPTANCE.md` (blob `939e0ef6ea89b51de78b53fdb3a105eaa2f2ad96`)
- `04.order-management/920.meta/9204000001_ORDER_MANAGEMENT_MODULE_DESIGN_BUNDLE_SUMMARY.md` (blob `47ba73a4908b7cb16bae070bd72803e19da19fda`)
- `04.order-management/920.meta/9204000001_ORDER_TO_FULFILLMENT_BILLING_BOUNDARY_EXACT.md` (blob `f5a7154bcd2003d14dc495b5854c818357557c1d`)
- `04.order-management/920.meta/9204000002_COMMERCIAL_ORDER_INTAKE_AND_FEEDBACK_EXACT.md` (blob `2a77ecf7fa1879cd140da33587a42dc43aa6f170`)
- `04.order-management/920.meta/9204000003_ORDER_RETURN_CUSTOMER_RETURN_LIFECYCLE_EXACT.md` (blob `f5e947ee37c4aa4d91471f77ed0bd039a3fe0751`)
