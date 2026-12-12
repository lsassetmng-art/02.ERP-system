-- C2 module role catalogue: design-owned SQL, not an apply authorization.
-- Source 092 and 093. One-time forward migration. No membership/service assignments.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';
SET LOCAL search_path = pg_catalog;
LOCK TABLE security.permission_definition, security.role_definition, security.role_permission IN SHARE ROW EXCLUSIVE MODE;
CREATE TEMP TABLE c2_p(module_code text, resource_code text, action_code text, PRIMARY KEY(module_code,resource_code,action_code)) ON COMMIT DROP;
INSERT INTO c2_p VALUES
  ('03.crm', 'relationship', 'write'),
  ('03.crm', 'interaction', 'write'),
  ('03.crm', 'followup', 'write'),
  ('03.crm', 'context', 'read'),
  ('03.crm', 'relationship', 'handoff.execute'),
  ('03.crm', 'relationship', 'read'),
  ('02.sfa', 'lead', 'write'),
  ('02.sfa', 'lead', 'qualify'),
  ('02.sfa', 'lead', 'convert'),
  ('02.sfa', 'opportunity', 'write'),
  ('02.sfa', 'activity', 'write'),
  ('02.sfa', 'opportunity', 'handoff.execute'),
  ('02.sfa', 'lead', 'read'),
  ('02.sfa', 'opportunity', 'read'),
  ('01.sales', 'quote', 'write'),
  ('01.sales', 'quote', 'issue'),
  ('01.sales', 'quote', 'acceptance.record'),
  ('01.sales', 'quote', 'handoff.execute'),
  ('01.sales', 'quote', 'read'),
  ('04.order-management', 'order', 'write'),
  ('04.order-management', 'order', 'release'),
  ('04.order-management', 'order', 'hold.manage'),
  ('04.order-management', 'order', 'cancel'),
  ('04.order-management', 'order', 'handoff.execute'),
  ('04.order-management', 'order', 'read'),
  ('05.billing', 'billable_event', 'consume'),
  ('05.billing', 'invoice', 'write'),
  ('05.billing', 'invoice', 'issue'),
  ('05.billing', 'memo', 'request'),
  ('05.billing', 'invoice', 'handoff.execute'),
  ('05.billing', 'invoice', 'read'),
  ('02.sfa', 'lead', 'intake'),
  ('01.sales', 'quote', 'intake'),
  ('04.order-management', 'order', 'intake'),
  ('02.sfa', 'feedback', 'intake'),
  ('01.sales', 'feedback', 'intake'),
  ('03.crm', 'feedback', 'intake'),
  ('04.order-management', 'feedback', 'intake');
CREATE TEMP TABLE c2_r(role_code text PRIMARY KEY,module_code text,role_category text) ON COMMIT DROP;
INSERT INTO c2_r VALUES
  ('C2_03_CRM_READER', '03.crm', 'business'),
  ('C2_03_CRM_OPERATOR', '03.crm', 'business'),
  ('C2_03_CRM_CONTROL_RELATIONSHIP_HANDOFF_EXECUTE', '03.crm', 'business'),
  ('C2_02_SFA_READER', '02.sfa', 'business'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'business'),
  ('C2_02_SFA_CONTROL_OPPORTUNITY_HANDOFF_EXECUTE', '02.sfa', 'business'),
  ('C2_01_SALES_READER', '01.sales', 'business'),
  ('C2_01_SALES_OPERATOR', '01.sales', 'business'),
  ('C2_01_SALES_CONTROL_QUOTE_ISSUE', '01.sales', 'business'),
  ('C2_01_SALES_CONTROL_QUOTE_ACCEPTANCE_RECORD', '01.sales', 'business'),
  ('C2_01_SALES_CONTROL_QUOTE_HANDOFF_EXECUTE', '01.sales', 'business'),
  ('C2_04_ORDER_MANAGEMENT_READER', '04.order-management', 'business'),
  ('C2_04_ORDER_MANAGEMENT_OPERATOR', '04.order-management', 'business'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_RELEASE', '04.order-management', 'business'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_HOLD_MANAGE', '04.order-management', 'business'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_CANCEL', '04.order-management', 'business'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_HANDOFF_EXECUTE', '04.order-management', 'business'),
  ('C2_05_BILLING_READER', '05.billing', 'business'),
  ('C2_05_BILLING_OPERATOR', '05.billing', 'business'),
  ('C2_05_BILLING_CONTROL_INVOICE_ISSUE', '05.billing', 'business'),
  ('C2_05_BILLING_CONTROL_MEMO_REQUEST', '05.billing', 'business'),
  ('C2_05_BILLING_CONTROL_INVOICE_HANDOFF_EXECUTE', '05.billing', 'business'),
  ('C2_INGRESS_CRM_TO_SFA_LEAD_CANDIDATE', '02.sfa', 'service'),
  ('C2_INGRESS_SFA_TO_SALES_QUOTE_REQUEST_BASIS', '01.sales', 'service'),
  ('C2_INGRESS_SALES_TO_ORDER_AUTHORIZED_ORDER_BASIS', '04.order-management', 'service'),
  ('C2_INGRESS_ORDER_TO_BILLING_INVOICE_REQUEST', '05.billing', 'service'),
  ('C2_INGRESS_SALES_TO_SFA_QUOTE_FEEDBACK', '02.sfa', 'service'),
  ('C2_INGRESS_ORDER_TO_SALES_CONVERSION_FEEDBACK', '01.sales', 'service'),
  ('C2_INGRESS_ORDER_TO_SFA_WIN_LOSS_FEEDBACK', '02.sfa', 'service'),
  ('C2_INGRESS_ORDER_TO_CRM_CUSTOMER_LIFECYCLE_FEEDBACK', '03.crm', 'service'),
  ('C2_INGRESS_BILLING_TO_SALES_INVOICE_FEEDBACK', '01.sales', 'service'),
  ('C2_INGRESS_BILLING_TO_CRM_CUSTOMER_BILLING_SIGNAL', '03.crm', 'service'),
  ('C2_INGRESS_BILLING_TO_ORDER_BILLING_STATUS_FEEDBACK', '04.order-management', 'service');
