# Commercial Flow — Contract Selection and Version Rules

status: active (selected domain and inter-module contracts; not complete implementation freeze)
source-authority-head: d2946c8ae50dee0b7e69d8b372d0d646acec1896
candidate: candidate_2_commercial_flow

## 1. Reconciliation precedence and v1 perimeter

This document is the explicit selection required by 020_COMMERCIAL_FLOW_AUTHORITY_AND_CONTRACT_GATE.md. Where draft-exact-design 030/060 documents and active 920 detailed contracts disagree, the active detailed business semantics are selected as specified below, not by filename ordering alone. Existing 030 immutable revisions, audit, next actions, notes and follow-up invariants remain normative where compatible. Old API examples are evidence, not an independently writable API. Transport retry/queue state, business state, intake state and approval state are separate dimensions. No automatic mapping of ambiguous states or identities.

First C2 runtime release scope: CRM relationship/account/contact, interaction and follow-up; SFA lead/qualification/opportunity/activity/quote request; Sales quotation/revisions/price conditions/approval references/issue/acceptance/order basis; Order Management intake/order/lines/holds/release/cancel/fulfillment references and billable request; Billing eligibility/consumption/invoice/adjustment and posting-basis references. Keep return/quality physical processing, demand forecasting, advanced promotion administration, cash execution, accounting posting and external delivery channels outside the first runtime release; their existing canonical contracts remain in force and must not be deleted or simulated. A return or credit that depends on unavailable external authority is blocked, not auto-approved. No forced CRM->SFA->Sales chain for valid direct-entry paths permitted by canonical source.

## 2. Domain decisions

### CRM (C2-C01)
- Select `crm_account_profile` from 9203000001 as account identity. Do not create a second writable `crm_relationship_profile`. CRM relationship status/health and follow-up continuity are retained as distinct owned data; `account_status` is not a synonym for `relationship_status` or health. Old 030 relationship-profile ID, if exposed by a compatibility API, resolves to the account profile only after explicit one-to-one mapping. One company/account reference is unique for customer-profile use. Shared customer/contact identity remains 52; account/contact relationship extensions remain CRM. Notes, follow-up and timeline behavior from 030/050 retained; overdue derived from due time and unfinished state.
- CRM candidate acceptance belongs to SFA. CRM does not create an SFA lead by writing its tables.

### SFA (C2-C02)
- Select `sfa_sales_activity` from 9202000001 as the single sales activity identity; old `sfa_activity` is not a second table or aggregate. Retain next action and append-only stage history from 030. Scheduled and completed times are distinct; old `activity_at` cannot be mapped without event meaning.
- Select `allowed_lead_status`, `allowed_opportunity_stage`, `allowed_opportunity_status` and `allowed_activity_status` from 9202000001. Old `converted` maps to `converted_to_opportunity` only when actual conversion exists. Old `quote_requested` opportunity status maps to stage, not status. `working`, `archived`, `disqualified` are not silently coerced to a new status. Old pipeline stages are not automatically equivalent. Won/lost transitions require source feedback or authorized workflow; reversal is a controlled successor/reactivation workflow, never a generic edit to open.
- Quote request basis has the identity and state contract of 9202000002; legacy `sfa_quote_request` is not a separate source-owned request. A request can be retried without generating a duplicate quote.

### Sales (C2-C03)
- Select 9201000002 detailed quote status set: draft, pricing_review, approval_pending, approved, issued, revised, accepted_by_customer, rejected_by_customer, expired, converted_to_order, cancelled, superseded. `review_pending` of 9201000001 is an umbrella description of review; it is not an additional persisted quote status. Draft 030 `under_review` cannot collapse pricing and approval; `approved_for_issue` requires approved snapshot and issuance gate. `accepted`/`rejected` as acceptance result values remain separate from quote status. Quote acceptance requires matching issued revision and evidence. `converted_to_order` requires confirmed 04 order creation feedback, not mere delivery or acceptance of a package.
- Keep revision workflow from 030 (working/review_pending/issue_ready/issued_snapshot/superseded) independently of header state. Preserve issued snapshot immutability; use successor revision and audit lineage. Quote line selected quantity/price semantics are 9201000002 `quoted_quantity`, `quoted_unit_price`; 9201000001 `proposed_quantity`, `proposed_unit_price` are descriptions of the same quote basis only before acceptance, not additional quantities. No automatic order creation on issue or acceptance.
- Select 9201000003 authorized order basis and 9204000002 consumer intake, including revision, customer acceptance evidence, line basis and promotion references. `sent_to_order_management` replaces older `handed_off` only for actual send. Transport retries do not alter business package identity.

