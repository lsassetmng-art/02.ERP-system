-- 099 C2 core storage forward fragment; design source, NOT approved for DB apply.
-- Execute only within the reviewed single transaction after the runtime cutover and explicit DB GO.
-- Source 090/091/094/095 and selected 030/080. Never execute this fragment alone.
SET LOCAL search_path=pg_catalog;
DO $guard$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname='sales') OR to_regnamespace('crm') IS NOT NULL OR to_regnamespace('sfa') IS NOT NULL THEN RAISE EXCEPTION 'C2 schema collision or sales missing'; END IF;
END;
$guard$;
LOCK TABLE sales.sales_quotation, sales.sales_quotation_detail, sales.order_header, sales.order_detail, sales.quotation_order_link, sales.return_header, sales.return_detail, sales.billing_header, sales.billing_detail, billing.invoice, billing.invoice_line, billing.checkout_session, accounting.invoice_period IN ACCESS EXCLUSIVE MODE;
DO $guard$
BEGIN
 IF EXISTS (SELECT 1 FROM sales.sales_quotation LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.sales_quotation'; END IF;
 IF EXISTS (SELECT 1 FROM sales.sales_quotation_detail LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.sales_quotation_detail'; END IF;
 IF EXISTS (SELECT 1 FROM sales.order_header LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.order_header'; END IF;
 IF EXISTS (SELECT 1 FROM sales.order_detail LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.order_detail'; END IF;
 IF EXISTS (SELECT 1 FROM sales.quotation_order_link LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.quotation_order_link'; END IF;
 IF EXISTS (SELECT 1 FROM sales.return_header LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.return_header'; END IF;
 IF EXISTS (SELECT 1 FROM sales.return_detail LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.return_detail'; END IF;
 IF EXISTS (SELECT 1 FROM sales.billing_header LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.billing_header'; END IF;
 IF EXISTS (SELECT 1 FROM sales.billing_detail LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: sales.billing_detail'; END IF;
 IF EXISTS (SELECT 1 FROM billing.invoice LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: billing.invoice'; END IF;
 IF EXISTS (SELECT 1 FROM billing.invoice_line LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: billing.invoice_line'; END IF;
 IF EXISTS (SELECT 1 FROM billing.checkout_session LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: billing.checkout_session'; END IF;
 IF EXISTS (SELECT 1 FROM accounting.invoice_period LIMIT 1) THEN RAISE EXCEPTION 'C2 nonempty migration gate: accounting.invoice_period'; END IF;
END;
$guard$;
CREATE SCHEMA crm;
CREATE SCHEMA sfa;
REVOKE ALL ON SCHEMA crm, sfa FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_account_profile (
  crm_account_profile_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  master_customer_or_partner_id uuid NOT NULL,
  account_owner_reference jsonb CHECK (jsonb_typeof(account_owner_reference)='object'),
  account_status text NOT NULL CHECK (btrim(account_status) <> ''),
  relationship_stage text NOT NULL CHECK (btrim(relationship_stage) <> ''),
  customer_segment_reference jsonb CHECK (jsonb_typeof(customer_segment_reference)='object'),
  industry_or_category text CHECK (btrim(industry_or_category) <> ''),
  account_priority text NOT NULL CHECK (btrim(account_priority) <> ''),
  primary_contact_reference jsonb CHECK (jsonb_typeof(primary_contact_reference)='object'),
  preferred_channel text CHECK (btrim(preferred_channel) <> ''),
  relationship_start_date date,
  relationship_end_date date,
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  relationship_health text NOT NULL CHECK (btrim(relationship_health) <> ''),
  risk_flag boolean NOT NULL,
  dormancy_flag boolean NOT NULL,
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (crm_account_profile_id),
  UNIQUE (company_id, crm_account_profile_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (master_customer_or_partner_id) REFERENCES master_data.master_record (master_record_id),
  UNIQUE (company_id, master_customer_or_partner_id),
  CHECK (account_status IN ('prospect', 'active', 'inactive', 'dormant', 'blocked_for_crm', 'churned', 'merged_reference', 'cancelled', 'superseded')),
  CHECK (relationship_stage IN ('unknown', 'prospecting', 'engaged', 'active_customer', 'growth', 'retention', 'at_risk', 'lost', 'reactivation')),
  CHECK (relationship_health IN ('strong', 'stable', 'watch', 'weak', 'critical')),
  CHECK (relationship_end_date IS NULL OR relationship_start_date IS NULL OR relationship_end_date >= relationship_start_date),
  CHECK (row_version > 0)
);

ALTER TABLE crm.crm_account_profile ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_account_profile FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_account_profile FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_contact_profile (
  crm_contact_profile_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  master_contact_or_person_reference jsonb CHECK (jsonb_typeof(master_contact_or_person_reference)='object'),
  display_name text NOT NULL CHECK (btrim(display_name) <> ''),
  contact_role_or_title text CHECK (btrim(contact_role_or_title) <> ''),
  email_reference jsonb CHECK (jsonb_typeof(email_reference)='object'),
  phone_reference jsonb CHECK (jsonb_typeof(phone_reference)='object'),
  preferred_contact_channel text CHECK (btrim(preferred_contact_channel) <> ''),
  contact_status text NOT NULL CHECK (btrim(contact_status) <> ''),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (crm_contact_profile_id),
  UNIQUE (company_id, crm_contact_profile_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  CHECK (contact_status IN ('active', 'inactive', 'do_not_contact', 'left_company', 'merged_reference', 'cancelled', 'superseded')),
  CHECK (row_version > 0)
);

ALTER TABLE crm.crm_contact_profile ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_contact_profile FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_contact_profile FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_account_contact_relationship (
  account_contact_relationship_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  crm_contact_profile_id uuid NOT NULL,
  relationship_role text NOT NULL CHECK (btrim(relationship_role) <> ''),
  decision_influence_level text CHECK (btrim(decision_influence_level) <> ''),
  effective_from date NOT NULL,
  effective_to date,
  relationship_status text NOT NULL CHECK (btrim(relationship_status) <> ''),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (account_contact_relationship_id),
  UNIQUE (company_id, account_contact_relationship_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  FOREIGN KEY (company_id, crm_contact_profile_id) REFERENCES crm.crm_contact_profile (company_id, crm_contact_profile_id),
  CHECK (effective_to IS NULL OR effective_to >= effective_from),
  CHECK (relationship_status IN ('active', 'inactive', 'ended', 'cancelled', 'superseded'))
);

ALTER TABLE crm.crm_account_contact_relationship ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_account_contact_relationship FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_account_contact_relationship FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_customer_relationship_status (
  relationship_status_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  status_code text NOT NULL CHECK (btrim(status_code) <> ''),
  status_reason text CHECK (btrim(status_reason) <> ''),
  effective_from date NOT NULL,
  effective_to date,
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (relationship_status_id),
  UNIQUE (company_id, relationship_status_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  CHECK (effective_to IS NULL OR effective_to >= effective_from),
  CHECK (status_code IN ('prospective', 'active', 'monitored', 'at_risk', 'recovering', 'dormant', 'closed'))
);

ALTER TABLE crm.crm_customer_relationship_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_customer_relationship_status FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_customer_relationship_status FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_interaction (
  crm_interaction_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  crm_contact_profile_id uuid,
  interaction_type text NOT NULL CHECK (btrim(interaction_type) <> ''),
  interaction_channel text NOT NULL CHECK (btrim(interaction_channel) <> ''),
  interaction_at timestamptz NOT NULL,
  interaction_summary text NOT NULL CHECK (btrim(interaction_summary) <> ''),
  interaction_outcome text NOT NULL CHECK (btrim(interaction_outcome) <> ''),
  related_campaign_or_promotion_reference jsonb CHECK (jsonb_typeof(related_campaign_or_promotion_reference)='object'),
  related_lead_or_opportunity_reference jsonb CHECK (jsonb_typeof(related_lead_or_opportunity_reference)='object'),
  next_action_reference jsonb CHECK (jsonb_typeof(next_action_reference)='object'),
  recorded_by jsonb NOT NULL CHECK (jsonb_typeof(recorded_by)='object'),
  predecessor_interaction_id uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (crm_interaction_id),
  UNIQUE (company_id, crm_interaction_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  FOREIGN KEY (company_id, crm_contact_profile_id) REFERENCES crm.crm_contact_profile (company_id, crm_contact_profile_id),
  UNIQUE (company_id, crm_account_profile_id, crm_interaction_id),
  FOREIGN KEY (company_id, crm_account_profile_id, predecessor_interaction_id) REFERENCES crm.crm_interaction (company_id, crm_account_profile_id, crm_interaction_id),
  CHECK (predecessor_interaction_id IS NULL OR predecessor_interaction_id<>crm_interaction_id)
);

ALTER TABLE crm.crm_interaction ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_interaction FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_interaction FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_followup_plan (
  crm_followup_plan_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  plan_title text NOT NULL CHECK (btrim(plan_title) <> ''),
  plan_purpose text NOT NULL CHECK (btrim(plan_purpose) <> ''),
  due_at timestamptz NOT NULL,
  owner_reference jsonb NOT NULL CHECK (jsonb_typeof(owner_reference)='object'),
  followup_status text NOT NULL CHECK (btrim(followup_status) <> ''),
  completion_note text CHECK (btrim(completion_note) <> ''),
  completed_at timestamptz,
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (crm_followup_plan_id),
  UNIQUE (company_id, crm_followup_plan_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  CHECK (followup_status IN ('open', 'in_progress', 'completed', 'cancelled')),
  CHECK (followup_status <> 'completed' OR completed_at IS NOT NULL),
  CHECK (row_version > 0)
);

ALTER TABLE crm.crm_followup_plan ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_followup_plan FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_followup_plan FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_account_note (
  crm_account_note_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  note_category text NOT NULL CHECK (btrim(note_category) <> ''),
  note_title text NOT NULL CHECK (btrim(note_title) <> ''),
  note_body text NOT NULL CHECK (btrim(note_body) <> ''),
  visibility_scope text NOT NULL CHECK (btrim(visibility_scope) <> ''),
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  row_version bigint NOT NULL CHECK (row_version>=0),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (crm_account_note_id),
  UNIQUE (company_id, crm_account_note_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  CHECK (row_version > 0)
);

ALTER TABLE crm.crm_account_note ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_account_note FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_account_note FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.sfa_lead (
  lead_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  lead_source_type text NOT NULL CHECK (btrim(lead_source_type) <> ''),
  source_reference jsonb CHECK (jsonb_typeof(source_reference)='object'),
  master_customer_or_partner_reference uuid,
  crm_account_profile_id uuid,
  crm_contact_profile_id uuid,
  lead_name_or_summary text NOT NULL CHECK (btrim(lead_name_or_summary) <> ''),
  product_or_service_interest uuid[] CHECK (array_position(product_or_service_interest, NULL::uuid) IS NULL),
  estimated_need_date date,
  lead_score numeric CHECK (lead_score NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(lead_score) <= 12 AND length(regexp_replace(regexp_replace(abs(lead_score)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  lead_status text NOT NULL CHECK (btrim(lead_status) <> ''),
  assigned_sales_owner jsonb CHECK (jsonb_typeof(assigned_sales_owner)='object'),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  lead_number text NOT NULL CHECK (btrim(lead_number) <> ''),
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (lead_id),
  UNIQUE (company_id, lead_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (master_customer_or_partner_reference) REFERENCES master_data.master_record (master_record_id),
  UNIQUE (company_id, lead_number),
  CHECK (lead_status IN ('new', 'assigned', 'contacted', 'qualification_pending', 'qualified', 'disqualified', 'converted_to_opportunity', 'nurturing', 'cancelled', 'superseded')),
  CHECK (row_version > 0)
);

ALTER TABLE sfa.sfa_lead ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.sfa_lead FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.sfa_lead FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.sfa_lead_qualification (
  lead_qualification_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  lead_id uuid NOT NULL,
  qualification_method text NOT NULL CHECK (btrim(qualification_method) <> ''),
  qualification_status text NOT NULL CHECK (btrim(qualification_status) <> ''),
  need_summary text CHECK (btrim(need_summary) <> ''),
  budget_signal jsonb CHECK (jsonb_typeof(budget_signal)='object'),
  authority_signal jsonb CHECK (jsonb_typeof(authority_signal)='object'),
  timing_signal jsonb CHECK (jsonb_typeof(timing_signal)='object'),
  fit_score numeric CHECK (fit_score NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(fit_score) <= 12 AND length(regexp_replace(regexp_replace(abs(fit_score)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  disqualification_reason text CHECK (btrim(disqualification_reason) <> ''),
  qualified_at timestamptz,
  qualified_by_or_system_actor jsonb NOT NULL CHECK (jsonb_typeof(qualified_by_or_system_actor)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (lead_qualification_id),
  UNIQUE (company_id, lead_qualification_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, lead_id) REFERENCES sfa.sfa_lead (company_id, lead_id),
  CHECK (qualification_status IN ('pending', 'qualified', 'disqualified', 'needs_nurture', 'returned_to_crm', 'cancelled', 'superseded')),
  CHECK (qualification_status<>'qualified' OR qualified_at IS NOT NULL)
);

ALTER TABLE sfa.sfa_lead_qualification ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.sfa_lead_qualification FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.sfa_lead_qualification FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.sfa_opportunity (
  opportunity_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  lead_id uuid,
  master_customer_or_partner_reference uuid,
  crm_account_profile_id uuid,
  opportunity_name text NOT NULL CHECK (btrim(opportunity_name) <> ''),
  opportunity_type text NOT NULL CHECK (btrim(opportunity_type) <> ''),
  opportunity_stage text NOT NULL CHECK (btrim(opportunity_stage) <> ''),
  opportunity_status text NOT NULL CHECK (btrim(opportunity_status) <> ''),
  estimated_amount numeric NOT NULL CHECK (estimated_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(estimated_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(estimated_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  probability_percent numeric NOT NULL CHECK (probability_percent NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(probability_percent) <= 12 AND length(regexp_replace(regexp_replace(abs(probability_percent)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  expected_close_date date,
  product_or_service_scope uuid[] NOT NULL CHECK (array_position(product_or_service_scope, NULL::uuid) IS NULL),
  sales_owner_reference jsonb NOT NULL CHECK (jsonb_typeof(sales_owner_reference)='object'),
  competitor_reference jsonb CHECK (jsonb_typeof(competitor_reference)='object'),
  quote_request_reference jsonb CHECK (jsonb_typeof(quote_request_reference)='object'),
  converted_quote_reference jsonb CHECK (jsonb_typeof(converted_quote_reference)='object'),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  opportunity_number text NOT NULL CHECK (btrim(opportunity_number) <> ''),
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (opportunity_id),
  UNIQUE (company_id, opportunity_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, lead_id) REFERENCES sfa.sfa_lead (company_id, lead_id),
  FOREIGN KEY (master_customer_or_partner_reference) REFERENCES master_data.master_record (master_record_id),
  UNIQUE (company_id, opportunity_number),
  UNIQUE (company_id, lead_id),
  CHECK (opportunity_stage IN ('prospecting', 'qualification', 'needs_analysis', 'proposal_preparation', 'quote_requested', 'quote_issued', 'negotiation', 'verbal_commit', 'closed_won', 'closed_lost', 'cancelled', 'superseded')),
  CHECK (opportunity_status IN ('open', 'on_hold', 'won', 'lost', 'cancelled', 'superseded')),
  CHECK (estimated_amount >= 0),
  CHECK (probability_percent BETWEEN 0 AND 100),
  CHECK (row_version > 0),
  CHECK ((opportunity_stage='closed_won' AND opportunity_status='won') OR (opportunity_stage='closed_lost' AND opportunity_status='lost') OR (opportunity_stage='cancelled' AND opportunity_status='cancelled') OR (opportunity_stage='superseded' AND opportunity_status='superseded') OR (opportunity_stage NOT IN ('closed_won','closed_lost','cancelled','superseded') AND opportunity_status IN ('open','on_hold')))
);

ALTER TABLE sfa.sfa_opportunity ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.sfa_opportunity FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.sfa_opportunity FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.sfa_opportunity_stage_history (
  opportunity_stage_history_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  opportunity_id uuid NOT NULL,
  from_stage text CHECK (btrim(from_stage) <> ''),
  to_stage text NOT NULL CHECK (btrim(to_stage) <> ''),
  changed_at timestamptz NOT NULL,
  changed_by jsonb NOT NULL CHECK (jsonb_typeof(changed_by)='object'),
  change_reason text CHECK (btrim(change_reason) <> ''),
  probability_before numeric CHECK (probability_before NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(probability_before) <= 12 AND length(regexp_replace(regexp_replace(abs(probability_before)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  probability_after numeric CHECK (probability_after NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(probability_after) <= 12 AND length(regexp_replace(regexp_replace(abs(probability_after)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  amount_before numeric CHECK (amount_before NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(amount_before) <= 12 AND length(regexp_replace(regexp_replace(abs(amount_before)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  amount_after numeric CHECK (amount_after NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(amount_after) <= 12 AND length(regexp_replace(regexp_replace(abs(amount_after)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  predecessor_history_id uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (opportunity_stage_history_id),
  UNIQUE (company_id, opportunity_stage_history_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, opportunity_id) REFERENCES sfa.sfa_opportunity (company_id, opportunity_id),
  CHECK (from_stage IN ('prospecting', 'qualification', 'needs_analysis', 'proposal_preparation', 'quote_requested', 'quote_issued', 'negotiation', 'verbal_commit', 'closed_won', 'closed_lost', 'cancelled', 'superseded')),
  CHECK (to_stage IN ('prospecting', 'qualification', 'needs_analysis', 'proposal_preparation', 'quote_requested', 'quote_issued', 'negotiation', 'verbal_commit', 'closed_won', 'closed_lost', 'cancelled', 'superseded')),
  CHECK (probability_before BETWEEN 0 AND 100),
  CHECK (probability_after BETWEEN 0 AND 100),
  CHECK (amount_before >= 0),
  CHECK (amount_after >= 0),
  UNIQUE (company_id, opportunity_id, opportunity_stage_history_id),
  FOREIGN KEY (company_id, opportunity_id, predecessor_history_id) REFERENCES sfa.sfa_opportunity_stage_history (company_id, opportunity_id, opportunity_stage_history_id),
  CHECK (predecessor_history_id IS NULL OR predecessor_history_id<>opportunity_stage_history_id)
);

ALTER TABLE sfa.sfa_opportunity_stage_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.sfa_opportunity_stage_history FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.sfa_opportunity_stage_history FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.sfa_sales_activity (
  sales_activity_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  lead_id uuid,
  opportunity_id uuid,
  crm_account_profile_id uuid,
  activity_type text NOT NULL CHECK (btrim(activity_type) <> ''),
  activity_channel text NOT NULL CHECK (btrim(activity_channel) <> ''),
  activity_status text NOT NULL CHECK (btrim(activity_status) <> ''),
  scheduled_at timestamptz,
  completed_at timestamptz,
  activity_summary text NOT NULL CHECK (btrim(activity_summary) <> ''),
  outcome_summary text CHECK (btrim(outcome_summary) <> ''),
  next_action jsonb CHECK (jsonb_typeof(next_action)='object'),
  sales_owner_reference jsonb NOT NULL CHECK (jsonb_typeof(sales_owner_reference)='object'),
  predecessor_activity_id uuid,
  subject text CHECK (btrim(subject) <> ''),
  note text CHECK (btrim(note) <> ''),
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (sales_activity_id),
  UNIQUE (company_id, sales_activity_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, lead_id) REFERENCES sfa.sfa_lead (company_id, lead_id),
  FOREIGN KEY (company_id, opportunity_id) REFERENCES sfa.sfa_opportunity (company_id, opportunity_id),
  CHECK (activity_status IN ('planned', 'in_progress', 'completed', 'cancelled', 'no_show', 'rescheduled', 'superseded')),
  CHECK (lead_id IS NOT NULL OR opportunity_id IS NOT NULL OR crm_account_profile_id IS NOT NULL),
  CHECK (activity_status <> 'completed' OR completed_at IS NOT NULL),
  FOREIGN KEY (company_id, predecessor_activity_id) REFERENCES sfa.sfa_sales_activity (company_id, sales_activity_id),
  CHECK (predecessor_activity_id IS NULL OR predecessor_activity_id<>sales_activity_id),
  CHECK (row_version > 0)
);

ALTER TABLE sfa.sfa_sales_activity ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.sfa_sales_activity FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.sfa_sales_activity FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.sfa_next_action (
  sfa_next_action_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  lead_id uuid,
  opportunity_id uuid,
  action_type text NOT NULL CHECK (btrim(action_type) <> ''),
  action_title text NOT NULL CHECK (btrim(action_title) <> ''),
  due_at timestamptz NOT NULL,
  owner_reference jsonb NOT NULL CHECK (jsonb_typeof(owner_reference)='object'),
  action_status text NOT NULL CHECK (btrim(action_status) <> ''),
  completion_note text CHECK (btrim(completion_note) <> ''),
  completed_at timestamptz,
  row_version bigint NOT NULL CHECK (row_version>=0),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (sfa_next_action_id),
  UNIQUE (company_id, sfa_next_action_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, lead_id) REFERENCES sfa.sfa_lead (company_id, lead_id),
  FOREIGN KEY (company_id, opportunity_id) REFERENCES sfa.sfa_opportunity (company_id, opportunity_id),
  CHECK (lead_id IS NOT NULL OR opportunity_id IS NOT NULL),
  CHECK (action_status IN ('open', 'in_progress', 'completed', 'cancelled')),
  CHECK (action_status <> 'completed' OR completed_at IS NOT NULL),
  CHECK (row_version > 0)
);

ALTER TABLE sfa.sfa_next_action ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.sfa_next_action FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.sfa_next_action FROM PUBLIC, anon, authenticated, service_role;

ALTER TABLE sales.sales_quotation
  ADD COLUMN quote_uuid uuid NOT NULL,
  ADD COLUMN crm_account_profile_id uuid,
  ADD COLUMN opportunity_id uuid,
  ADD COLUMN quote_status text NOT NULL CHECK (btrim(quote_status) <> ''),
  ADD COLUMN valid_from date NOT NULL,
  ADD COLUMN valid_until date NOT NULL,
  ADD COLUMN currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  ADD COLUMN price_condition_reference_set jsonb NOT NULL CHECK (jsonb_typeof(price_condition_reference_set)='array'),
  ADD COLUMN discount_condition_reference_set jsonb CHECK (jsonb_typeof(discount_condition_reference_set)='array'),
  ADD COLUMN promotion_reference_set jsonb CHECK (jsonb_typeof(promotion_reference_set)='array'),
  ADD COLUMN commercial_terms_reference jsonb NOT NULL CHECK (jsonb_typeof(commercial_terms_reference)='object'),
  ADD COLUMN approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  ADD COLUMN latest_revision_no integer NOT NULL CHECK (latest_revision_no>0),
  ADD COLUMN accepted_revision_no integer CHECK (accepted_revision_no>0),
  ADD COLUMN issue_due_date date,
  ADD COLUMN updated_at timestamptz NOT NULL,
  ADD COLUMN lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  ADD COLUMN row_version bigint NOT NULL CHECK (row_version>=0),
  ADD UNIQUE (quote_uuid),
  ADD UNIQUE (company_id, quote_uuid),
  ADD UNIQUE (company_id, sales_quotation_id),
  ADD CHECK (row_version > 0),
  ADD CHECK (quote_status IN ('draft', 'pricing_review', 'approval_pending', 'approved', 'issued', 'revised', 'accepted_by_customer', 'rejected_by_customer', 'expired', 'converted_to_order', 'cancelled', 'superseded')),
  ADD CHECK (valid_until >= valid_from);

ALTER TABLE sales.sales_quotation ALTER COLUMN quote_uuid SET DEFAULT gen_random_uuid();

CREATE TABLE sales.quote_revision (
  revision_uuid uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  sales_quotation_id bigint NOT NULL,
  revision_no integer NOT NULL CHECK (revision_no>0),
  revision_status text NOT NULL CHECK (btrim(revision_status) <> ''),
  revision_reason text CHECK (btrim(revision_reason) <> ''),
  created_at timestamptz NOT NULL,
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  subtotal_amount numeric NOT NULL CHECK (subtotal_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(subtotal_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(subtotal_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  total_amount numeric NOT NULL CHECK (total_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(total_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(total_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  predecessor_revision_no integer CHECK (predecessor_revision_no>0),
  commercial_snapshot_id uuid NOT NULL,
  customer_display_name_snapshot text NOT NULL CHECK (btrim(customer_display_name_snapshot) <> ''),
  currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  valid_from date NOT NULL,
  valid_until date NOT NULL,
  commercial_terms_reference jsonb NOT NULL CHECK (jsonb_typeof(commercial_terms_reference)='object'),
  price_condition_reference_set jsonb NOT NULL CHECK (jsonb_typeof(price_condition_reference_set)='array'),
  discount_condition_reference_set jsonb CHECK (jsonb_typeof(discount_condition_reference_set)='array'),
  promotion_reference_set jsonb CHECK (jsonb_typeof(promotion_reference_set)='array'),
  issue_ready_flag boolean NOT NULL,
  issue_ready_reason text CHECK (btrim(issue_ready_reason) <> ''),
  approval_request_id uuid,
  approval_status_snapshot text CHECK (btrim(approval_status_snapshot) <> ''),
  pricing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(pricing_policy_reference)='object'),
  tax_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(tax_policy_reference)='object'),
  rounding_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(rounding_policy_reference)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (revision_uuid),
  UNIQUE (company_id, revision_uuid),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  UNIQUE (company_id, sales_quotation_id, revision_no),
  FOREIGN KEY (company_id, sales_quotation_id) REFERENCES sales.sales_quotation (company_id, sales_quotation_id),
  FOREIGN KEY (company_id, sales_quotation_id, predecessor_revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no),
  CHECK (predecessor_revision_no IS NULL OR predecessor_revision_no < revision_no),
  CHECK (revision_no=1 OR revision_reason IS NOT NULL),
  CHECK (revision_status IN ('working', 'review_pending', 'issue_ready', 'issued_snapshot', 'superseded')),
  CHECK (commercial_snapshot_id=revision_uuid),
  CHECK (valid_until>=valid_from)
);

ALTER TABLE sales.quote_revision ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.quote_revision FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.quote_revision FROM PUBLIC, anon, authenticated, service_role;

ALTER TABLE sales.sales_quotation ADD FOREIGN KEY (company_id, sales_quotation_id, latest_revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sales.sales_quotation ADD FOREIGN KEY (company_id, sales_quotation_id, accepted_revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sales.sales_quotation_detail
  ADD COLUMN quote_line_uuid uuid NOT NULL,
  ADD COLUMN company_id uuid NOT NULL,
  ADD COLUMN revision_no integer NOT NULL CHECK (revision_no>0),
  ADD COLUMN predecessor_line_uuid uuid,
  ADD COLUMN lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  ADD COLUMN uom_record_id uuid NOT NULL,
  ADD COLUMN base_price_condition_reference jsonb CHECK (jsonb_typeof(base_price_condition_reference)='object'),
  ADD COLUMN applied_discount_reference_set jsonb CHECK (jsonb_typeof(applied_discount_reference_set)='array'),
  ADD COLUMN applied_promotion_reference_set jsonb CHECK (jsonb_typeof(applied_promotion_reference_set)='array'),
  ADD COLUMN quoted_line_amount numeric CHECK (quoted_line_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(quoted_line_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(quoted_line_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  ADD COLUMN requested_delivery_date date,
  ADD COLUMN fulfillment_note text CHECK (btrim(fulfillment_note) <> ''),
  ADD COLUMN line_status text NOT NULL CHECK (btrim(line_status) <> ''),
  ADD COLUMN item_code_snapshot text NOT NULL CHECK (btrim(item_code_snapshot) <> ''),
  ADD COLUMN item_name_snapshot text NOT NULL CHECK (btrim(item_name_snapshot) <> ''),
  ADD COLUMN uom_code_snapshot text NOT NULL CHECK (btrim(uom_code_snapshot) <> ''),
  ADD COLUMN discount_amount numeric CHECK (discount_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(discount_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(discount_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN line_subtotal numeric CHECK (line_subtotal NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(line_subtotal) <= 12 AND length(regexp_replace(regexp_replace(abs(line_subtotal)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN tax_category_snapshot text CHECK (btrim(tax_category_snapshot) <> ''),
  ADD COLUMN tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN line_total numeric CHECK (line_total NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(line_total) <= 12 AND length(regexp_replace(regexp_replace(abs(line_total)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN note text CHECK (btrim(note) <> ''),
  ADD UNIQUE (quote_line_uuid),
  ADD UNIQUE (company_id, quote_line_uuid),
  ADD UNIQUE (company_id, quotation_id, revision_no, line_no),
  ADD UNIQUE (company_id, quotation_id, quote_line_uuid),
  ADD FOREIGN KEY (company_id, quotation_id) REFERENCES sales.sales_quotation (company_id, sales_quotation_id),
  ADD FOREIGN KEY (company_id, quotation_id, revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no),
  ADD FOREIGN KEY (company_id, quotation_id, predecessor_line_uuid) REFERENCES sales.sales_quotation_detail (company_id, quotation_id, quote_line_uuid),
  ADD CHECK (predecessor_line_uuid IS NULL OR predecessor_line_uuid <> quote_line_uuid),
  ADD FOREIGN KEY (uom_record_id) REFERENCES master_data.unit_of_measure (master_record_id),
  ADD CHECK (qty > 0),
  ADD CHECK (line_status IN ('draft', 'priced', 'approved', 'issued', 'accepted', 'rejected', 'converted_to_order', 'cancelled', 'superseded'));

ALTER TABLE sales.sales_quotation_detail ALTER COLUMN quote_line_uuid SET DEFAULT gen_random_uuid();

ALTER TABLE sales.order_header
  ADD COLUMN order_uuid uuid NOT NULL,
  ADD COLUMN order_status text NOT NULL CHECK (btrim(order_status) <> ''),
  ADD COLUMN authorized_order_basis_id uuid,
  ADD COLUMN requested_delivery_date date,
  ADD COLUMN currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  ADD COLUMN fulfillment_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(fulfillment_policy_reference)='object'),
  ADD COLUMN billing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(billing_policy_reference)='object'),
  ADD COLUMN payment_terms_reference jsonb CHECK (jsonb_typeof(payment_terms_reference)='object'),
  ADD COLUMN ship_to_location_reference jsonb NOT NULL CHECK (jsonb_typeof(ship_to_location_reference)='object'),
  ADD COLUMN bill_to_reference jsonb NOT NULL CHECK (jsonb_typeof(bill_to_reference)='object'),
  ADD COLUMN updated_at timestamptz NOT NULL,
  ADD COLUMN updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  ADD COLUMN lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  ADD COLUMN latest_revision_no integer NOT NULL CHECK (latest_revision_no>0),
  ADD COLUMN source_type text NOT NULL CHECK (btrim(source_type) <> ''),
  ADD COLUMN row_version bigint NOT NULL CHECK (row_version>=0),
  ADD UNIQUE (order_uuid),
  ADD UNIQUE (company_id, order_uuid),
  ADD UNIQUE (company_id, order_id),
  ADD CHECK (row_version > 0),
  ADD CHECK (order_status IN ('draft', 'validation_pending', 'accepted', 'allocation_requested', 'partially_allocated', 'allocated', 'fulfillment_requested', 'partially_fulfilled', 'fulfilled', 'partially_delivered', 'delivered', 'billing_requested', 'billed', 'closed', 'cancelled', 'superseded')),
  ADD UNIQUE (company_id, authorized_order_basis_id);

ALTER TABLE sales.order_header ALTER COLUMN order_uuid SET DEFAULT gen_random_uuid();

CREATE TABLE sales.order_revision (
  revision_uuid uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  order_id bigint NOT NULL,
  revision_no integer NOT NULL CHECK (revision_no>0),
  revision_status text NOT NULL CHECK (btrim(revision_status) <> ''),
  revision_reason text CHECK (btrim(revision_reason) <> ''),
  created_at timestamptz NOT NULL,
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  subtotal_amount numeric NOT NULL CHECK (subtotal_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(subtotal_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(subtotal_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  total_amount numeric NOT NULL CHECK (total_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(total_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(total_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  predecessor_revision_no integer CHECK (predecessor_revision_no>0),
  customer_id uuid NOT NULL,
  currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  ship_to_location_reference jsonb NOT NULL CHECK (jsonb_typeof(ship_to_location_reference)='object'),
  bill_to_reference jsonb NOT NULL CHECK (jsonb_typeof(bill_to_reference)='object'),
  payment_terms_reference jsonb CHECK (jsonb_typeof(payment_terms_reference)='object'),
  fulfillment_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(fulfillment_policy_reference)='object'),
  billing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(billing_policy_reference)='object'),
  source_authorized_order_basis_id uuid,
  approval_request_id uuid,
  approval_status_snapshot text CHECK (btrim(approval_status_snapshot) <> ''),
  tax_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(tax_policy_reference)='object'),
  rounding_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(rounding_policy_reference)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (revision_uuid),
  UNIQUE (company_id, revision_uuid),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  UNIQUE (company_id, order_id, revision_no),
  FOREIGN KEY (company_id, order_id) REFERENCES sales.order_header (company_id, order_id),
  FOREIGN KEY (company_id, order_id, predecessor_revision_no) REFERENCES sales.order_revision (company_id, order_id, revision_no),
  CHECK (predecessor_revision_no IS NULL OR predecessor_revision_no < revision_no),
  CHECK (revision_no=1 OR revision_reason IS NOT NULL),
  CHECK (revision_status IN ('working', 'confirmed_snapshot', 'superseded')),
  FOREIGN KEY (customer_id) REFERENCES master_data.customer_core (master_record_id)
);

ALTER TABLE sales.order_revision ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.order_revision FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.order_revision FROM PUBLIC, anon, authenticated, service_role;

ALTER TABLE sales.order_header ADD FOREIGN KEY (company_id, order_id, latest_revision_no) REFERENCES sales.order_revision (company_id, order_id, revision_no) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sales.order_detail
  ADD COLUMN order_line_uuid uuid NOT NULL,
  ADD COLUMN company_id uuid NOT NULL,
  ADD COLUMN revision_no integer NOT NULL CHECK (revision_no>0),
  ADD COLUMN line_no integer NOT NULL CHECK (line_no>0),
  ADD COLUMN predecessor_line_uuid uuid,
  ADD COLUMN lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  ADD COLUMN uom_record_id uuid NOT NULL,
  ADD COLUMN agreed_price_basis jsonb NOT NULL CHECK (jsonb_typeof(agreed_price_basis)='object'),
  ADD COLUMN requested_delivery_date date,
  ADD COLUMN fulfillment_location_preference jsonb CHECK (jsonb_typeof(fulfillment_location_preference)='object'),
  ADD COLUMN line_status text NOT NULL CHECK (btrim(line_status) <> ''),
  ADD COLUMN inventory_requirement_flag boolean NOT NULL,
  ADD COLUMN warehouse_fulfillment_required_flag boolean NOT NULL,
  ADD COLUMN logistics_required_flag boolean NOT NULL,
  ADD COLUMN billing_required_flag boolean NOT NULL,
  ADD COLUMN unit_price numeric NOT NULL CHECK (unit_price NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(unit_price) <= 12 AND length(regexp_replace(regexp_replace(abs(unit_price)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN requested_ship_date date,
  ADD COLUMN warehouse_preference_id uuid,
  ADD COLUMN item_code_snapshot text NOT NULL CHECK (btrim(item_code_snapshot) <> ''),
  ADD COLUMN item_name_snapshot text NOT NULL CHECK (btrim(item_name_snapshot) <> ''),
  ADD COLUMN uom_code_snapshot text NOT NULL CHECK (btrim(uom_code_snapshot) <> ''),
  ADD COLUMN discount_amount numeric CHECK (discount_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(discount_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(discount_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN line_subtotal numeric CHECK (line_subtotal NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(line_subtotal) <= 12 AND length(regexp_replace(regexp_replace(abs(line_subtotal)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN tax_category_snapshot text CHECK (btrim(tax_category_snapshot) <> ''),
  ADD COLUMN tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN line_total numeric CHECK (line_total NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(line_total) <= 12 AND length(regexp_replace(regexp_replace(abs(line_total)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN note text CHECK (btrim(note) <> ''),
  ADD UNIQUE (order_line_uuid),
  ADD UNIQUE (company_id, order_line_uuid),
  ADD UNIQUE (company_id, order_id, revision_no, line_no),
  ADD UNIQUE (company_id, order_id, order_line_uuid),
  ADD FOREIGN KEY (company_id, order_id) REFERENCES sales.order_header (company_id, order_id),
  ADD FOREIGN KEY (company_id, order_id, revision_no) REFERENCES sales.order_revision (company_id, order_id, revision_no),
  ADD FOREIGN KEY (company_id, order_id, predecessor_line_uuid) REFERENCES sales.order_detail (company_id, order_id, order_line_uuid),
  ADD CHECK (predecessor_line_uuid IS NULL OR predecessor_line_uuid <> order_line_uuid),
  ADD FOREIGN KEY (uom_record_id) REFERENCES master_data.unit_of_measure (master_record_id),
  ADD CHECK (ordered_qty > 0),
  ADD CHECK (line_status IN ('accepted', 'allocation_requested', 'allocated', 'short', 'fulfillment_requested', 'picked', 'shipped', 'delivered', 'billing_requested', 'billed', 'closed', 'cancelled', 'superseded'));

ALTER TABLE sales.order_detail ALTER COLUMN order_line_uuid SET DEFAULT gen_random_uuid();

ALTER TABLE sales.billing_header
  ADD COLUMN invoice_uuid uuid NOT NULL,
  ADD COLUMN invoice_status text NOT NULL CHECK (btrim(invoice_status) <> ''),
  ADD COLUMN due_date date,
  ADD COLUMN currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  ADD COLUMN source_invoice_request_reference jsonb CHECK (jsonb_typeof(source_invoice_request_reference)='object'),
  ADD COLUMN source_delivery_evidence_reference jsonb CHECK (jsonb_typeof(source_delivery_evidence_reference)='object'),
  ADD COLUMN subtotal_amount numeric NOT NULL CHECK (subtotal_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(subtotal_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(subtotal_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN billing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(billing_policy_reference)='object'),
  ADD COLUMN payment_terms_reference jsonb CHECK (jsonb_typeof(payment_terms_reference)='object'),
  ADD COLUMN updated_at timestamptz NOT NULL,
  ADD COLUMN updated_by jsonb NOT NULL CHECK (jsonb_typeof(updated_by)='object'),
  ADD COLUMN lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  ADD COLUMN latest_revision_no integer NOT NULL CHECK (latest_revision_no>0),
  ADD COLUMN bill_to_reference jsonb NOT NULL CHECK (jsonb_typeof(bill_to_reference)='object'),
  ADD COLUMN row_version bigint NOT NULL CHECK (row_version>=0),
  ADD UNIQUE (invoice_uuid),
  ADD UNIQUE (company_id, invoice_uuid),
  ADD UNIQUE (company_id, billing_id),
  ADD CHECK (row_version > 0),
  ADD CHECK (invoice_status IN ('draft', 'validation_pending', 'issued', 'sent', 'partially_paid', 'paid', 'disputed', 'adjusted', 'cancelled', 'credited', 'closed', 'superseded'));

ALTER TABLE sales.billing_header ALTER COLUMN invoice_uuid SET DEFAULT gen_random_uuid();

CREATE TABLE sales.billing_revision (
  revision_uuid uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  billing_id bigint NOT NULL,
  revision_no integer NOT NULL CHECK (revision_no>0),
  revision_status text NOT NULL CHECK (btrim(revision_status) <> ''),
  revision_reason text CHECK (btrim(revision_reason) <> ''),
  created_at timestamptz NOT NULL,
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  subtotal_amount numeric NOT NULL CHECK (subtotal_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(subtotal_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(subtotal_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  total_amount numeric NOT NULL CHECK (total_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(total_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(total_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  predecessor_revision_no integer CHECK (predecessor_revision_no>0),
  customer_id uuid NOT NULL,
  customer_display_name_snapshot text NOT NULL CHECK (btrim(customer_display_name_snapshot) <> ''),
  bill_to_reference jsonb NOT NULL CHECK (jsonb_typeof(bill_to_reference)='object'),
  invoice_date date NOT NULL,
  due_date date,
  currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  billing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(billing_policy_reference)='object'),
  payment_terms_reference jsonb CHECK (jsonb_typeof(payment_terms_reference)='object'),
  tax_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(tax_policy_reference)='object'),
  rounding_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(rounding_policy_reference)='object'),
  approval_request_id uuid,
  approval_status_snapshot text CHECK (btrim(approval_status_snapshot) <> ''),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (revision_uuid),
  UNIQUE (company_id, revision_uuid),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  UNIQUE (company_id, billing_id, revision_no),
  FOREIGN KEY (company_id, billing_id) REFERENCES sales.billing_header (company_id, billing_id),
  FOREIGN KEY (company_id, billing_id, predecessor_revision_no) REFERENCES sales.billing_revision (company_id, billing_id, revision_no),
  CHECK (predecessor_revision_no IS NULL OR predecessor_revision_no < revision_no),
  CHECK (revision_no=1 OR revision_reason IS NOT NULL),
  CHECK (revision_status IN ('working', 'issue_ready', 'issued_snapshot', 'superseded')),
  FOREIGN KEY (customer_id) REFERENCES master_data.customer_core (master_record_id)
);

ALTER TABLE sales.billing_revision ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.billing_revision FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.billing_revision FROM PUBLIC, anon, authenticated, service_role;

ALTER TABLE sales.billing_header ADD FOREIGN KEY (company_id, billing_id, latest_revision_no) REFERENCES sales.billing_revision (company_id, billing_id, revision_no) DEFERRABLE INITIALLY DEFERRED;

ALTER TABLE sales.billing_detail
  ADD COLUMN invoice_line_uuid uuid NOT NULL,
  ADD COLUMN company_id uuid NOT NULL,
  ADD COLUMN revision_no integer NOT NULL CHECK (revision_no>0),
  ADD COLUMN line_no integer NOT NULL CHECK (line_no>0),
  ADD COLUMN predecessor_line_uuid uuid,
  ADD COLUMN lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  ADD COLUMN order_line_uuid uuid,
  ADD COLUMN uom_record_id uuid NOT NULL,
  ADD COLUMN unit_price_basis jsonb NOT NULL CHECK (jsonb_typeof(unit_price_basis)='object'),
  ADD COLUMN tax_condition_reference jsonb CHECK (jsonb_typeof(tax_condition_reference)='object'),
  ADD COLUMN delivery_reference jsonb CHECK (jsonb_typeof(delivery_reference)='object'),
  ADD COLUMN milestone_reference jsonb CHECK (jsonb_typeof(milestone_reference)='object'),
  ADD COLUMN line_status text NOT NULL CHECK (btrim(line_status) <> ''),
  ADD COLUMN unit_price numeric NOT NULL CHECK (unit_price NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(unit_price) <= 12 AND length(regexp_replace(regexp_replace(abs(unit_price)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN source_module text NOT NULL CHECK (btrim(source_module) <> ''),
  ADD COLUMN source_reference_id text NOT NULL CHECK (btrim(source_reference_id) <> ''),
  ADD COLUMN consumption_id uuid,
  ADD COLUMN adjustment_id uuid,
  ADD COLUMN item_code_snapshot text NOT NULL CHECK (btrim(item_code_snapshot) <> ''),
  ADD COLUMN item_name_snapshot text NOT NULL CHECK (btrim(item_name_snapshot) <> ''),
  ADD COLUMN uom_code_snapshot text NOT NULL CHECK (btrim(uom_code_snapshot) <> ''),
  ADD COLUMN discount_amount numeric CHECK (discount_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(discount_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(discount_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN line_subtotal numeric CHECK (line_subtotal NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(line_subtotal) <= 12 AND length(regexp_replace(regexp_replace(abs(line_subtotal)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN tax_category_snapshot text CHECK (btrim(tax_category_snapshot) <> ''),
  ADD COLUMN tax_amount numeric CHECK (tax_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(tax_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(tax_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN line_total numeric CHECK (line_total NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(line_total) <= 12 AND length(regexp_replace(regexp_replace(abs(line_total)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  ADD COLUMN note text CHECK (btrim(note) <> ''),
  ADD UNIQUE (invoice_line_uuid),
  ADD UNIQUE (company_id, invoice_line_uuid),
  ADD UNIQUE (company_id, billing_id, revision_no, line_no),
  ADD UNIQUE (company_id, billing_id, invoice_line_uuid),
  ADD FOREIGN KEY (company_id, billing_id) REFERENCES sales.billing_header (company_id, billing_id),
  ADD FOREIGN KEY (company_id, billing_id, revision_no) REFERENCES sales.billing_revision (company_id, billing_id, revision_no),
  ADD FOREIGN KEY (company_id, billing_id, predecessor_line_uuid) REFERENCES sales.billing_detail (company_id, billing_id, invoice_line_uuid),
  ADD CHECK (predecessor_line_uuid IS NULL OR predecessor_line_uuid <> invoice_line_uuid),
  ADD FOREIGN KEY (uom_record_id) REFERENCES master_data.unit_of_measure (master_record_id),
  ADD CHECK (qty > 0),
  ADD CHECK (line_status IN ('draft', 'issued', 'adjusted', 'credited', 'cancelled', 'closed')),
  ADD CHECK ((consumption_id IS NOT NULL)::integer + (adjustment_id IS NOT NULL)::integer = 1),
  ADD UNIQUE (company_id, consumption_id);

ALTER TABLE sales.billing_detail ALTER COLUMN invoice_line_uuid SET DEFAULT gen_random_uuid();

-- Existing status_code remains a legacy compatibility field. No automatic lifecycle conversion.
-- Do not enable C2 against these six tables before cutover grants/policies and compatibility caller changes.
-- 091/095 immutable snapshots, transition evidence and final totals are additional command/trigger gates.
-- No canonical order progress columns on order_detail: 094 explicitly selects a separate overlay.
-- Existing numeric columns are not covered by added-column checks; enforce the same finite exact-decimal range.
ALTER TABLE sales.sales_quotation_detail
  ADD CHECK (qty NOT IN ('NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric) AND scale(qty)<=12 AND length(regexp_replace(regexp_replace(abs(qty)::text,'[^0-9]','','g'),'^0+',''))<=38),
  ADD CHECK (line_no>0),
  ADD CHECK (unit_price IS NULL OR (unit_price NOT IN ('NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric) AND scale(unit_price)<=12 AND length(regexp_replace(regexp_replace(abs(unit_price)::text,'[^0-9]','','g'),'^0+',''))<=38));
ALTER TABLE sales.order_detail
  ADD CHECK (ordered_qty NOT IN ('NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric) AND scale(ordered_qty)<=12 AND length(regexp_replace(regexp_replace(abs(ordered_qty)::text,'[^0-9]','','g'),'^0+',''))<=38),
  ADD CHECK (shipped_qty IS NULL OR (shipped_qty NOT IN ('NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric) AND shipped_qty>=0));
ALTER TABLE sales.billing_detail
  ADD CHECK (qty NOT IN ('NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric) AND scale(qty)<=12 AND length(regexp_replace(regexp_replace(abs(qty)::text,'[^0-9]','','g'),'^0+',''))<=38),
  ADD CHECK (amount IS NULL OR (amount NOT IN ('NaN'::numeric,'Infinity'::numeric,'-Infinity'::numeric) AND scale(amount)<=12 AND length(regexp_replace(regexp_replace(abs(amount)::text,'[^0-9]','','g'),'^0+',''))<=38));
-- Existing identities are immutable; reject even a privileged ordinary UPDATE changing the alternate key or company.
CREATE FUNCTION sales.c2_guard_base_identity() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF (to_jsonb(NEW)->TG_ARGV[0]) IS DISTINCT FROM (to_jsonb(OLD)->TG_ARGV[0]) OR NEW.company_id IS DISTINCT FROM OLD.company_id THEN RAISE EXCEPTION 'C2 identity is immutable'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_guard_base_identity() FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_base_identity BEFORE UPDATE ON sales.sales_quotation FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_base_identity('quote_uuid');
CREATE TRIGGER c2_base_identity BEFORE UPDATE ON sales.sales_quotation_detail FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_base_identity('quote_line_uuid');
CREATE TRIGGER c2_base_identity BEFORE UPDATE ON sales.order_header FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_base_identity('order_uuid');
CREATE TRIGGER c2_base_identity BEFORE UPDATE ON sales.order_detail FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_base_identity('order_line_uuid');
CREATE TRIGGER c2_base_identity BEFORE UPDATE ON sales.billing_header FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_base_identity('invoice_uuid');
CREATE TRIGGER c2_base_identity BEFORE UPDATE ON sales.billing_detail FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_base_identity('invoice_line_uuid');