CREATE TEMP TABLE c2_l(role_code text,module_code text,resource_code text,action_code text,PRIMARY KEY(role_code,module_code,resource_code,action_code)) ON COMMIT DROP;
INSERT INTO c2_l VALUES
  ('C2_03_CRM_READER', '03.crm', 'context', 'read'),
  ('C2_03_CRM_READER', '03.crm', 'relationship', 'read'),
  ('C2_03_CRM_OPERATOR', '03.crm', 'relationship', 'write'),
  ('C2_03_CRM_OPERATOR', '03.crm', 'interaction', 'write'),
  ('C2_03_CRM_OPERATOR', '03.crm', 'followup', 'write'),
  ('C2_03_CRM_OPERATOR', '03.crm', 'context', 'read'),
  ('C2_03_CRM_OPERATOR', '03.crm', 'relationship', 'read'),
  ('C2_03_CRM_CONTROL_RELATIONSHIP_HANDOFF_EXECUTE', '03.crm', 'relationship', 'handoff.execute'),
  ('C2_02_SFA_READER', '02.sfa', 'lead', 'read'),
  ('C2_02_SFA_READER', '02.sfa', 'opportunity', 'read'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'lead', 'write'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'lead', 'qualify'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'lead', 'convert'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'opportunity', 'write'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'activity', 'write'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'lead', 'read'),
  ('C2_02_SFA_OPERATOR', '02.sfa', 'opportunity', 'read'),
  ('C2_02_SFA_CONTROL_OPPORTUNITY_HANDOFF_EXECUTE', '02.sfa', 'opportunity', 'handoff.execute'),
  ('C2_01_SALES_READER', '01.sales', 'quote', 'read'),
  ('C2_01_SALES_OPERATOR', '01.sales', 'quote', 'write'),
  ('C2_01_SALES_OPERATOR', '01.sales', 'quote', 'read'),
  ('C2_01_SALES_CONTROL_QUOTE_ISSUE', '01.sales', 'quote', 'issue'),
  ('C2_01_SALES_CONTROL_QUOTE_ACCEPTANCE_RECORD', '01.sales', 'quote', 'acceptance.record'),
  ('C2_01_SALES_CONTROL_QUOTE_HANDOFF_EXECUTE', '01.sales', 'quote', 'handoff.execute'),
  ('C2_04_ORDER_MANAGEMENT_READER', '04.order-management', 'order', 'read'),
  ('C2_04_ORDER_MANAGEMENT_OPERATOR', '04.order-management', 'order', 'write'),
  ('C2_04_ORDER_MANAGEMENT_OPERATOR', '04.order-management', 'order', 'read'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_RELEASE', '04.order-management', 'order', 'release'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_HOLD_MANAGE', '04.order-management', 'order', 'hold.manage'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_CANCEL', '04.order-management', 'order', 'cancel'),
  ('C2_04_ORDER_MANAGEMENT_CONTROL_ORDER_HANDOFF_EXECUTE', '04.order-management', 'order', 'handoff.execute'),
  ('C2_05_BILLING_READER', '05.billing', 'invoice', 'read'),
  ('C2_05_BILLING_OPERATOR', '05.billing', 'invoice', 'write'),
  ('C2_05_BILLING_OPERATOR', '05.billing', 'invoice', 'read'),
  ('C2_05_BILLING_CONTROL_INVOICE_ISSUE', '05.billing', 'invoice', 'issue'),
  ('C2_05_BILLING_CONTROL_MEMO_REQUEST', '05.billing', 'memo', 'request'),
  ('C2_05_BILLING_CONTROL_INVOICE_HANDOFF_EXECUTE', '05.billing', 'invoice', 'handoff.execute'),
  ('C2_INGRESS_CRM_TO_SFA_LEAD_CANDIDATE', '02.sfa', 'lead', 'intake'),
  ('C2_INGRESS_SFA_TO_SALES_QUOTE_REQUEST_BASIS', '01.sales', 'quote', 'intake'),
  ('C2_INGRESS_SALES_TO_ORDER_AUTHORIZED_ORDER_BASIS', '04.order-management', 'order', 'intake'),
  ('C2_INGRESS_ORDER_TO_BILLING_INVOICE_REQUEST', '05.billing', 'billable_event', 'consume'),
  ('C2_INGRESS_SALES_TO_SFA_QUOTE_FEEDBACK', '02.sfa', 'feedback', 'intake'),
  ('C2_INGRESS_ORDER_TO_SALES_CONVERSION_FEEDBACK', '01.sales', 'feedback', 'intake'),
  ('C2_INGRESS_ORDER_TO_SFA_WIN_LOSS_FEEDBACK', '02.sfa', 'feedback', 'intake'),
  ('C2_INGRESS_ORDER_TO_CRM_CUSTOMER_LIFECYCLE_FEEDBACK', '03.crm', 'feedback', 'intake'),
  ('C2_INGRESS_BILLING_TO_SALES_INVOICE_FEEDBACK', '01.sales', 'feedback', 'intake'),
  ('C2_INGRESS_BILLING_TO_CRM_CUSTOMER_BILLING_SIGNAL', '03.crm', 'feedback', 'intake'),
  ('C2_INGRESS_BILLING_TO_ORDER_BILLING_STATUS_FEEDBACK', '04.order-management', 'feedback', 'intake');
-- Require fresh catalog keys. Do not silently reuse existing or disabled permissions/roles.
DO $guard$
BEGIN
 IF EXISTS (SELECT 1 FROM pg_temp.c2_p p JOIN security.permission_definition q USING(module_code,resource_code,action_code)) THEN RAISE EXCEPTION 'C2 permission key collision; reconcile existing catalog'; END IF;
 IF EXISTS (SELECT 1 FROM pg_temp.c2_r r JOIN security.role_definition q USING(role_code)) THEN RAISE EXCEPTION 'C2 role code collision; reconcile existing catalog'; END IF;
 IF (SELECT count(*) FROM pg_temp.c2_p) <> 38 OR (SELECT count(*) FROM pg_temp.c2_r) <> 33 OR (SELECT count(*) FROM pg_temp.c2_l) <> 48 THEN RAISE EXCEPTION 'C2 catalogue count mismatch'; END IF;
 IF EXISTS (SELECT 1 FROM pg_temp.c2_l l LEFT JOIN pg_temp.c2_r r ON r.role_code=l.role_code AND r.module_code=l.module_code LEFT JOIN pg_temp.c2_p p ON p.module_code=l.module_code AND p.resource_code=l.resource_code AND p.action_code=l.action_code WHERE r.role_code IS NULL OR p.module_code IS NULL) THEN RAISE EXCEPTION 'C2 role/permission mapping mismatch'; END IF;
END;
$guard$;
INSERT INTO security.permission_definition(module_code,resource_code,action_code,description,status)
SELECT module_code,resource_code,action_code,'C2 '||resource_code||' / '||action_code,'ACTIVE' FROM pg_temp.c2_p;
INSERT INTO security.role_definition(role_code,role_name,scope_type,role_category,module_code,role_origin,owner_company_id,status,is_reserved)
SELECT role_code,role_code,'company',role_category,module_code,'MODULE_BUILTIN',NULL,'ACTIVE',false FROM pg_temp.c2_r;
INSERT INTO security.role_permission(role_definition_id,permission_definition_id,status,effective_from)
SELECT r.role_definition_id,p.permission_definition_id,'ACTIVE',transaction_timestamp()
FROM pg_temp.c2_l l JOIN security.role_definition r ON r.role_code=l.role_code AND r.owner_company_id IS NULL AND r.module_code=l.module_code
JOIN security.permission_definition p ON p.module_code=l.module_code AND p.resource_code=l.resource_code AND p.action_code=l.action_code;
SET CONSTRAINTS ALL IMMEDIATE;
DO $verify$
BEGIN
 IF (SELECT count(*) FROM security.role_permission rp JOIN security.role_definition r USING(role_definition_id) JOIN pg_temp.c2_r x USING(role_code)) <> 48 THEN RAISE EXCEPTION 'C2 inserted links mismatch'; END IF;
 IF EXISTS (SELECT 1 FROM pg_temp.c2_l l WHERE NOT EXISTS (SELECT 1 FROM security.role_permission rp JOIN security.role_definition r USING(role_definition_id) JOIN security.permission_definition p USING(permission_definition_id) WHERE r.role_code=l.role_code AND r.module_code=l.module_code AND p.module_code=l.module_code AND p.resource_code=l.resource_code AND p.action_code=l.action_code AND rp.status='ACTIVE' AND rp.effective_to IS NULL)) THEN RAISE EXCEPTION 'C2 missing exact role link'; END IF;
END;
$verify$;
COMMIT;
