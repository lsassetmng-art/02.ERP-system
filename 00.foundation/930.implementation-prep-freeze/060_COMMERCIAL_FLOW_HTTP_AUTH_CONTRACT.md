# Commercial Flow — HTTP operation and permission selection

status: active (v1 operation design; complete field/response and implementation gate remains)
source-design-head: f14b9a759b19fef412e2dafc7f0f429778284253

## Shared command and read rules

This selects routes against the five 060 integration sources and their 100 security and 120 screen sources. Paths are v1 relative paths under the ERP authenticated server API, not exposed PostgreSQL RPCs. All commands use JSON object bodies, reject unexpected keys, and require `Idempotency-Key` (UUID) and for updates `If-Match` (aggregate version, positive decimal integer). For create, no If-Match. The server obtains company and actor from verified Login/Auth; no request body company/actor may override context. `security.current_company_id()` must be nonnull, and `security.has_permission(module_code, resource_code, action_code)` must be true. The module argument uses exact numbered module code as selected here; permission seeds must be checked against Login/Auth role registry before activation. The 100 security permission label `om.order.hold.manage`, for example, becomes (04.order-management, order, hold.manage). No permission implies another permission. Action bindings below are selected v1 design, including new specific actions where 100 only had a broad write permission. No default role assignment or service-role bypass. Each list/detail result is scoped to authenticated company; filter by company before lookup, 404 for foreign-company UUID, no information leak. Permission denial 403, no mutation. Row version increments with successful owner command; retries with identical key and identical normalized method/path/body return persisted result even when version advanced; same key with changed content is 409. Store actor identity and company with the idempotency key to prevent reuse across principals. Recheck current authorization before replay disclosure. Revision and aggregate state checks occur inside the same transaction as mutation/audit/outbox. No command directly invokes another owner's storage.

Response envelope for success: `{data: object, aggregate_version: integer|null, request_id: uuid}`; 201 create, 200 synchronous local success, 202 durable local queue only (never downstream acceptance). Read list response data `{items: array,next_cursor: string|null}`; page size 1..100, stable keyset order (created_at, ID), opaque company/filter-bound cursor. Errors `{error:{code:string,message:string,field_errors:[{field:string,code:string}],request_id:uuid}}`; no SQL text/secrets. 400 INVALID_SCHEMA, 401 AUTH_REQUIRED, 403 FORBIDDEN, 404 NOT_FOUND, 409 VERSION_CONFLICT/IDEMPOTENCY_CONFLICT/INVALID_STATE/DUPLICATE_SOURCE, 422 REFERENCE_INVALID/BUSINESS_RULE_VIOLATION/APPROVAL_REQUIRED, 503 DEPENDENCY_UNAVAILABLE. 202 only after durable commit. Unavailable owner gate produces explicit failure/held status; no simulated success.

Legend: U=UUID, D=date, Z=UTC instant, N=canonical decimal string, T=nonblank string, R=owner reference object per 050, A=actor attribution per 050, I=positive integer, ?=nullable. Keys listed are required unless stated otherwise; nullable key is explicit null. All values in external handoff use 051 schema; paths use UUID alternate IDs for existing bigint aggregates. Below request selections replace old incompatible 060 examples; server derives every accepted immutable line/amount from source snapshot rather than trusting a client-supplied total. Query detail shapes, full line edit schema and exhaustive conditional errors are still a remaining gate, not declared complete by this table.

## 03.crm

| Method / path | resource / action | Request selection | Result identity / local outcome |
|---|---|---|---|
| POST /crm/relationships | relationship / write | master_customer_or_partner_id:U, account_owner_reference_or_null:R?, primary_contact_reference_or_null:R?, account_status:prospect/active, relationship_stage:T | crm_account_profile_id:U, account_status; unique company/master identity |
| POST /crm/interactions | interaction / write | crm_account_profile_id:U, crm_contact_profile_id_or_null:U?, interaction_type:T, interaction_channel:T, interaction_at:Z, interaction_summary:T, interaction_outcome:T, next_action_reference_or_null:R? | crm_interaction_id:U; append event |
| POST /crm/followups | followup / write | crm_account_profile_id:U, plan_title:T, plan_purpose:T, due_at:Z, owner_reference:R | crm_followup_plan_id:U, followup_status=open |
| GET /crm/customers/{customer_id}/context-summary | context / read | path master customer U | customer identity, account/relationship status, relationship health, last interaction/next due, risk flag and authorized summary; no private notes by default |
| POST /crm/relationships/{id}/lead-candidates | relationship / handoff.execute | candidate_type, candidate_summary:T, crm_contact_profile_id_or_null:U?, interaction_reference_set_or_null:R[]?, product_or_service_interest_or_null:U[]?, estimated_need_date_or_null:D?, candidate_score_or_null:N? | crm_sfa_candidate_id:U; own package only |
| GET /crm/relationships ; GET /crm/relationships/{id} | relationship / read | list filter account_status, owner, search; detail U | CRM-owned account projection |
| POST /crm/followups/{id}/complete | followup / write | completion_note:T | completed; server time, audit |