### Order Management (C2-C04)
- Select 9204000001 `sales_order` / `sales_order_line` names as logical identities; `om_sales_order` / `om_sales_order_line` are old logical names, not additional writable aggregates. Retain revision snapshots, hold records, release authorization, cancellation and fulfillment progress semantics in 030. Header state selected from 9204000001 `allowed_order_status`; old 030 `confirmed` is not automatically accepted absent validation evidence; `released` is a controlled fulfillment authorization, not proof of shipment; `on_hold` represented by blocking hold records, not loss of lifecycle state. No raw quantity summation across different items/UOM. Open quantity is derived per line from ordered, fulfilled and cancelled quantities per canonical invariant; use separate allocated/shipped/delivered evidence dimensions.
- Select 9204000002 order intake and conversion feedback. Billable request selected from 9204000001 section 7. `shipment_confirmed` from legacy 060 is not an independent trigger type: shipment trigger requires resolvable confirmation evidence. No implicit billing merely from order state. Return lifecycle remains 04 authority; full return/warehouse/quality/refund execution is not included in first runtime release.

### Billing (C2-C05)
- Select 9205000001 `customer_invoice` and `customer_invoice_line` as logical identities and status sets. Old 030 `billing_invoice` names are not new writable aggregates. Eligibility evaluation is a decision record; consumption is a distinct idempotent source-trigger record. Eligible does not mean issued or posted. Preserve issued invoice immutable line and amount snapshots. Corrections use adjustment/credit/debit references and approval where required.
- Select detailed `billing_to_accounting_invoice_posting_basis` of 9205000002. Old `billing_to_accounting_posting_basis` is the conceptual name for the same handoff, not a second posting request. Detailed revenue line and receivable basis required. The old aggregate revenue basis cannot replace the detailed set. Cash expectation/feedback is separate; no paid transition from unmatched/rejected receipt. Do not post journals, clear AR or execute refunds in C2.

## 3. Inter-module contract selection

The four internal source packages and one external Accounting reference selected below define the source-side v1 business payload field sets. Each source record is immutable once released; status transitions are controlled owner operations. Consumer persists its own intake identity and source ID + company + immutable payload version/hash; receiving the same source identity/version/hash returns its prior decision without creating a second business record; same identity/version with a different hash is conflict. A corrected successor has a distinct version/lineage; it cannot overwrite previously accepted facts. Identity, company and lineage must be resolved server-side; client-supplied actor/company cannot authorize the action. The complete transport envelope, hash encoding and field type/nullable/error matrix are a separate exact API gate, not inferred from example values here.


### 3.1 CRM to SFA lead candidate — source: 9203000002, section 1

handoff_object_name:
- crm_to_sfa_lead_candidate

required_fields:
- crm_sfa_candidate_id
- company_id
- source_module
- target_module
- crm_account_profile_id
- crm_contact_profile_id_or_null
- master_customer_or_partner_reference
- interaction_reference_set_or_null
- candidate_type
- product_or_service_interest_or_null
- estimated_need_date_or_null
- candidate_score_or_null
- candidate_summary
- handoff_status
- created_at
- lineage_reference

candidate_type_examples:
- new_lead
- upsell_candidate
- cross_sell_candidate
- renewal_candidate
- reactivation_candidate
- opportunity_candidate
- complaint_recovery_candidate

allowed_handoff_status:
- building
- handoff_ready
- sent_to_sfa
- accepted_by_sfa
- rejected_by_sfa
- converted_to_lead
- cancelled
- superseded

rules:
- source_module must be 03.crm
- target_module must be 02.sfa
- candidate is not SFA lead until accepted by 02
- CRM interaction and relationship history remain CRM truth
- SFA rejection does not delete CRM candidate evidence


### 3.2 SFA to Sales quote request — source: 9202000002, section 1

handoff_object_name:
- sfa_to_sales_quote_request_basis

required_fields:
- quote_request_basis_id
- company_id
- source_module
- target_module
- opportunity_id
- lead_id_or_null
- master_customer_or_partner_reference_or_null
- crm_account_profile_id_or_null
- requested_product_or_service_scope
- requested_quantity_or_null
- quantity_uom_or_null
- requested_price_or_budget_signal_or_null
- requested_delivery_date_or_null
- commercial_context_summary
- opportunity_stage_at_request
- probability_percent_at_request
- expected_close_date_or_null
- quote_request_status
- created_at
- created_by
- lineage_reference

