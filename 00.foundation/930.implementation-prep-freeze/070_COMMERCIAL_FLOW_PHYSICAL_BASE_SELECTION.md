# Commercial Flow — physical base selection and migration safety

status: active (base selection; no DDL execution or runtime activation)
source-design-head: f14b9a759b19fef412e2dafc7f0f429778284253

## 1. Evidence and binding decision

030_C2_SELECTION_RESULT.txt read-only transaction counted 0 rows in the 13 named quote/order/return/billing/checkout/accounting-period relations and 0 for eight tested mismatch/orphan conditions. These counts are point-in-time, not proof of absence of external writers. 040_C2_CONTRACT_RECONCILIATION_PACK.txt catalog snapshot shows bigint PKs and P0 FKs in sales family, RLS gaps on children, billing.invoice UUID ID, billing.invoice_line integer quantity, billing.customer_profile keyed by customer_code without company scope, and invoice-period/checkout/render dependencies on the billing family. Existing 04 tracked references in selection pack are Login/Auth migration and P0 SQL/apply; no evidence of current C2 application writers in that snapshot. AWS runtime or other repository/Edge function callers are not covered.

**Physical ERP customer invoice base selected: `sales.billing_header` and `sales.billing_detail`, owned only by 05.billing**. Reasons: existing company and P0 customer/item FKs, numeric line quantity (no integer truncation), actor attribution constraints, document number uniqueness, return and PDF relations. Preserve existing bigint keys; introduce stable UUID API alternate keys. This does not classify `billing.invoice` as SaaS billing or prove equivalence; its role remains legacy separate/unclassified until actual runtime owner/caller cutover is proven. No new C2 writes to `billing.invoice`, `billing.invoice_line`, checkout or existing customer_profile. Do not dual-write/mirror as mutable invoice. Its accounting.invoice_period FK, checkout FK and render views remain intact. Candidate_4 Accounting must accept canonical 05 UUID posting basis through its own intake; existing invoice_period linkage is not used as C2 authority. If an existing consumer needs same ERP invoice identity, migrate consumer to canonical read/command contract or a read-only compatibility projection after dependency verification; no fabricated second invoice, no drop/rename in C2. Activation is blocked if a legacy writer is found to create the same business invoices independently. This selects a target design, not an assertion of runtime exclusivity.

## 2. Exact existing-column mappings and proposed additions

Notation `ADD` means proposed additive column, not an executed DDL. Existing types are observed catalog types. Existing physical PK remains; new UUID alternate ID becomes API identifier. Add nullable column, verify/backfill from authoritative source only (UUID generation allowed for identity), then enforce NOT NULL/unique after precheck. Zero existing rows is rechecked at migration, or stop for explicit row mapping review. Never use guessed snapshots or default fabricated facts. Each base header retains `company_id` FK to core.company. Composite unique (company_id, physical PK) and child composite FK required; child company_id derives from parent after verified existing data. New business keys are unique per company. No CASCADE additions for audit or issued facts.

