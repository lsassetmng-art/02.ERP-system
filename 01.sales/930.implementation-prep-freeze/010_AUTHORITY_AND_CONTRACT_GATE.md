# Sales — Authority and Contract Gate

status: active (authority boundary only)

## Owned / excluded
Quote header/line, revision, immutable commercial snapshot, issue/acceptance evidence, price/discount/promotion conditions, approval package reference and authorized order basis. Excludes opportunity, relationship, order, invoice, master and approval decision truth.

## API and UI source perimeter
060: create quote, submit-review, issue, acceptance, handoff; 120 additionally requires draft update and list/detail/search. 9201000001/9201000002/9201000003 provide price and cross-module exact semantics. Exact screen set and presenters in 120 are retained, not redesigned. CommonOS list/table/form/attachment/dialog/queue/conflict and dense input variant; state machine stays here.

## Unresolved exact contract
C2-C03: 030 quote_status uses under_review, approved_for_issue, accepted; active boundary 9201000001 uses review_pending, approved, accepted_by_customer, converted_to_order and superseded. Do not alias without explicit state/transition decision. 060 handoff has revision_no/customer_id/lines; active 9201000003 has quote_revision_number/customer_or_partner_reference/quote_line_basis_set, company, acceptance evidence and lineage. 9201000001 also differs in required fields. Resolve producer/consumer mapping with 04; accept only authorized, issued and accepted revision. Physical candidates observed: sales.sales_quotation, sales.sales_quotation_detail, sales.quotation_order_link, sales.item_price_master, sales.price_history. Names do not establish adoption. No order/billing tables adopted by Sales merely because they reside in sales schema.

## Acceptance requirements
Issued revision immutable; superseded revision cannot become accepted; invalid/missing approval or customer acceptance blocks applicable operations; same handoff replay cannot create a second order; rejection/failure shown and retry preserves identity. AWS UI: quote list/edit/revision comparison/issue/acceptance/handoff, cross-company denial and offline queue/conflict. All 100 security scopes must be bound to existing security authority; no direct auth.uid policy or bypass.

## Pinned source references

- `01.sales/010.constitution/0101000001_SALES_MODULE_CONSTITUTION.md` (blob `515c811de2b715d161bb89e90e3d7f5d990cdba0`)
- `01.sales/020.architecture/0201000001_SALES_MODULE_ARCHITECTURE.md` (blob `7224199a45dfc53b9b93860df277900f9b1ed295`)
- `01.sales/030.model/0301000001_SALES_MODULE_CANONICAL_MODEL.md` (blob `00ca247f9376f836e7b07a616f7b1d60a315469d`)
- `01.sales/050.flow/0501000001_SALES_QUOTATION_TO_ORDER_HANDOFF_FLOW.md` (blob `8912d36c2263a2939ecddfd04c5fbb39545a7a4f`)
- `01.sales/060.integration/0601000001_SALES_INTEGRATION_AND_EXACT_PAYLOAD.md` (blob `ad025ff7f6b5485642048cccee1a27621a8f6fb3`)
- `01.sales/070.operations/0701000001_SALES_OPERATIONS_RUNBOOK.md` (blob `59146c83441a5db26e1ed577c991052d6cc6c131`)
- `01.sales/080.policy/0801000001_SALES_POLICY_AND_BOUNDARY.md` (blob `77ba2580dd0ea760b75739b29891d5b66521fab7`)
- `01.sales/100.security/1001000001_SALES_SECURITY_AND_ACCESS_CONTROL.md` (blob `0492b1d6c90f62e22dc10c80d50cbd343ed79bcc`)
- `01.sales/110.infrastructure/1101000001_SALES_INFRASTRUCTURE_AND_STORAGE.md` (blob `c01d2ea7aa52c90d64fe6a7dfe36d5a98c7e94fb`)
- `01.sales/120.implementation/1201000001_SALES_SCREEN_API_AND_STATE_IMPLEMENTATION_DESIGN.md` (blob `eb8405673670d2f5a4bf8a269ebd54226bd4b26e`)
- `01.sales/130.development/1301000001_SALES_DEVELOPMENT_PLAN_AND_ACCEPTANCE.md` (blob `eddcaf57ca2e386aee6ff639b262ac90cc4ae3a0`)
- `01.sales/920.meta/9201000001_SALES_MODULE_DESIGN_BUNDLE_SUMMARY.md` (blob `172248fec820ca2b2ae5b74add48273404b203e3`)
- `01.sales/920.meta/9201000001_SALES_TO_ORDER_MANAGEMENT_BOUNDARY_EXACT.md` (blob `04b7ab9ccfa71c967cca935e590a31878037d057`)
- `01.sales/920.meta/9201000002_SALES_PRICE_DISCOUNT_PROMOTION_QUOTE_EXACT_DESIGN.md` (blob `d1b1195d750c00529b4a3586cfab0bcc89bb5ab3`)
- `01.sales/920.meta/9201000003_SALES_TO_DEMAND_ORDER_BILLING_FEEDBACK_HANDOFF_EXACT.md` (blob `4c0d40d0e8a10c93d7ca726d10c7df29cf22b2e0`)
