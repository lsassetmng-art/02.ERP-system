# C2 permission catalogue and assignment rules

Status: selected binding for routes in 060 and wire contracts in 051. No role or user grant applied.

The 092 TSV is the exact route binding for the selected 060 table rows, splitting GET list/detail. A row identifies security.permission_definition (module_code,resource_code,action_code); one definition per unique triple, not one per route. Use existing Login/Auth `security.current_company_id()` and `security.has_permission(text,text,text)`; no new identity or permission engine. Route middleware checks verified company, current actor, explicit permission and target company before command/read. Internal routes additionally validate authenticated source service, explicit company access, exact contract/version/hash, source identity and durable inbox decision. The table below defines source-specific ingress permission use, not a general public endpoint. External Accounting intake is outside C2; no permission provision there.

| Source | Target | Contract | target resource/action |
|---|---|---|---|
| 03.crm | 02.sfa | crm_to_sfa_lead_candidate | lead/intake |
| 02.sfa | 01.sales | sfa_to_sales_quote_request_basis | quote/intake |
| 01.sales | 04.order-management | sales_to_order_authorized_order_basis | order/intake |
| 04.order-management | 05.billing | order_to_billing_invoice_request | billable_event/consume |
| 05.billing | 30.accounting | billing_to_accounting_invoice_posting_basis | external owner; no C2 grant |
| 01.sales | 02.sfa | sales_to_sfa_quote_feedback | feedback/intake |
| 04.order-management | 01.sales | order_to_sales_conversion_feedback | feedback/intake |
| 04.order-management | 02.sfa | order_to_sfa_win_loss_feedback | feedback/intake |
| 04.order-management | 03.crm | order_to_crm_customer_lifecycle_feedback | feedback/intake |
| 05.billing | 01.sales | billing_to_sales_invoice_feedback | feedback/intake |
| 05.billing | 03.crm | billing_to_crm_customer_billing_signal | feedback/intake |
| 05.billing | 04.order-management | billing_to_order_billing_status_feedback | feedback/intake |

Role definitions use company scope with module_code and explicit role_permission rows. Human company roles assigned only through membership_role_assignment; service identities through service_role_assignment with active service_company_access, role_category=service. COMPANY_SYSTEM_ADMIN/COMPANY_ADMIN/COMPANY_STAFF membership does not imply C2 business permission. No role assignment to existing humans or services during design. `order.write` permits authorized direct entry only when its exact contract is implemented; accepted basis intake requires service ingress `order.intake` in addition to any required owner workflow checks. `billable_event.consume` cannot authorize client-originated source facts. No generic status setter. Human-facing issue/acceptance/cancel permissions do not replace approval decision owned by Approval. Source feedback privileges never grant direct target domain mutation; only consumer's validated workflow acts. No broad service role fallback.

Role templates selected as least-privilege assignment units, each scoped to its own module. READER includes exactly that module's read triples. OPERATOR includes only write/qualify/convert triples present for that module, plus read; does not include issue/release/hold.manage/cancel/acceptance.record/handoff.execute/memo.request/consume/intake. Individual CONTROL_<action> roles grant that action on explicit resources only (no automatic read); company grants require explicit approved membership. Service ingress role is bound to exact allowed source/target/contract above by trusted server configuration and validated service identity; no human assignment. Exact role_code naming, runtime DB role grants, source service identities and separation-of-duties policy require final seed and caller evidence; no role seeds in this patch. Unlisted routes and operations remain denied. RLS must not broaden access through permissive OR policies. Direct table write exposure and existing legacy functions require cutover. No direct anonymous/authenticated generic business table mutation; concrete grant model must be reviewed against actual command runtime before activation.