Relationship create requires published master identity and owner scope. Customer contact identity remains P0; account/contact membership must be valid to record interaction. Overdue is derived, never a persisted replacement for in_progress. Contact, account note and relationship edit operations still need complete exact schemas and visibility policy before UI exposure.

## 02.sfa

| Method / path | resource / action | Request selection | Result identity / local outcome |
|---|---|---|---|
| POST /sfa/leads | lead / write | lead_source_type, source_reference_or_null:R?, master_customer_or_partner_reference_or_null:U?, crm_account_profile_id_or_null:U?, crm_contact_profile_id_or_null:U?, lead_name_or_summary:T, product_or_service_interest_or_null:U[]?, estimated_need_date_or_null:D?, assigned_sales_owner_or_null:R? | lead_id:U, lead_status=new; no customer master create |
| POST /sfa/leads/{id}/qualifications | lead / qualify | qualification_method, qualification_status, need_summary_or_null:T?, budget_signal_or_null:R?, authority_signal_or_null:R?, timing_signal_or_null:R?, fit_score_or_null:N?, disqualification_reason_or_null:T? | lead_qualification_id:U; owner updates lead through qualification workflow |
| POST /sfa/leads/{id}/convert | lead / convert | opportunity_name:T, opportunity_type, estimated_amount:N, currency_code:T, probability_percent:N, product_or_service_scope:U[], expected_close_date_or_null:D?, sales_owner_reference:R | opportunity_id:U, lead_status=converted_to_opportunity; one conversion for selected qualification |
| POST /sfa/opportunities/{id}/stage | opportunity / write | stage_to, change_reason:T | opportunity_id:U, stage history ID; enforce allowed transition/evidence |
| POST /sfa/activities | activity / write | lead_id_or_null:U?, opportunity_id_or_null:U?, crm_account_profile_id_or_null:U?, activity_type, activity_channel, activity_status, scheduled_at_or_null:Z?, completed_at_or_null:Z?, activity_summary:T, outcome_summary_or_null:T?, next_action_or_null:R?, sales_owner_reference:R | sales_activity_id:U; no automatic quote/order |
| POST /sfa/opportunities/{id}/quote-request | opportunity / handoff.execute | requested_product_or_service_scope:U[], requested_quantity_or_null:N?, quantity_uom_or_null:U?, requested_price_or_budget_signal_or_null:tagged value?, requested_delivery_date_or_null:D?, commercial_context_summary:T | quote_request_basis_id:U; own package |
| GET /sfa/leads ; GET /sfa/leads/{id} | lead / read | list/filter or U | lead projection |
| GET /sfa/opportunities ; GET /sfa/opportunities/{id} | opportunity / read | list/filter or U | opportunity projection including permitted stage history |

Qualification result is separate from lead lifecycle. Direct opportunity creation remains permitted by canonical design but exact request still needs specification. Pipeline probability 0..100 and weighted amount are SFA truth; no forecast or finance mutation. Old `propose` is not a selected stage: use proposal_preparation. Legacy `activity_at` is not accepted as an ambiguous scheduled/completed timestamp.

## 01.sales

| Method / path | resource / action | Request selection | Result identity / local outcome |
|---|---|---|---|
| POST /sales/quotes | quote / write | customer_or_prospect_reference:U, crm_account_profile_id_or_null:U?, opportunity_id_or_null:U?, currency_code:T, valid_from:D, valid_until:D, commercial_terms_reference:R, lines: array of {item_id_or_service_id:U,quoted_quantity:N,quantity_uom:U,base_price_condition_reference_or_null:R?,applied_discount_reference_set_or_null:R[]?,applied_promotion_reference_set_or_null:R[]?,requested_delivery_date_or_null:D?,fulfillment_note_or_null:T?} | sales_quote_id:U, quote_number:T, quote_status=draft, latest_revision_no=1 |
| POST /sales/quotes/{id}/revisions/{revision_no}/submit-review | quote / write | revision path I, review reason:T | revision_status=review_pending; approval request reference if actual request created |
| POST /sales/quotes/{id}/revisions/{revision_no}/issue | quote / issue | revision path I | issued only after approved snapshot gate; issued_at:Z |
| POST /sales/quotes/{id}/acceptance | quote / acceptance.record | revision_no:I, acceptance_result:accepted/rejected, acceptance_channel:T, acceptance_reference_no:T, acceptance_note_or_null:T?, accepted_by_party_reference:R, evidence_reference:R | acceptance ID, selected quote status; current issued revision only |
| POST /sales/quotes/{id}/handoff | quote / handoff.execute | accepted_revision_no:I | authorized_order_basis_id:U; source package only |
| GET /sales/quotes ; GET /sales/quotes/{id} | quote / read | list/filter or U | quote projection; hide commercial details unless authorized |

