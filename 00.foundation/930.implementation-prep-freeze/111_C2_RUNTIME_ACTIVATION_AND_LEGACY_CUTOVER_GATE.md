# C2 runtime activation and legacy cutover — ownership and acceptance

Status: final operational gate specification, not deployed ACL or live caller evidence. Supersedes only the unresolved operational details of 103; no grant or revoke here. 106 establishes schema-only PASS, not runtime authorization.

## 1. Execution boundary selection

Use owner-specific DB capabilities, not Supabase service_role or migration postgres for application requests. Five nonlogin, non-superuser, NOBYPASSRLS function-owner roles (crm, sfa, sales, order, billing capabilities) distinct from migration owner; a trusted backend connection role may EXECUTE only named entrypoints, no direct business table access or membership permitting SET ROLE into function owners. Schema/table/sequence grants to function owners must enumerate exact command/query dependencies; no schema-wide ALL. Functions use fixed search_path and explicit schema qualifications; entrypoint and RLS must both constrain company and operation. The human gateway verifies provider token, binds request claims for current_login_account_id/current_authenticated_session_id/current_company_id, and checks permission using 092 plus 108. Revalidate context inside transaction; never accept caller actor or company as truth. GUC claims from arbitrary SQL client are not authentication: trusted gateway is sole holder of the backend DB credential, never public SQL access. Non-bypass role and FORCE RLS for all adopted base tables after legacy writer drain; remove broad permissive policies only when replacements are installed. Deny legacy/raw table access, owner impersonation, direct generic DML, DELETE/TRUNCATE, DDL and arbitrary RPC. Use command-specific policies and function bodies; no blanket ALL. Tenant predicates and complete parent keys mandatory even when underlying FK exists. Test effective privileges including role inheritance and SECURITY DEFINER views/functions. Role names, exact grants/policies and function signatures must come from compiled actual handlers, not a broad grant generated before they exist.

Service ingress: the 105 resolver is authorization only, not credential verification. The Login/Auth canonical source explicitly states PHYSICAL_SERVICE_CREDENTIAL_STORE=UNDECIDED. Login/Auth must select and implement a credential provider/rotation/revocation interface with verified transport principal and exact service module binding before enabling ingress. Never self-assign service identity, pass only its UUID, use provider-wide service_role or store secrets in business tables. 105 remains ungranted until the trusted service boundary is implemented; no business code bypassing this dependency. Owner-specific service assignments remain explicit and effective-dated. Company membership and role seeds alone do not grant existing users or services rights.

## 2. Legacy compatibility access (captured 030_C2_REHEARSAL_RECOVERY_RESULT.txt)

The following public compatibility views had schema USAGE and SELECT for anon/authenticated/service_role and were not security_invoker. Evidence is catalog only, not proof of API exposure or a data leak. Required outcome: inventory real readers, replace with owner-specific authorized projections or retire endpoint access; revoke legacy public/anon/authenticated/service_role access on exact approved objects only after replacement/caller verification. Preserve objects/dependencies unless separately approved. No broad schema revoke.

- `public.billing_header`
- `public.customer`
- `public.invoice_pdf`
- `public.item_category`
- `public.order_header`
- `public.return_header`
- `public.sales_quotation`
- `public.shipping_header`
- `public.v_alert_unbilled_shipping`
- `public.v_ar_accrual_preview`
- `public.v_sales_billing_detail_read`
- `public.v_sales_customer`
- `public.v_sales_customer_address`
- `public.v_sales_customer_contact`
- `public.v_sales_customer_payment_term`
- `public.v_sales_invoice_pdf`
- `public.v_sales_item_category`
- `public.v_sales_item_uom`
- `public.v_sales_order_detail_read`
- `public.v_sales_order_header_read`
- `public.v_sales_sales_quotation`
- `public.v_sales_shipping_detail_read`

Legacy routines `sales.request_order_approval(uuid,bigint,text,text,text)`, `sales.request_order_approval_safe(uuid,bigint,text,text,text)`, `sales.rpc_list_orders(date,date)`, `approval.decide_approval(uuid,text,uuid,text)`, `approval.decide_request(uuid,text,text)` have EXECUTE for the checked roles but schema USAGE was absent. No external-callability claim. Replace actual C2 callers before revoking exact obsolete entrypoints; approval owner must approve approval changes. Inspect transitive views and definer callers; raw public view or legacy function cannot become new authority. Preserve shipping/return/master and separate billing.invoice checkout/ledger dependencies. Recheck deployed server route inventory, actual AWS working tree/process configs (paths and code only; no environment secrets), DB exposed schema configuration and caller owner, including scheduled jobs. Missing evidence blocks cutover, not proof of unused object.

## 3. Implementation and acceptance matrix

| Gate | Required executable evidence |
|---|---|
| API compilation | 102 + 104 + 108 merged with 41 selected routes; all path/body/success/error validations and conditional invariants; remaining draft/revision, control and sensitive operations explicitly contracted against 120 before activation. |
| Identity and permissions | Actual human session/tenant/permission, credential provider and verified source role; tenant A/B, no session, stale/revoked session, no privilege, wrong source, expired credential, spoofed actor/tenant all rejected. |
| Commercial workflow | 107/110 synthetic vectors plus real policy-provider contract fixtures; exact decimals, numbering concurrency, duplicate direct order, revision approval/hash mismatch, no silent price/tax defaults. |
| SQL | One new combined isolated run on verified 17.6 image with 109 and all final guards/ACL/policies; restore, actual inserts and updates with role fixtures, tenant isolation, immutable numbers/snapshots, duplicate source and billable quantity checks, trigger/audit behavior, rollback schema and role fingerprint. No repeating unchanged baseline. |
| CRM/SFA UI | AWS actual CommonOS shell, create account/contact/interaction/followup, direct opportunity and qualified lead conversion, stage and quote request, forbidden sensitive-field and tenant access, offline queue retry. |
| Sales/OM/Billing UI | AWS actual screens with server-confirmed draft/revision, approval/issue/acceptance, intake and direct order, hold/release, permitted fulfillment evidence, billable claims/invoice/credit workflow and posting-basis acknowledgment; verify non-duplicate replay, stale version, offline conflict, failed external evidence does not fabricate success. |
| Cutover | Enumerated deployed callers and owner approvals; old writers drained, migration preconditions rechecked, exact revoke/replacement verified, negative access tests through real exposed paths. |
| Production | Separate explicit DB APPLY GO, deployment GO, independent acceptance. No UI mock or schema-only result counts as release acceptance. |

The provider and live deployment gaps are independent of the successful schema rehearsal. Do not run 109 alone, activate direct order without real evidence, or change AWS/public ACLs during design reflection. FULL_EXACT_FREEZE remains open; 04 generation still gated per 030/095 until exact contracts and owner dependencies are resolved. No paid infrastructure.