allowed_quote_request_status:
- building
- validation_pending
- handoff_ready
- sent_to_sales
- accepted_by_sales
- rejected_by_sales
- quote_created
- cancelled
- superseded

rules:
- source_module must be 02.sfa
- target_module must be 01.sales
- quote request basis is not quote
- 01.sales owns quote after acceptance
- SFA owns opportunity and opportunity stage


### 3.3 Sales to Order Management — source: 9201000003, section 2

handoff_object_name:
- sales_to_order_authorized_order_basis

required_fields:
- authorized_order_basis_id
- company_id
- source_module
- target_module
- sales_quote_id
- quote_revision_number
- customer_or_partner_reference
- customer_acceptance_evidence_reference
- commercial_terms_reference
- price_condition_reference_set
- discount_condition_reference_set_or_null
- promotion_reference_set_or_null
- quote_line_basis_set
- package_status
- created_at
- lineage_reference

quote_line_basis_required_fields:
- quote_line_basis_id
- sales_quote_line_id
- item_id_or_service_id
- accepted_quantity
- quantity_uom
- accepted_unit_price_or_condition_reference
- requested_delivery_date_or_null
- fulfillment_note_or_null

allowed_package_status:
- building
- validation_pending
- handoff_ready
- sent_to_order_management
- accepted_by_order_management
- rejected_by_order_management
- order_created
- cancelled
- superseded

rules:
- source_module must be 01.sales
- target_module must be 04.order-management
- authorized order basis is not sales order
- 04 owns accepted order
- quote conversion status is updated from 04 feedback


### 3.4 Order Management to Billing — source: 9204000001, section 7

handoff_object_name:
- order_to_billing_invoice_request

meaning:
- controlled request from order management to billing when billing eligibility is met

required_fields:
- invoice_request_id
- company_id
- source_module
- target_module
- sales_order_id
- customer_id
- billing_policy_reference
- billing_trigger_type
- billing_trigger_reference_set
- invoice_request_line_set
- requested_invoice_date_or_null
- currency_code
- request_status
- created_at
- created_by
- lineage_reference

billing_trigger_type_examples:
- order_acceptance
- shipment
- delivery
- milestone
- service_completion
- subscription_period
- manual_approved

invoice_request_line_required_fields:
- invoice_request_line_id
- sales_order_line_id
- item_id_or_service_id
- billable_quantity
- quantity_uom
- price_condition_reference_or_null
- delivery_reference_or_null
- shipment_reference_or_null
- milestone_reference_or_null

allowed_request_status:
- building
- validation_pending
- handoff_ready
- sent_to_billing
- accepted_by_billing
- rejected_by_billing
- billed
- cancelled
- superseded

rules:
- invoice request is not invoice
- billing decides invoice creation
- billing may reject request
- source trigger references must remain traceable


### 3.5 Billing to Accounting — source: 9205000002, section 1

handoff_object_name:
- billing_to_accounting_invoice_posting_basis

required_fields:
- invoice_posting_basis_id
- company_id
- source_module
- target_module
- customer_invoice_id
- invoice_number
- customer_id
- invoice_date
- due_date_or_null
- currency_code
- invoice_amount
- tax_amount_or_null
- revenue_line_basis_set
- receivable_basis_reference
- billing_adjustment_reference_set_or_null
- posting_basis_status
- created_at
- created_by
- lineage_reference

revenue_line_basis_required_fields:
- revenue_line_basis_id
- customer_invoice_line_id
- item_id_or_service_id
- line_amount
- tax_amount_or_null
- revenue_account_mapping_reference_or_null
- source_order_reference_or_null
- source_delivery_reference_or_null

allowed_posting_basis_status:
- building
- validation_pending
- handoff_ready
- sent_to_accounting
- accepted_by_accounting
- rejected_by_accounting
- posted
- corrected
- cancelled
- superseded

rules:
- source_module must be 05.billing
- target_module must be 30.accounting
- posting basis is not GL journal
- AR entry belongs to 30.accounting
- accounting rejection requires billing correction/resend workflow


## 4. Remaining exact gates

C2-C01..05: selected logical names, state dimensions and primary package source versions; full field-by-field old-to-new mapping, transition matrices and all feedback payloads still require exact specification. C2-C06: see physical adoption rules; Billing family linkage and runtime dependency decision remain blocked. C2-C07: HTTP request/response/error types and permission binding for all selected 060/120 operations, hash serialization and exact consumer acceptance contracts remain open. No 04 implementation generation, DB apply or runtime activation until closed.