| Owner / base | Logical field | Physical column selection | Type / constraints |
|---|---|---|---|
| 01 sales.sales_quotation | sales_quote_id | ADD quote_uuid | uuid NOT NULL UNIQUE |
| 01 sales.sales_quotation | physical legacy identity | sales_quotation_id | bigint PK unchanged |
| 01 sales.sales_quotation | company_id | company_id | uuid NOT NULL existing |
| 01 sales.sales_quotation | quote_number | quotation_no | text NOT NULL existing unique company+no |
| 01 sales.sales_quotation | customer_or_prospect_reference | customer_id (only resolved customer for first physical issue path) | uuid NOT NULL existing FK customer_core(master_record_id); unresolved prospect remains SFA/CRM or intake until mapped to P0 customer; no fabricated customer |
| 01 sales.sales_quotation | quote_date | quotation_date | date NOT NULL existing |
| 01 sales.sales_quotation | quote_status | ADD quote_status | text NOT NULL selected 030 enum; legacy status_code distinct compatibility only; exact write/cutover mapping required |
| 01 sales.sales_quotation | valid_from, valid_until, currency_code | ADD same names | date/date/text NOT NULL, valid_until>=valid_from, valid currency |
| 01 sales.sales_quotation | latest_revision_no, accepted_revision_no | ADD same names | integer positive; accepted nullable, references immutable issued revision within company+quote |
| 01 sales.sales_quotation | crm_account_profile_id_or_null, opportunity_id_or_null | ADD crm_account_profile_id, opportunity_id | uuid nullable, resolved same-company references |
| 01 sales.sales_quotation | created_at, created_by | created_at + existing actor columns | timestamptz; actor shape from Login/Auth; legacy created_by not authorization |
| 01 sales.sales_quotation_detail | sales_quote_line_id | ADD quote_line_uuid | uuid NOT NULL UNIQUE |
| 01 sales.sales_quotation_detail | parent | quotation_id + ADD company_id | bigint + uuid composite FK; exact revision link required |
| 01 sales.sales_quotation_detail | line_number | line_no | integer >0; unique per revision |
| 01 sales.sales_quotation_detail | item_id_or_service_id | item_id | uuid NOT NULL existing P0 item_core master ID; service requires permitted item type |
| 01 sales.sales_quotation_detail | quoted_quantity | qty | numeric NOT NULL >0, UOM precision |
| 01 sales.sales_quotation_detail | quoted_unit_price | unit_price | numeric existing nullable in draft, required at issue; nonnegative price policy |
| 01 sales.sales_quotation_detail | quantity_uom | ADD uom_record_id | uuid FK master_data.unit_of_measure(master_record_id) |
| 04 sales.order_header | sales_order_id | ADD order_uuid | uuid NOT NULL UNIQUE |
| 04 sales.order_header | physical legacy identity | order_id | bigint PK unchanged |
| 04 sales.order_header | company_id, customer_id, order_date | same names | uuid/uuid/date existing NOT NULL, customer P0 FK |
| 04 sales.order_header | sales_order_number | order_no | text NOT NULL unique company+no |
| 04 sales.order_header | order_status | ADD order_status | text selected 030 lifecycle; legacy status_code approval/compatibility only, default OPEN must not be used |
| 04 sales.order_header | currency_code, requested_delivery_date_or_null | ADD currency_code, requested_delivery_date | text NOT NULL, date nullable |
| 04 sales.order_header | source_sales_basis_reference_or_null | ADD authorized_order_basis_id | uuid nullable, same-company validated source intake |
| 04 sales.order_header | created_at, created_by | existing timestamp and actor shape | preserve Login/Auth constraints |
| 04 sales.order_detail | sales_order_line_id | ADD order_line_uuid | uuid NOT NULL UNIQUE |
| 04 sales.order_detail | parent | order_id + ADD company_id | bigint + uuid composite FK |
| 04 sales.order_detail | item_id_or_service_id | item_id | uuid P0 item FK |
| 04 sales.order_detail | ordered_quantity | ordered_qty | numeric NOT NULL >0 |
| 04 sales.order_detail | shipped quantity evidence projection | shipped_qty | numeric existing nullable; never substitute for fulfilled/delivered; only owner workflow from verified source |
| 04 sales.order_detail | quantity_uom, line_number | ADD uom_record_id, line_no | uuid P0 UOM FK, positive integer unique per order revision |
| 04 sales.order_detail | cancelled/fulfilled quantity | ADD cancelled_qty, fulfilled_qty | numeric NOT NULL >=0, transaction checks sum <=ordered_qty |
| 05 sales.billing_header | customer_invoice_id | ADD invoice_uuid | uuid NOT NULL UNIQUE |
| 05 sales.billing_header | physical legacy identity | billing_id | bigint PK unchanged |
| 05 sales.billing_header | company_id, customer_id | same names | uuid NOT NULL, existing P0 customer FK |
| 05 sales.billing_header | invoice_number, invoice_date | billing_no, billing_date | text/date NOT NULL, unique company+no |
| 05 sales.billing_header | invoice_status | ADD invoice_status | text selected 030 enum; old status_code compatibility only; ISSUED default not acceptable for draft |
| 05 sales.billing_header | total_amount | total_amount | numeric(18,2) existing; currency precision mismatch must be rejected, no rounding/truncation by storage; widening decision required for non-2-decimal currencies |
| 05 sales.billing_header | currency_code, subtotal_amount, tax_amount, due_date | ADD same names | text/numeric/numeric/date; tax and due date nullable by policy, exact reconciliation total |
| 05 sales.billing_header | created_at, created_by | existing timestamp and actor shape | preserve Login/Auth constraints |
| 05 sales.billing_detail | customer_invoice_line_id | ADD invoice_line_uuid | uuid NOT NULL UNIQUE |
| 05 sales.billing_detail | parent | billing_id + ADD company_id | bigint+uuid composite FK |
| 05 sales.billing_detail | item_id_or_service_id | item_id | uuid P0 item FK |
| 05 sales.billing_detail | billed_quantity | qty | numeric NOT NULL >0; correction through separate adjustment, not negative overwrite |
| 05 sales.billing_detail | line_amount | amount | numeric existing nullable draft, NOT NULL at issue |
| 05 sales.billing_detail | quantity_uom, line_number, sales_order_line_id_or_null | ADD uom_record_id, line_no, order_line_uuid | uuid P0 UOM, positive integer, nullable UUID source line ref |

