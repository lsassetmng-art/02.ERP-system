# SFA — Authority and Contract Gate

status: active (authority boundary only)

## Owned / excluded
Lead qualification, opportunity, pipeline stage/history, sales activity, next actions, forecast signals and quote request basis. CRM candidate is not an SFA lead until SFA accepts it. Excludes customer identity, CRM relationship, quote, order, invoice and accounting truth.

## API and UI source perimeter
060: create lead, convert, opportunity stage, activity, quote-request. 120 additionally requires next action management and list/detail/search/dashboard. 9202000001/0002 define qualification, pipeline and quote/forecast handoff. CommonOS list/kanban/form/dialog/search/filter/queue/toast; use exact 120 screens and frontend modules.

## Unresolved exact contract
C2-C02: 030 sfa_activity vs 920 sfa_sales_activity; 030 opportunity_status working vs active 920 open/on_hold/won/lost/cancelled/superseded. Resolve identity/status/next-action/qualification and the 060 request vs sfa_to_sales_quote_request_basis. Consumer acceptance by Sales creates Sales quote, not a shared record. No sfa schema in baseline; absence does not authorize a new schema or adoption into sales. Check actual metadata before deciding placement.

## Acceptance requirements
Only qualified lead converted per source workflow; activity/history retained; stage transition and closure obey SFA invariants; quote feedback applied through SFA workflow and does not edit quote. AWS UI: lead/detail, opportunity kanban, activity timeline, next action queue, forecast and quote request; verify illegal transitions, missing references, duplicate send, permission and offline conflicts. Bind 100 scopes to adopted security authority.

## Pinned source references

- `02.sfa/010.constitution/0102000001_SFA_MODULE_CONSTITUTION.md` (blob `ef3845909cb08d936d33a48f5b9ca1c3de686838`)
- `02.sfa/020.architecture/0202000001_SFA_MODULE_ARCHITECTURE.md` (blob `f3e5cc7adb82afd721c3fcea1ad62e21ec95ba73`)
- `02.sfa/030.model/0302000001_SFA_MODULE_CANONICAL_MODEL.md` (blob `65dad7c570adc6bbe49ea7bb7088a8c7941cf88e`)
- `02.sfa/050.flow/0502000001_SFA_LEAD_TO_QUOTE_REQUEST_FLOW.md` (blob `5fd4a1046b6f95540df4bfa94fd19c5607fef417`)
- `02.sfa/060.integration/0602000001_SFA_INTEGRATION_AND_EXACT_PAYLOAD.md` (blob `538189677e49281593277f2d8268ed09dbcdedf8`)
- `02.sfa/070.operations/0702000001_SFA_OPERATIONS_RUNBOOK.md` (blob `e389b469d3a9232784791210157010517120528d`)
- `02.sfa/080.policy/0802000001_SFA_POLICY_AND_BOUNDARY.md` (blob `9d04b3cc2ba389a1fcc82206592e2741e6f31959`)
- `02.sfa/100.security/1002000001_SFA_SECURITY_AND_ACCESS_CONTROL.md` (blob `bfc37cc9d18510cc3e517ecbfebc2ceb7ebe8020`)
- `02.sfa/110.infrastructure/1102000001_SFA_INFRASTRUCTURE_AND_STORAGE.md` (blob `1ba59d51f0efad76858308d9ef5946124d748d6e`)
- `02.sfa/120.implementation/1202000001_SFA_SCREEN_API_AND_STATE_IMPLEMENTATION_DESIGN.md` (blob `07feab01c6419f3ad095c1966bac4f83b661de81`)
- `02.sfa/130.development/1302000001_SFA_DEVELOPMENT_PLAN_AND_ACCEPTANCE.md` (blob `17740bfdd28071fd34ed20c760f853ff957ddea1`)
- `02.sfa/920.meta/9202000001_SFA_LEAD_OPPORTUNITY_ACTIVITY_PIPELINE_EXACT_DESIGN.md` (blob `e3c90fe5d186970aa79af92400ab32ccfc8014c8`)
- `02.sfa/920.meta/9202000001_SFA_MODULE_DESIGN_BUNDLE_SUMMARY.md` (blob `c8c02c6a2dcd661421f52fbdbc202a9986309fb7`)
- `02.sfa/920.meta/9202000002_SFA_TO_SALES_DEMAND_ORDER_FEEDBACK_HANDOFF_EXACT.md` (blob `5667d739a5379379ecae0ae8dcbdd97860b1c23e`)
