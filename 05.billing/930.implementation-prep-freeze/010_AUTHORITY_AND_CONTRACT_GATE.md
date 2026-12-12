# Billing — Authority and Contract Gate

status: active (authority boundary only)

## Owned / excluded
Billable event eligibility and consumption, invoice/revision/line, schedule, issue, controlled correction, accounting reference and receipt-expectation handoff. Excludes order/physical delivery, accounting journal, cash settlement truth and customer shared identity.

## API and UI source perimeter
060: consume billable events, create invoice, issue, credit memo request, accounting-reference send. 120 additionally requires list/detail/search/monitor. 9205000001/0002/0003 define eligibility/invoice, posting basis, cash and commercial feedback. CommonOS list/table/form/dialog/export/queue/conflict; retain exact 120 screens and frontend modules.

## Unresolved exact contract
C2-C05: 030 billing_invoice/billing_invoice_line and consumption model vs 920 customer_invoice/customer_invoice_line and billing_eligibility_evaluation; resolve IDs, status and immutable revisions. 060 consume payload source_reference_id/payload_hash must be reconciled with OM trigger/line lineage and Billing eligibility. 9205000001 billing_to_accounting_posting_basis and 9205000002 billing_to_accounting_invoice_posting_basis require explicit identity and payload reconciliation. Physical candidates: billing.invoice, billing.invoice_line, sales.billing_header, sales.billing_detail. Do not equate ERP customer billing with SaaS subscription/checkout tables or adopt accounting as Billing authority without evidence.

## Acceptance requirements
Duplicate source event cannot double bill; eligibility gate before issue; issued invoice immutable, correction through controlled workflow; accounting rejection traceable; unmatched/rejected receipt never marks paid. AWS UI: invoice list/detail/draft, schedule, consumption monitor, correction request, accounting reference monitor, export/delivery, duplicate/retry and permission tests. Bind 100 scopes to adopted security authority.

## Pinned source references

- `05.billing/010.constitution/0105000001_BILLING_MODULE_CONSTITUTION.md` (blob `5c7824de3f993f144a9814abeaa471500d4bc967`)
- `05.billing/020.architecture/0205000001_BILLING_MODULE_ARCHITECTURE.md` (blob `3e5af20ea7f89700f15ff5c366fc9f32003fb9c2`)
- `05.billing/030.model/0305000001_BILLING_MODULE_CANONICAL_MODEL.md` (blob `539182abe837442402da620d8ff8b2cbf6bf7101`)
- `05.billing/050.flow/0505000001_BILLABLE_EVENT_TO_INVOICE_FLOW.md` (blob `51fc04192022345c5cadf122592cc6261ab35dab`)
- `05.billing/060.integration/0605000001_BILLING_INTEGRATION_AND_EXACT_PAYLOAD.md` (blob `87fd1f46dbf4930b69facc9787d7514fd39f778c`)
- `05.billing/070.operations/0705000001_BILLING_OPERATIONS_RUNBOOK.md` (blob `ce0fb9d2fa3dcefcff1cb8acfbdc185e59be7dbb`)
- `05.billing/080.policy/0805000001_BILLING_POLICY_AND_BOUNDARY.md` (blob `7997e51405662dad1f2db3c756efcc9bfbf5d714`)
- `05.billing/100.security/1005000001_BILLING_SECURITY_AND_ACCESS_CONTROL.md` (blob `a95ecee58e76ab89bd8d356d0413602c3de264e6`)
- `05.billing/110.infrastructure/1105000001_BILLING_INFRASTRUCTURE_AND_STORAGE.md` (blob `d98c2ce403c0f7da2bc9be7edfa2e83370065f47`)
- `05.billing/120.implementation/1205000001_BILLING_SCREEN_API_AND_STATE_IMPLEMENTATION_DESIGN.md` (blob `94858d45e16c9cb2af7f76b3d3eb3f9d5166a8cc`)
- `05.billing/130.development/1305000001_BILLING_DEVELOPMENT_PLAN_AND_ACCEPTANCE.md` (blob `9ede84bfd678092b9fa056e04ae0fb304a2ab41e`)
- `05.billing/920.meta/9205000001_BILLING_INVOICE_REVENUE_BOUNDARY_EXACT.md` (blob `8ee900b3ae406b9ab3e935ffc70cbe7fa568dd8a`)
- `05.billing/920.meta/9205000001_BILLING_MODULE_DESIGN_BUNDLE_SUMMARY.md` (blob `7cd6942dbff6c4eb8f4bcab9ca946862cfb46137`)
- `05.billing/920.meta/9205000002_BILLING_TO_ACCOUNTING_CASH_HANDOFF_EXACT.md` (blob `fda61e0b26449199ce25f3859c317bfbf93de12b`)
- `05.billing/920.meta/9205000003_BILLING_COMMERCIAL_FEEDBACK_EXACT.md` (blob `cf66aa7f684100457b6b11cf3b0493df16451e98`)