These mappings cover base identities, quantity, currency and core fields; not the complete per-field DDL. Unlisted exact fields are not dropped: revision snapshots, policy/reference sets, acceptance evidence, condition definitions, approval packages, holds/cancellations, consumption, schedule, adjustments and source intake/outbox require concrete relational design. Never store the whole aggregate in an unvalidated generic JSON table as a shortcut. References to source owner are validated by consumer; physical cross-owner FK only where approved stable P0 or existing base identity and no mutation cascade. Same-company integrity must be explicit even if a referenced UUID is globally unique.

## 3. New CRM/SFA persistence allocation

Use `crm` and `sfa` schemas (collision precheck). UUID PK and company_id NOT NULL on every owned root and child; composite parent lineage, no duplicate account or lead conversion. CRM owns crm_account_profile, crm_contact_profile, crm_account_contact_relationship, crm_customer_relationship_status, crm_interaction, crm_followup_plan, crm_account_note and source candidate/consumer inbox. SFA owns sfa_lead, sfa_lead_qualification, sfa_opportunity, sfa_opportunity_stage_history, sfa_sales_activity, sfa_next_action, quote request and consumer inbox. Names follow selected 030; no duplicate relationship_profile/activity object. CRM account master reference resolves active company customer/partner; contact person reference is P0 where shared. CRM relationship health separate from account status; append history, derive overdue and timeline. SFA stage history append-only, one lead conversion, source candidate unique consumer acceptance, probability constraint 0..100. These object assignments do not yet define complete columns, type/nullability and all FK/index details; final module DDL must be built from exact source field lists.

## 4. RLS, legacy caller and migration gate

New and adopted C2 tables require `ENABLE` and `FORCE ROW LEVEL SECURITY` where compatible with approved roles; explicit SELECT/INSERT/UPDATE permissions, matching WITH CHECK and company/parent verification. Delete unavailable to normal actors; immutable event or issued/released snapshot writes only through controlled append/correction. Remove or restrict legacy permissive ALL policies only as part of reviewed atomic migration; a permissive OR policy does not harden existing rules. Revoke generic authenticated direct writes and expose approved server command paths; exact role grants and SECURITY DEFINER ownership/search_path need verification; no privileged routine bypass. Existing core audit/reason triggers and actor constraints must pass. Legacy `sales.request_order_approval`, `sales.request_order_approval_safe`, `sales.rpc_list_orders` cannot serve C2; resolve actual callers and retain or safely replace compatibility before activation. Do not change public views or other owners merely because they reference C2 objects. No data or DB modification in this design batch.

Migration gate: compare live catalog with pinned metadata, recheck all target counts/orphans/tenant pairs, validate all dependent views/FKs/functions/grants and runtime writer ownership; use explicit SQL transaction with precheck, additive changes, hardening, verification, rollback on failure. Restore from approved inverse only if no new business writes; after runtime use successor migration, not data-destructive rollback. Separate DB_APPLY_GO and AWS UI acceptance; no script in this batch executes SQL or modifies 04.