For this adopted physical base, customer_or_prospect_reference must resolve to a P0 customer before creating a persisted quote. Unresolved prospects remain in Sales intake or SFA; return explicit REFERENCE_INVALID for a direct unresolved create, never create a customer implicitly. Quote pricing resolves versioned condition references and accepted discount/override approvals, calculates immutable decimal snapshot server-side; any manual price enters approved manual_quote_price condition, not raw unauthorized client number. New edit and revision compare routes, condition administration and explicit approval correction gates require full schemas before activation. No auto-accept or conversion.

## 04.order-management

| Method / path | resource / action | Request selection | Result identity / local outcome |
|---|---|---|---|
| POST /order-management/orders | order / write | tagged accepted_basis {authorized_order_basis_id:U,package_version:I,payload_hash:T}; or direct_entry (separate explicit contract still required) | sales_order_id:U, sales_order_number:T, order_status=accepted after validation; no client line override of basis |
| POST /order-management/orders/{id}/release | order / release | fulfillment_policy_reference:R | release authorization, allocation/fulfillment request only when gates permit; not shipped |
| POST /order-management/orders/{id}/holds | order / hold.manage | hold_type:T, hold_reason_code:T | hold ID; blocking hold state separate |
| POST /order-management/orders/{id}/holds/{hold_id}/release | order / hold.manage | release_reason:T, approval_reference_or_null:R? | hold released, no automatic shipment |
| POST /order-management/orders/{id}/cancel | order / cancel | cancellation_scope=remaining_open_only, cancellation_reason_code:T, cancellation_note:T | cancellation ID; only remaining eligible quantity |
| POST /order-management/orders/{id}/billing-requests | order / handoff.execute | billing_trigger_type, billing_trigger_reference_set:R[], requested_invoice_date_or_null:D? | invoice_request_id:U; quantity/price basis derived from accepted order + source proof |
| GET /order-management/orders ; GET /order-management/orders/{id} | order / read | list/filter or U | owner order projection and separate downstream evidence |

Accepted basis intake is an authenticated consumer command, not a client write of quote data. Direct-entry order is allowed by canonical source but must not bypass customer authorization, pricing or fulfillment policy; detailed schema remains open. Order revision, allocation request, warehouse/delivery intake and return operations have separate contracts; no fake shipment or billing evidence.

## 05.billing

| Method / path | resource / action | Request selection | Result identity / local outcome |
|---|---|---|---|
| POST /billing/billable-events/consume | billable_event / consume | invoice_request_id:U, package_version:I, payload_hash:T | billing_billable_event_consumption_id:U; eligibility and intake decision separate |
| POST /billing/invoices | invoice / write | billable_event_consumption_ids:U[] nonempty, billing_policy_reference:R, payment_terms_reference_or_null:R?, bill_to_reference:R | customer_invoice_id:U, invoice_number:T, invoice_status=draft |
| POST /billing/invoices/{id}/issue | invoice / issue | expected_revision_no:I | issued_at:Z; actual eligible immutable line snapshot |
| POST /billing/invoices/{id}/credit-memo-request | memo / request | request_reason_code:T, requested_amount:N, source_evidence_reference:R | billing_adjustment_id:U, approval_pending or draft; no auto-refund |
| POST /billing/invoices/{id}/accounting-reference/send | invoice / handoff.execute | expected_revision_no:I | invoice_posting_basis_id:U; source-owned durable package, not posted |
| GET /billing/invoices ; GET /billing/invoices/{id} | invoice / read | list/filter or U | invoice projection and separate accounting/payment evidence |

Reject multiple source consumptions of the same trigger line; issue only from same-company/customer/currency eligible source lines. Invoice draft must derive amounts from accepted price basis and tax policy. Cancellation, debit/credit, schedule, immutable revision, rendering and delivery have additional contracts; no direct accounting/AR/cash writes.

## Internal ingress and feedback

A consumer command receives only the exact 051 envelope via authenticated inter-module transport. No public generic `update_status` endpoint. Each target has its own ingress permission (`lead.intake`, `quote.intake`, `order.intake`, `billable_event.consume`, `feedback.intake`), bound to source module/service identity and company access; role grants must be explicit. Consumer validates source outbox identity/hash and reference evidence and writes own inbox and domain event atomically. UI user cannot send arbitrary internal envelopes. External Accounting/Cash, warehouse and forecasting consumers are not reimplemented here. Acknowledgement is consumer evidence, not caller request status.
