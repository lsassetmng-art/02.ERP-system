# CRM — Authority and Contract Gate

status: active (authority boundary only)

## Owned / excluded
Account/contact relationship extensions, relationship status/health, interaction timeline, notes, follow-up, segment and engagement context. Shared customer/contact identity stays in 52.master-data; SFA owns pursuit. Billing/Order feedback is source evidence only, not direct relationship mutation.

## API and UI source perimeter
060: create relationship, record interaction, create followup, customer context-summary. 120 additionally requires follow-up update and list/detail/search/dashboard. 9203000001/0002 define master intake and CRM extensions, lead-candidate/forecast handoffs and billing feedback. CommonOS list/detail/form/timeline/dialog/search/filter/queue; exact 120 screens and frontend modules.

## Unresolved exact contract
C2-C01: 030 crm_relationship_profile vs active 920 crm_account_profile, crm_contact_profile and crm_account_contact_relationship. Resolve primary identity, master_record_id lineage, contact references, status history, and API customer_id mapping. No crm schema in baseline. sales.customer_extension/customer_contact and billing.customer_profile are existing objects, not proof of CRM authority; do not adopt or duplicate shared identity without physical mapping.

## Acceptance requirements
One durable authorized relationship context per canonical identity per model constraints; interactions and follow-up history preserved; open followup requires owner and due date; cross-company data and restricted notes denied; rejected master reference or feedback cannot overwrite truth. AWS UI: customer list/detail, interaction timeline, note, follow-up queue, health dashboard, context summary, offline conflict and permission boundaries. Bind 100 scopes to adopted security authority.

## Pinned source references

- `03.crm/010.constitution/0103000001_CRM_MODULE_CONSTITUTION.md` (blob `41a12a03eca588e09a4fe179783aded3e35ced18`)
- `03.crm/020.architecture/0203000001_CRM_MODULE_ARCHITECTURE.md` (blob `a37adfc6fc1ad8b79247b8ab01854a4670d05d0c`)
- `03.crm/030.model/0303000001_CRM_MODULE_CANONICAL_MODEL.md` (blob `c3ac1935625d4c49b3adc8ee58b058925ae01925`)
- `03.crm/050.flow/0503000001_CRM_RELATIONSHIP_CONTINUITY_FLOW.md` (blob `5d2ef94b5bc322e6fc28408cb1a767a821d6be86`)
- `03.crm/060.integration/0603000001_CRM_INTEGRATION_AND_EXACT_PAYLOAD.md` (blob `588c20a57b34cabaf8a37085d8c55f372b9c32a5`)
- `03.crm/070.operations/0703000001_CRM_OPERATIONS_RUNBOOK.md` (blob `c3729f4dbf7008711e6b9b4a07eaf228a7e8e768`)
- `03.crm/080.policy/0803000001_CRM_POLICY_AND_BOUNDARY.md` (blob `b59180eb0cda85efd2c03b21e0f76e0ec80c6c79`)
- `03.crm/100.security/1003000001_CRM_SECURITY_AND_ACCESS_CONTROL.md` (blob `d251d0813903c18257dcc15d80221be1f9d84fb8`)
- `03.crm/110.infrastructure/1103000001_CRM_INFRASTRUCTURE_AND_STORAGE.md` (blob `92402d518aed795a72ad45ddb8eb2b95d947aa77`)
- `03.crm/120.implementation/1203000001_CRM_SCREEN_API_AND_STATE_IMPLEMENTATION_DESIGN.md` (blob `afc9052dbd8b1240a34c4d24c257074edf2ba49e`)
- `03.crm/130.development/1303000001_CRM_DEVELOPMENT_PLAN_AND_ACCEPTANCE.md` (blob `3ad626b831262b8474c7c919eb94c082677791b7`)
- `03.crm/920.meta/9203000001_CRM_CUSTOMER_ACCOUNT_CONTACT_INTERACTION_EXACT_DESIGN.md` (blob `dc224f0690f1386f7f15f8eb10f0ee4db91f04f7`)
- `03.crm/920.meta/9203000001_CRM_MODULE_DESIGN_BUNDLE_SUMMARY.md` (blob `b25910591bca55be14917914d1b4b7fd6702047f`)
- `03.crm/920.meta/9203000002_CRM_TO_SFA_FORECAST_BILLING_FEEDBACK_HANDOFF_EXACT.md` (blob `dd50318baefe1f94c4ec1bb150f2a8aecfa5942c`)
