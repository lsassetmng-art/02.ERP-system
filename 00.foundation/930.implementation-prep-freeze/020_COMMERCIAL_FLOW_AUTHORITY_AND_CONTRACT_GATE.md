# Commercial Flow — Authority and Contract Gate

status: active (authority boundary only)
candidate: candidate_2_commercial_flow
source-design-head: babc54352eef9b6016f3e0c13c6dfae7a2877357
source-implementation-head: 21132502f9edabc5e193914f61c631254e11eea9

## Authority and v1 implementation-prep perimeter

- 03.crm owns account/contact relationship extensions, interaction and continuity. 52.master-data owns shared identity; CRM references it.
- 02.sfa owns lead, qualification, opportunity, pipeline, sales activity and quote request basis.
- 01.sales owns commercial conditions, quote/revision, issuance, acceptance and authorized order basis.
- 04.order-management owns accepted customer order, revision, hold, allocation request, fulfillment orchestration, cancellation and customer return workflow.
- 05.billing owns eligibility/consumption, invoice, billing adjustments and posting/receipt expectation references.
- 12/13/14 retain physical stock, warehouse and transport execution. 30/34 retain accounting/cash truth. 50.approval retains approval decisions. 52 retains master identity; CommonOS retains shared UI only. These owners are not reimplemented in C2.
- Cross-module data uses source-owned handoff and consumer-owned acceptance. Feedback may alter target business state only through target workflow; never mutate another owner directly. Identity, company, source and lineage are validated before acceptance. No public schema authority. No implicit UOM conversion.

## Contract reconciliation gate

Existing 030/060/120 documents and active 920 exact designs are both source evidence; this document fixes ownership, not an undocumented precedence rule for incompatible field/state definitions. Resolve the following before calling the API/schema frozen:

- C2-C01: CRM extension model vs relationship profile and master publication identity. Resolve shared identity, local keys, candidate handoff and CRM context API.
- C2-C02: SFA model and exact lead/opportunity/activity state vocabulary, quote basis payload and Sales intake.
- C2-C03: Sales quote state, revision and pricing snapshot, authorized order basis across 9201000001/0002/0003 and 04 intake. No bare accepted flag substitutes for acceptance evidence.
- C2-C04: OM order/line identity, status/hold/revision mapping, quantity lineage and billable request vs legacy summary. Return scope must be explicitly partitioned into C2 v1 or later; no financial owner takeover.
- C2-C05: Billing invoice/eligibility/consumption identities, billable request source linkage, posting-basis naming and receipt feedback. Never mark paid merely from an unmatched/rejected receipt.
- C2-C06: SQL physical adoption matrix by object and column (reuse/add/compatibility/no adoption); keys/FKs/defaults/constraints, RLS predicates and runtime write path. Existing object names alone are not proof of semantic equivalence. No legacy row migration implied.
- C2-C07: Complete request/response/error/authorization/idempotency contracts for commands and queries, including 120 endpoints not given in 060. Preserve immutable issued/accepted snapshots and versioned lineage; reject mismatched/replayed payloads without creating duplicate business records.

## Gates

1. Logical authority frozen by this document and five module companion documents.
2. Exact v1/non-v1 feature selection and all conflicts above resolved in an explicit contract decision; no silent field renames or state aliasing.
3. Physical mapping verified against current catalog, security authority and master reference contract; no public authority, no guessed new schema or write path.
4. Only then create 04 module runtime bundles with real service/repository/API/CommonOS adapters and tests. No empty shell or mock persistence presented as implementation.
5. Static contract and invariant tests; AWS UI acceptance across desktop/mobile/tablet with permission denial, pending/retry/conflict, validation, successful handoffs and failure feedback. UI smoke alone is not acceptance. External-owner writes require their actual authorized surfaces.
6. DB apply and production activation require independent explicit GO. No DDL or business data changes authorized here.

Authority freeze is not full implementation-prep freeze, DB apply, runtime acceptance, or deployment.

## Pinned shared sources

- `00.foundation/920.meta/9200000344_TRACK_F_COMPLETION_AND_IMPLEMENTATION_PREP_START_NOTE.md` (blob `2994629ccb9e2952ecc995d8a7bb20a5f473ec0c`)
- `00.foundation/920.meta/9200000801_ERP_LOGIN_AUTH_EXACT_DESIGN.md` (blob `607c0235925980b7a99c646a5c1267bca443bbb4`)
- `52.master-data/920.meta/9252000008_MASTER_CATALOG_PUBLICATION_AND_SOURCE_EXTENSION_MATRIX_EXACT.md` (blob `597fd73d1efa227d694fee1794a7f6bbcc1d0cfe`)
