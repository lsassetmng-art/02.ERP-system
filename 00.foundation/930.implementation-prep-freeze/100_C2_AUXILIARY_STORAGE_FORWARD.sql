-- 100 C2 auxiliary storage forward fragment; design source, NOT DB apply authorization.
-- Prerequisites: 099 core and 098 durable handoff in the same reviewed transaction.
SET LOCAL search_path=pg_catalog;

CREATE TABLE crm.crm_customer_segment_assignment (
  segment_assignment_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  segment_code text NOT NULL CHECK (btrim(segment_code) <> ''),
  segment_source text NOT NULL CHECK (btrim(segment_source) <> ''),
  assignment_status text NOT NULL CHECK (btrim(assignment_status) <> ''),
  effective_from date NOT NULL,
  effective_to date,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (segment_assignment_id),
  UNIQUE (company_id, segment_assignment_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  CHECK (segment_source IN ('manual', 'rule_based', 'campaign_based', 'analytics_suggested', 'imported')),
  CHECK (assignment_status IN ('active', 'inactive', 'cancelled', 'superseded')),
  CHECK (effective_to IS NULL OR effective_to >= effective_from)
);

ALTER TABLE crm.crm_customer_segment_assignment ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_customer_segment_assignment FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_customer_segment_assignment FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.crm_customer_preference (
  customer_preference_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  crm_account_profile_id uuid NOT NULL,
  preference_type text NOT NULL CHECK (btrim(preference_type) <> ''),
  preference_value jsonb NOT NULL CHECK (jsonb_typeof(preference_value)='object'),
  preference_source text NOT NULL CHECK (btrim(preference_source) <> ''),
  effective_from date NOT NULL,
  effective_to date,
  preference_status text NOT NULL CHECK (btrim(preference_status) <> ''),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (customer_preference_id),
  UNIQUE (company_id, customer_preference_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, crm_account_profile_id) REFERENCES crm.crm_account_profile (company_id, crm_account_profile_id),
  CHECK (effective_to IS NULL OR effective_to >= effective_from),
  CHECK (preference_status IN ('active', 'inactive', 'cancelled', 'superseded')),
  CHECK (preference_type IN ('contact_channel', 'language', 'communication_frequency', 'product_interest', 'delivery_preference_signal', 'campaign_opt_in', 'do_not_contact')),
  CHECK (preference_value ?& ARRAY['kind','value'] AND preference_value-ARRAY['kind','value'] = '{}'::jsonb AND ((preference_type IN ('contact_channel','language','communication_frequency') AND preference_value->>'kind'='code' AND jsonb_typeof(preference_value->'value')='string' AND btrim(preference_value->>'value')<>'') OR (preference_type IN ('product_interest','delivery_preference_signal') AND preference_value->>'kind'='references' AND jsonb_typeof(preference_value->'value')='array') OR (preference_type IN ('campaign_opt_in','do_not_contact') AND preference_value->>'kind'='boolean' AND jsonb_typeof(preference_value->'value')='boolean')))
);

ALTER TABLE crm.crm_customer_preference ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.crm_customer_preference FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.crm_customer_preference FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.sales_quote_request_intake (
  quote_request_intake_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  source_module text NOT NULL CHECK (btrim(source_module) <> ''),
  target_module text NOT NULL CHECK (btrim(target_module) <> ''),
  quote_request_basis_id uuid NOT NULL,
  opportunity_id uuid,
  customer_or_partner_reference uuid,
  crm_account_profile_id uuid,
  requested_product_or_service_scope uuid[] NOT NULL CHECK (array_position(requested_product_or_service_scope, NULL::uuid) IS NULL),
  requested_quantity numeric CHECK (requested_quantity NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(requested_quantity) <= 12 AND length(regexp_replace(regexp_replace(abs(requested_quantity)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  quantity_uom uuid,
  commercial_context_summary text NOT NULL CHECK (btrim(commercial_context_summary) <> ''),
  intake_status text NOT NULL CHECK (btrim(intake_status) <> ''),
  received_at timestamptz NOT NULL,
  inbox_id uuid NOT NULL,
  created_quote_uuid uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (quote_request_intake_id),
  UNIQUE (company_id, quote_request_intake_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  CHECK (source_module IN ('02.sfa')),
  CHECK (target_module IN ('01.sales')),
  CHECK (intake_status IN ('received', 'validation_pending', 'accepted', 'rejected', 'quote_created', 'cancelled', 'superseded')),
  UNIQUE (company_id, inbox_id),
  FOREIGN KEY (company_id, inbox_id) REFERENCES sales.c2_sales_inbox (company_id, inbox_id),
  FOREIGN KEY (company_id, created_quote_uuid) REFERENCES sales.sales_quotation (company_id, quote_uuid),
  FOREIGN KEY (customer_or_partner_reference) REFERENCES master_data.master_record (master_record_id),
  FOREIGN KEY (quantity_uom) REFERENCES master_data.unit_of_measure (master_record_id),
  CHECK ((requested_quantity IS NULL) = (quantity_uom IS NULL)),
  CHECK (requested_quantity > 0),
  CHECK (intake_status<>'quote_created' OR created_quote_uuid IS NOT NULL)
);

ALTER TABLE sales.sales_quote_request_intake ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.sales_quote_request_intake FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.sales_quote_request_intake FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.sales_price_condition (
  price_condition_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  condition_code text NOT NULL CHECK (btrim(condition_code) <> ''),
  condition_name text NOT NULL CHECK (btrim(condition_name) <> ''),
  condition_type text NOT NULL CHECK (btrim(condition_type) <> ''),
  item_or_category_reference jsonb CHECK (jsonb_typeof(item_or_category_reference)='object'),
  customer_or_segment_reference jsonb CHECK (jsonb_typeof(customer_or_segment_reference)='object'),
  channel_reference jsonb CHECK (jsonb_typeof(channel_reference)='object'),
  region_reference jsonb CHECK (jsonb_typeof(region_reference)='object'),
  currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  price_amount_or_formula_reference jsonb NOT NULL CHECK (jsonb_typeof(price_amount_or_formula_reference)='object'),
  effective_from date NOT NULL,
  effective_to date,
  priority integer NOT NULL CHECK (priority>0),
  condition_status text NOT NULL CHECK (btrim(condition_status) <> ''),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  predecessor_condition_id uuid,
  version_no integer NOT NULL CHECK (version_no>0),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (price_condition_id),
  UNIQUE (company_id, price_condition_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  CHECK (effective_to IS NULL OR effective_to >= effective_from),
  CHECK (condition_status IN ('draft', 'approval_pending', 'active', 'inactive', 'superseded', 'cancelled')),
  UNIQUE (company_id, condition_code, version_no),
  UNIQUE (company_id, condition_code, price_condition_id),
  FOREIGN KEY (company_id, condition_code, predecessor_condition_id) REFERENCES sales.sales_price_condition (company_id, condition_code, price_condition_id),
  CHECK (predecessor_condition_id IS NULL OR predecessor_condition_id<>price_condition_id)
);

ALTER TABLE sales.sales_price_condition ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.sales_price_condition FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.sales_price_condition FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.sales_discount_condition (
  discount_condition_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  discount_code text NOT NULL CHECK (btrim(discount_code) <> ''),
  discount_name text NOT NULL CHECK (btrim(discount_name) <> ''),
  discount_type text NOT NULL CHECK (btrim(discount_type) <> ''),
  discount_value_or_formula_reference jsonb NOT NULL CHECK (jsonb_typeof(discount_value_or_formula_reference)='object'),
  item_or_category_reference jsonb CHECK (jsonb_typeof(item_or_category_reference)='object'),
  customer_or_segment_reference jsonb CHECK (jsonb_typeof(customer_or_segment_reference)='object'),
  channel_reference jsonb CHECK (jsonb_typeof(channel_reference)='object'),
  region_reference jsonb CHECK (jsonb_typeof(region_reference)='object'),
  effective_from date NOT NULL,
  effective_to date,
  combinability_rule_reference jsonb CHECK (jsonb_typeof(combinability_rule_reference)='object'),
  priority integer NOT NULL CHECK (priority>0),
  condition_status text NOT NULL CHECK (btrim(condition_status) <> ''),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  version_no integer NOT NULL CHECK (version_no>0),
  predecessor_condition_id uuid,
  currency_code text CHECK (currency_code ~ '^[A-Z]{3}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (discount_condition_id),
  UNIQUE (company_id, discount_condition_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  CHECK (effective_to IS NULL OR effective_to >= effective_from),
  CHECK (condition_status IN ('draft', 'approval_pending', 'active', 'inactive', 'superseded', 'cancelled')),
  UNIQUE (company_id, discount_code, version_no),
  UNIQUE (company_id, discount_code, discount_condition_id),
  FOREIGN KEY (company_id, discount_code, predecessor_condition_id) REFERENCES sales.sales_discount_condition (company_id, discount_code, discount_condition_id),
  CHECK (predecessor_condition_id IS NULL OR predecessor_condition_id<>discount_condition_id),
  CHECK (discount_value_or_formula_reference->>'kind' IS DISTINCT FROM 'amount' OR currency_code IS NOT NULL)
);

ALTER TABLE sales.sales_discount_condition ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.sales_discount_condition FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.sales_discount_condition FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.quote_revision_event (
  quote_revision_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  sales_quotation_id bigint NOT NULL,
  from_revision_number integer NOT NULL CHECK (from_revision_number>0),
  to_revision_number integer NOT NULL CHECK (to_revision_number>0),
  revision_reason text NOT NULL CHECK (btrim(revision_reason) <> ''),
  changed_field_summary text NOT NULL CHECK (btrim(changed_field_summary) <> ''),
  previous_quote_snapshot_reference jsonb NOT NULL CHECK (jsonb_typeof(previous_quote_snapshot_reference)='object'),
  new_quote_snapshot_reference jsonb NOT NULL CHECK (jsonb_typeof(new_quote_snapshot_reference)='object'),
  revised_at timestamptz NOT NULL,
  revised_by jsonb NOT NULL CHECK (jsonb_typeof(revised_by)='object'),
  approval_required_flag boolean NOT NULL,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (quote_revision_id),
  UNIQUE (company_id, quote_revision_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, sales_quotation_id, from_revision_number) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no),
  FOREIGN KEY (company_id, sales_quotation_id, to_revision_number) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no),
  CHECK (to_revision_number>from_revision_number),
  UNIQUE (company_id, sales_quotation_id, to_revision_number)
);

ALTER TABLE sales.quote_revision_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.quote_revision_event FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.quote_revision_event FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.sales_quote_approval_package (
  quote_approval_package_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  sales_quotation_id bigint NOT NULL,
  revision_no integer NOT NULL CHECK (revision_no>0),
  approval_scope text NOT NULL CHECK (btrim(approval_scope) <> ''),
  margin_check_reference jsonb CHECK (jsonb_typeof(margin_check_reference)='object'),
  discount_exception_reference jsonb CHECK (jsonb_typeof(discount_exception_reference)='object'),
  promotion_exception_reference jsonb CHECK (jsonb_typeof(promotion_exception_reference)='object'),
  commercial_risk_summary text CHECK (btrim(commercial_risk_summary) <> ''),
  approval_request_reference jsonb CHECK (jsonb_typeof(approval_request_reference)='object'),
  package_status text NOT NULL CHECK (btrim(package_status) <> ''),
  created_at timestamptz NOT NULL,
  snapshot_hash text NOT NULL CHECK (btrim(snapshot_hash) <> ''),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (quote_approval_package_id),
  UNIQUE (company_id, quote_approval_package_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, sales_quotation_id, revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no),
  CHECK (snapshot_hash ~ '^[0-9a-f]{64}$'),
  CHECK (package_status IN ('building', 'approval_pending', 'approved', 'rejected', 'returned', 'cancelled', 'superseded')),
  CHECK (package_status<>'approved' OR approval_request_reference IS NOT NULL)
);

ALTER TABLE sales.sales_quote_approval_package ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.sales_quote_approval_package FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.sales_quote_approval_package FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.sales_quote_attachment (
  sales_quote_attachment_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  sales_quotation_id bigint NOT NULL,
  revision_no integer CHECK (revision_no>0),
  attachment_id uuid NOT NULL,
  attachment_kind text NOT NULL CHECK (btrim(attachment_kind) <> ''),
  attachment_title text NOT NULL CHECK (btrim(attachment_title) <> ''),
  uploaded_by jsonb NOT NULL CHECK (jsonb_typeof(uploaded_by)='object'),
  uploaded_at timestamptz NOT NULL,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (sales_quote_attachment_id),
  UNIQUE (company_id, sales_quote_attachment_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, sales_quotation_id) REFERENCES sales.sales_quotation (company_id, sales_quotation_id),
  FOREIGN KEY (company_id, sales_quotation_id, revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no)
);

ALTER TABLE sales.sales_quote_attachment ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.sales_quote_attachment FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.sales_quote_attachment FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.sales_quote_acceptance (
  sales_quote_acceptance_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  sales_quotation_id bigint NOT NULL,
  revision_no integer NOT NULL CHECK (revision_no>0),
  acceptance_result text NOT NULL CHECK (btrim(acceptance_result) <> ''),
  acceptance_channel text NOT NULL CHECK (btrim(acceptance_channel) <> ''),
  acceptance_reference_no text NOT NULL CHECK (btrim(acceptance_reference_no) <> ''),
  acceptance_note text CHECK (btrim(acceptance_note) <> ''),
  accepted_by_party jsonb NOT NULL CHECK (jsonb_typeof(accepted_by_party)='object'),
  accepted_recorded_by jsonb NOT NULL CHECK (jsonb_typeof(accepted_recorded_by)='object'),
  accepted_recorded_at timestamptz NOT NULL,
  evidence_reference jsonb NOT NULL CHECK (jsonb_typeof(evidence_reference)='object'),
  snapshot_hash text NOT NULL CHECK (btrim(snapshot_hash) <> ''),
  predecessor_acceptance_id uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (sales_quote_acceptance_id),
  UNIQUE (company_id, sales_quote_acceptance_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, sales_quotation_id, revision_no) REFERENCES sales.quote_revision (company_id, sales_quotation_id, revision_no),
  CHECK (acceptance_result IN ('accepted', 'rejected')),
  CHECK (snapshot_hash ~ '^[0-9a-f]{64}$'),
  UNIQUE (company_id, sales_quotation_id, revision_no, sales_quote_acceptance_id),
  FOREIGN KEY (company_id, sales_quotation_id, revision_no, predecessor_acceptance_id) REFERENCES sales.sales_quote_acceptance (company_id, sales_quotation_id, revision_no, sales_quote_acceptance_id),
  CHECK (predecessor_acceptance_id IS NULL OR predecessor_acceptance_id<>sales_quote_acceptance_id),
  UNIQUE (company_id, predecessor_acceptance_id)
);

ALTER TABLE sales.sales_quote_acceptance ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.sales_quote_acceptance FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.sales_quote_acceptance FROM PUBLIC, anon, authenticated, service_role;

CREATE UNIQUE INDEX c2_quote_acceptance_initial_once ON sales.sales_quote_acceptance(company_id,sales_quotation_id,revision_no) WHERE predecessor_acceptance_id IS NULL;

CREATE TABLE sales.om_order_hold (
  om_order_hold_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  order_id bigint NOT NULL,
  hold_type text NOT NULL CHECK (btrim(hold_type) <> ''),
  hold_reason_code text NOT NULL CHECK (btrim(hold_reason_code) <> ''),
  hold_status text NOT NULL CHECK (btrim(hold_status) <> ''),
  placed_by jsonb NOT NULL CHECK (jsonb_typeof(placed_by)='object'),
  placed_at timestamptz NOT NULL,
  released_by jsonb CHECK (jsonb_typeof(released_by)='object'),
  released_at timestamptz,
  release_note text CHECK (btrim(release_note) <> ''),
  blocking_flag boolean NOT NULL,
  expires_at timestamptz,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (om_order_hold_id),
  UNIQUE (company_id, om_order_hold_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, order_id) REFERENCES sales.order_header (company_id, order_id),
  CHECK (hold_status IN ('active', 'released', 'expired')),
  CHECK (hold_status<>'released' OR (released_by IS NOT NULL AND released_at IS NOT NULL AND release_note IS NOT NULL)),
  CHECK (released_at IS NULL OR released_at>=placed_at),
  CHECK (expires_at IS NULL OR expires_at>=placed_at)
);

ALTER TABLE sales.om_order_hold ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.om_order_hold FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.om_order_hold FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.order_release_event (
  release_event_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  order_id bigint NOT NULL,
  revision_no integer NOT NULL CHECK (revision_no>0),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  fulfillment_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(fulfillment_policy_reference)='object'),
  released_by jsonb NOT NULL CHECK (jsonb_typeof(released_by)='object'),
  released_at timestamptz NOT NULL,
  snapshot_hash text NOT NULL CHECK (btrim(snapshot_hash) <> ''),
  predecessor_release_id uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (release_event_id),
  UNIQUE (company_id, release_event_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, order_id, revision_no) REFERENCES sales.order_revision (company_id, order_id, revision_no),
  CHECK (snapshot_hash ~ '^[0-9a-f]{64}$'),
  UNIQUE (company_id, order_id, release_event_id),
  FOREIGN KEY (company_id, order_id, predecessor_release_id) REFERENCES sales.order_release_event (company_id, order_id, release_event_id),
  CHECK (predecessor_release_id IS NULL OR predecessor_release_id<>release_event_id)
);

ALTER TABLE sales.order_release_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.order_release_event FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.order_release_event FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.order_line_progress (
  order_line_uuid uuid NOT NULL,
  company_id uuid NOT NULL,
  allocated_qty numeric NOT NULL CHECK (allocated_qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(allocated_qty) <= 12 AND length(regexp_replace(regexp_replace(abs(allocated_qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  shipped_qty numeric NOT NULL CHECK (shipped_qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(shipped_qty) <= 12 AND length(regexp_replace(regexp_replace(abs(shipped_qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  delivered_qty numeric NOT NULL CHECK (delivered_qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(delivered_qty) <= 12 AND length(regexp_replace(regexp_replace(abs(delivered_qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  fulfilled_qty numeric NOT NULL CHECK (fulfilled_qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(fulfilled_qty) <= 12 AND length(regexp_replace(regexp_replace(abs(fulfilled_qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  cancelled_qty numeric NOT NULL CHECK (cancelled_qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(cancelled_qty) <= 12 AND length(regexp_replace(regexp_replace(abs(cancelled_qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  updated_at timestamptz NOT NULL,
  row_version bigint NOT NULL CHECK (row_version>=0),
  PRIMARY KEY (order_line_uuid),
  UNIQUE (company_id, order_line_uuid),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, order_line_uuid) REFERENCES sales.order_detail (company_id, order_line_uuid),
  CHECK (allocated_qty >= 0),
  CHECK (shipped_qty >= 0),
  CHECK (delivered_qty >= 0),
  CHECK (fulfilled_qty >= 0),
  CHECK (cancelled_qty >= 0),
  CHECK (row_version > 0)
);

ALTER TABLE sales.order_line_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.order_line_progress FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.order_line_progress FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.order_line_progress_event (
  progress_event_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  order_line_uuid uuid NOT NULL,
  source_module text NOT NULL CHECK (btrim(source_module) <> ''),
  source_event_id text NOT NULL CHECK (btrim(source_event_id) <> ''),
  source_event_version integer NOT NULL CHECK (source_event_version>0),
  evidence_reference jsonb NOT NULL CHECK (jsonb_typeof(evidence_reference)='object'),
  payload_hash text NOT NULL CHECK (btrim(payload_hash) <> ''),
  event_kind text NOT NULL CHECK (btrim(event_kind) <> ''),
  quantity_delta numeric NOT NULL CHECK (quantity_delta NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(quantity_delta) <= 12 AND length(regexp_replace(regexp_replace(abs(quantity_delta)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  uom_record_id uuid NOT NULL,
  occurred_at timestamptz NOT NULL,
  recorded_at timestamptz NOT NULL,
  recorded_by jsonb NOT NULL CHECK (jsonb_typeof(recorded_by)='object'),
  predecessor_event_id uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (progress_event_id),
  UNIQUE (company_id, progress_event_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, order_line_uuid) REFERENCES sales.order_detail (company_id, order_line_uuid),
  FOREIGN KEY (uom_record_id) REFERENCES master_data.unit_of_measure (master_record_id),
  CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  CHECK (event_kind IN ('allocation', 'shipment', 'delivery', 'fulfillment', 'cancellation', 'correction')),
  UNIQUE (company_id, source_module, source_event_id, source_event_version, order_line_uuid, event_kind),
  UNIQUE (company_id, order_line_uuid, progress_event_id),
  FOREIGN KEY (company_id, order_line_uuid, predecessor_event_id) REFERENCES sales.order_line_progress_event (company_id, order_line_uuid, progress_event_id),
  CHECK (predecessor_event_id IS NULL OR predecessor_event_id<>progress_event_id),
  CHECK (quantity_delta>0 OR (quantity_delta<0 AND event_kind='correction' AND predecessor_event_id IS NOT NULL))
);

ALTER TABLE sales.order_line_progress_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.order_line_progress_event FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.order_line_progress_event FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.om_order_cancellation (
  om_order_cancellation_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  order_id bigint NOT NULL,
  cancellation_scope text NOT NULL CHECK (btrim(cancellation_scope) <> ''),
  cancellation_reason_code text NOT NULL CHECK (btrim(cancellation_reason_code) <> ''),
  cancelled_by jsonb NOT NULL CHECK (jsonb_typeof(cancelled_by)='object'),
  cancelled_at timestamptz NOT NULL,
  cancellation_note text CHECK (btrim(cancellation_note) <> ''),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (om_order_cancellation_id),
  UNIQUE (company_id, om_order_cancellation_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, order_id) REFERENCES sales.order_header (company_id, order_id),
  CHECK (cancellation_scope IN ('remaining_open_only', 'selected_lines'))
);

ALTER TABLE sales.om_order_cancellation ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.om_order_cancellation FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.om_order_cancellation FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.om_order_cancellation_line (
  cancellation_line_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  cancellation_id uuid NOT NULL,
  order_line_uuid uuid NOT NULL,
  cancelled_qty numeric NOT NULL CHECK (cancelled_qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(cancelled_qty) <= 12 AND length(regexp_replace(regexp_replace(abs(cancelled_qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  uom_record_id uuid NOT NULL,
  progress_event_id uuid NOT NULL,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (cancellation_line_id),
  UNIQUE (company_id, cancellation_line_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, cancellation_id) REFERENCES sales.om_order_cancellation (company_id, om_order_cancellation_id),
  FOREIGN KEY (company_id, order_line_uuid) REFERENCES sales.order_detail (company_id, order_line_uuid),
  FOREIGN KEY (uom_record_id) REFERENCES master_data.unit_of_measure (master_record_id),
  FOREIGN KEY (company_id, order_line_uuid, progress_event_id) REFERENCES sales.order_line_progress_event (company_id, order_line_uuid, progress_event_id),
  CHECK (cancelled_qty > 0),
  UNIQUE (company_id, progress_event_id)
);

ALTER TABLE sales.om_order_cancellation_line ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.om_order_cancellation_line FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.om_order_cancellation_line FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.billing_eligibility_evaluation (
  billing_eligibility_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  customer_id uuid NOT NULL,
  sales_order_id uuid,
  invoice_request_id uuid,
  delivery_evidence_id uuid,
  billing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(billing_policy_reference)='object'),
  trigger_type text NOT NULL CHECK (btrim(trigger_type) <> ''),
  eligibility_status text NOT NULL CHECK (btrim(eligibility_status) <> ''),
  evaluated_at timestamptz NOT NULL,
  evaluated_by_system_actor jsonb NOT NULL CHECK (jsonb_typeof(evaluated_by_system_actor)='object'),
  blocking_reason_set text[],
  predecessor_evaluation_id uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (billing_eligibility_id),
  UNIQUE (company_id, billing_eligibility_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (customer_id) REFERENCES master_data.customer_core (master_record_id),
  FOREIGN KEY (company_id, sales_order_id) REFERENCES sales.order_header (company_id, order_uuid),
  CHECK (trigger_type IN ('order_acceptance', 'shipment', 'delivery', 'milestone', 'service_completion', 'subscription_period', 'manual_approved')),
  CHECK (eligibility_status IN ('pending', 'eligible', 'blocked', 'rejected', 'superseded', 'cancelled')),
  CHECK (eligibility_status<>'blocked' OR COALESCE(cardinality(blocking_reason_set),0)>0),
  FOREIGN KEY (company_id, predecessor_evaluation_id) REFERENCES sales.billing_eligibility_evaluation (company_id, billing_eligibility_id),
  CHECK (predecessor_evaluation_id IS NULL OR predecessor_evaluation_id<>billing_eligibility_id)
);

ALTER TABLE sales.billing_eligibility_evaluation ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.billing_eligibility_evaluation FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.billing_eligibility_evaluation FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.billing_billable_event_consumption (
  billing_billable_event_consumption_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  eligibility_id uuid NOT NULL,
  source_module text NOT NULL CHECK (btrim(source_module) <> ''),
  source_reference_id text NOT NULL CHECK (btrim(source_reference_id) <> ''),
  billable_event_type text NOT NULL CHECK (btrim(billable_event_type) <> ''),
  billable_event_occurred_at timestamptz NOT NULL,
  order_line_uuid uuid NOT NULL,
  billing_policy_reference jsonb NOT NULL CHECK (jsonb_typeof(billing_policy_reference)='object'),
  billing_policy_scope_id text NOT NULL CHECK (btrim(billing_policy_scope_id) <> ''),
  source_trigger_reference jsonb NOT NULL CHECK (jsonb_typeof(source_trigger_reference)='object'),
  qty numeric NOT NULL CHECK (qty NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(qty) <= 12 AND length(regexp_replace(regexp_replace(abs(qty)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  uom_record_id uuid NOT NULL,
  consumption_status text NOT NULL CHECK (btrim(consumption_status) <> ''),
  consumed_by_invoice_line_id uuid,
  payload_hash text NOT NULL CHECK (btrim(payload_hash) <> ''),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  reversal_reference jsonb CHECK (jsonb_typeof(reversal_reference)='object'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (billing_billable_event_consumption_id),
  UNIQUE (company_id, billing_billable_event_consumption_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, eligibility_id) REFERENCES sales.billing_eligibility_evaluation (company_id, billing_eligibility_id),
  FOREIGN KEY (company_id, order_line_uuid) REFERENCES sales.order_detail (company_id, order_line_uuid),
  FOREIGN KEY (uom_record_id) REFERENCES master_data.unit_of_measure (master_record_id),
  CHECK (qty > 0),
  CHECK (billable_event_type IN ('order_acceptance', 'shipment', 'delivery', 'milestone', 'service_completion', 'subscription_period', 'manual_approved')),
  CHECK (consumption_status IN ('pending', 'consumed', 'skipped', 'reversed')),
  CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  UNIQUE (company_id, source_module, source_reference_id, order_line_uuid, billing_policy_scope_id),
  UNIQUE (company_id, consumed_by_invoice_line_id),
  FOREIGN KEY (company_id, consumed_by_invoice_line_id) REFERENCES sales.billing_detail (company_id, invoice_line_uuid),
  CHECK (consumption_status NOT IN ('consumed','reversed') OR consumed_by_invoice_line_id IS NOT NULL),
  CHECK (consumption_status<>'reversed' OR reversal_reference IS NOT NULL)
);

ALTER TABLE sales.billing_billable_event_consumption ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.billing_billable_event_consumption FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.billing_billable_event_consumption FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.billing_schedule (
  billing_schedule_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  customer_id uuid NOT NULL,
  schedule_type text NOT NULL CHECK (btrim(schedule_type) <> ''),
  billing_cycle text NOT NULL CHECK (btrim(billing_cycle) <> ''),
  next_billing_date date NOT NULL,
  schedule_status text NOT NULL CHECK (btrim(schedule_status) <> ''),
  related_reference jsonb CHECK (jsonb_typeof(related_reference)='object'),
  created_at timestamptz NOT NULL,
  updated_at timestamptz NOT NULL,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (billing_schedule_id),
  UNIQUE (company_id, billing_schedule_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (customer_id) REFERENCES master_data.customer_core (master_record_id),
  CHECK (schedule_status IN ('active', 'paused', 'completed', 'cancelled'))
);

ALTER TABLE sales.billing_schedule ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.billing_schedule FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.billing_schedule FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.billing_adjustment (
  billing_adjustment_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  billing_id bigint NOT NULL,
  adjustment_type text NOT NULL CHECK (btrim(adjustment_type) <> ''),
  adjustment_reason text NOT NULL CHECK (btrim(adjustment_reason) <> ''),
  adjustment_amount numeric NOT NULL CHECK (adjustment_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(adjustment_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(adjustment_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  currency_code text NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$'),
  source_reference jsonb CHECK (jsonb_typeof(source_reference)='object'),
  approval_reference jsonb CHECK (jsonb_typeof(approval_reference)='object'),
  adjustment_status text NOT NULL CHECK (btrim(adjustment_status) <> ''),
  created_at timestamptz NOT NULL,
  created_by jsonb NOT NULL CHECK (jsonb_typeof(created_by)='object'),
  successor_invoice_uuid uuid,
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (billing_adjustment_id),
  UNIQUE (company_id, billing_adjustment_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, billing_id) REFERENCES sales.billing_header (company_id, billing_id),
  FOREIGN KEY (company_id, successor_invoice_uuid) REFERENCES sales.billing_header (company_id, invoice_uuid),
  CHECK (adjustment_type IN ('price_correction', 'quantity_correction', 'tax_correction', 'discount_correction', 'delivery_failure_credit', 'return_credit', 'manual_adjustment')),
  CHECK (adjustment_status IN ('draft', 'approval_pending', 'approved', 'applied', 'rejected', 'cancelled', 'superseded')),
  CHECK (adjustment_status<>'applied' OR successor_invoice_uuid IS NOT NULL)
);

ALTER TABLE sales.billing_adjustment ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.billing_adjustment FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.billing_adjustment FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.billing_credit_memo_request (
  billing_credit_memo_request_id uuid NOT NULL DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL,
  billing_id bigint NOT NULL,
  billing_adjustment_id uuid,
  request_status text NOT NULL CHECK (btrim(request_status) <> ''),
  request_reason_code text NOT NULL CHECK (btrim(request_reason_code) <> ''),
  requested_amount numeric NOT NULL CHECK (requested_amount NOT IN ('NaN'::numeric, 'Infinity'::numeric, '-Infinity'::numeric) AND scale(requested_amount) <= 12 AND length(regexp_replace(regexp_replace(abs(requested_amount)::text,'[^0-9]','','g'),'^0+','')) <= 38),
  requested_by jsonb NOT NULL CHECK (jsonb_typeof(requested_by)='object'),
  requested_at timestamptz NOT NULL,
  processed_at timestamptz,
  downstream_reference_no text CHECK (btrim(downstream_reference_no) <> ''),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference) <> ''),
  PRIMARY KEY (billing_credit_memo_request_id),
  UNIQUE (company_id, billing_credit_memo_request_id),
  FOREIGN KEY (company_id) REFERENCES core.company (company_id),
  FOREIGN KEY (company_id, billing_id) REFERENCES sales.billing_header (company_id, billing_id),
  FOREIGN KEY (company_id, billing_adjustment_id) REFERENCES sales.billing_adjustment (company_id, billing_adjustment_id),
  CHECK (request_status IN ('pending', 'approved', 'rejected', 'processed', 'cancelled')),
  CHECK (requested_amount > 0),
  CHECK (request_status<>'processed' OR (billing_adjustment_id IS NOT NULL AND processed_at IS NOT NULL))
);

ALTER TABLE sales.billing_credit_memo_request ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.billing_credit_memo_request FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.billing_credit_memo_request FROM PUBLIC, anon, authenticated, service_role;

ALTER TABLE sales.billing_detail ADD FOREIGN KEY (company_id, consumption_id) REFERENCES sales.billing_billable_event_consumption (company_id, billing_billable_event_consumption_id), ADD FOREIGN KEY (company_id, adjustment_id) REFERENCES sales.billing_adjustment (company_id, billing_adjustment_id), ADD FOREIGN KEY (company_id, order_line_uuid) REFERENCES sales.order_detail (company_id, order_line_uuid);

CREATE FUNCTION crm.c2_reject_evidence_mutation() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 RAISE EXCEPTION 'C2 append-only evidence: %',TG_TABLE_NAME;
END;
$guard$;
REVOKE ALL ON FUNCTION crm.c2_reject_evidence_mutation() FROM PUBLIC, anon, authenticated, service_role;

CREATE FUNCTION sfa.c2_reject_evidence_mutation() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 RAISE EXCEPTION 'C2 append-only evidence: %',TG_TABLE_NAME;
END;
$guard$;
REVOKE ALL ON FUNCTION sfa.c2_reject_evidence_mutation() FROM PUBLIC, anon, authenticated, service_role;

CREATE FUNCTION sales.c2_reject_evidence_mutation() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 RAISE EXCEPTION 'C2 append-only evidence: %',TG_TABLE_NAME;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_reject_evidence_mutation() FROM PUBLIC, anon, authenticated, service_role;

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON crm.crm_interaction FOR EACH ROW EXECUTE FUNCTION crm.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sfa.sfa_opportunity_stage_history FOR EACH ROW EXECUTE FUNCTION sfa.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.quote_revision_event FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.sales_quote_acceptance FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.order_release_event FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.order_line_progress_event FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.om_order_cancellation FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.om_order_cancellation_line FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

-- Cross-row invariants require owner command locks: effective-period overlap, exact snapshot totals,
-- immutable issued/confirmed revision lines, source master company/domain/version, predecessor direction,
-- cumulative quantity and consumption linkage, approval evidence and actor context.
-- Deny-by-default new objects do not establish runtime safety of the legacy six tables.
-- No client/service-role blanket grants; runtime grant and legacy cutover gate remains open.
-- Ensure the reverse consumed-line link points to the exact claim owned by that line.
ALTER TABLE sales.billing_detail ADD UNIQUE (company_id,consumption_id,invoice_line_uuid);
ALTER TABLE sales.billing_billable_event_consumption ADD FOREIGN KEY (company_id,billing_billable_event_consumption_id,consumed_by_invoice_line_id) REFERENCES sales.billing_detail(company_id,consumption_id,invoice_line_uuid) DEFERRABLE INITIALLY DEFERRED;
-- Validate overlay quantity bound against the immutable source order line, not a duplicated ordered quantity.
CREATE FUNCTION sales.c2_guard_order_progress_quantity() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
DECLARE basis numeric;
BEGIN
 SELECT d.ordered_qty INTO basis FROM sales.order_detail d WHERE d.company_id=NEW.company_id AND d.order_line_uuid=NEW.order_line_uuid FOR SHARE;
 IF basis IS NULL OR NEW.fulfilled_qty+NEW.cancelled_qty > basis THEN RAISE EXCEPTION 'C2 progress exceeds ordered quantity or missing source line'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_guard_order_progress_quantity() FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_order_progress_quantity BEFORE INSERT OR UPDATE ON sales.order_line_progress FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_order_progress_quantity();

-- Immutable committed command receipt (not business authority). Owner: 03.crm.
CREATE TABLE crm.c2_command_receipt (
  command_receipt_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  owner_module text NOT NULL CHECK (owner_module='03.crm'),
  idempotency_key uuid NOT NULL,
  method text NOT NULL CHECK (method='POST'),
  route_template text NOT NULL CHECK (btrim(route_template)<>''),
  normalized_path text NOT NULL CHECK (btrim(normalized_path)<>''),
  actor_type text NOT NULL CHECK (actor_type IN ('HUMAN','SERVICE')),
  login_account_id uuid REFERENCES security.login_account(login_account_id),
  service_identity_id uuid REFERENCES security.service_identity(service_identity_id),
  requested_by_login_account_id uuid REFERENCES security.login_account(login_account_id),
  request_hash text NOT NULL CHECK (request_hash ~ '^[0-9a-f]{64}$'),
  request_id uuid NOT NULL,
  response_status integer NOT NULL CHECK (response_status IN (200,201,202)),
  response_body jsonb NOT NULL CHECK (jsonb_typeof(response_body)='object'),
  completed_at timestamptz NOT NULL,
  CHECK ((actor_type='HUMAN' AND login_account_id IS NOT NULL AND service_identity_id IS NULL AND requested_by_login_account_id IS NULL) OR (actor_type='SERVICE' AND service_identity_id IS NOT NULL AND login_account_id IS NULL)),
  CHECK (response_body->>'request_id' IS NOT DISTINCT FROM request_id::text),
  UNIQUE(company_id, idempotency_key),
  UNIQUE(company_id, request_id)
);
ALTER TABLE crm.c2_command_receipt ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.c2_command_receipt FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.c2_command_receipt FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON crm.c2_command_receipt FOR EACH ROW EXECUTE FUNCTION crm.c2_reject_evidence_mutation();

-- Immutable committed command receipt (not business authority). Owner: 02.sfa.
CREATE TABLE sfa.c2_command_receipt (
  command_receipt_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  owner_module text NOT NULL CHECK (owner_module='02.sfa'),
  idempotency_key uuid NOT NULL,
  method text NOT NULL CHECK (method='POST'),
  route_template text NOT NULL CHECK (btrim(route_template)<>''),
  normalized_path text NOT NULL CHECK (btrim(normalized_path)<>''),
  actor_type text NOT NULL CHECK (actor_type IN ('HUMAN','SERVICE')),
  login_account_id uuid REFERENCES security.login_account(login_account_id),
  service_identity_id uuid REFERENCES security.service_identity(service_identity_id),
  requested_by_login_account_id uuid REFERENCES security.login_account(login_account_id),
  request_hash text NOT NULL CHECK (request_hash ~ '^[0-9a-f]{64}$'),
  request_id uuid NOT NULL,
  response_status integer NOT NULL CHECK (response_status IN (200,201,202)),
  response_body jsonb NOT NULL CHECK (jsonb_typeof(response_body)='object'),
  completed_at timestamptz NOT NULL,
  CHECK ((actor_type='HUMAN' AND login_account_id IS NOT NULL AND service_identity_id IS NULL AND requested_by_login_account_id IS NULL) OR (actor_type='SERVICE' AND service_identity_id IS NOT NULL AND login_account_id IS NULL)),
  CHECK (response_body->>'request_id' IS NOT DISTINCT FROM request_id::text),
  UNIQUE(company_id, idempotency_key),
  UNIQUE(company_id, request_id)
);
ALTER TABLE sfa.c2_command_receipt ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.c2_command_receipt FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.c2_command_receipt FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sfa.c2_command_receipt FOR EACH ROW EXECUTE FUNCTION sfa.c2_reject_evidence_mutation();

-- Immutable committed command receipt (not business authority). Owner: 01.sales.
CREATE TABLE sales.c2_sales_command_receipt (
  command_receipt_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  owner_module text NOT NULL CHECK (owner_module='01.sales'),
  idempotency_key uuid NOT NULL,
  method text NOT NULL CHECK (method='POST'),
  route_template text NOT NULL CHECK (btrim(route_template)<>''),
  normalized_path text NOT NULL CHECK (btrim(normalized_path)<>''),
  actor_type text NOT NULL CHECK (actor_type IN ('HUMAN','SERVICE')),
  login_account_id uuid REFERENCES security.login_account(login_account_id),
  service_identity_id uuid REFERENCES security.service_identity(service_identity_id),
  requested_by_login_account_id uuid REFERENCES security.login_account(login_account_id),
  request_hash text NOT NULL CHECK (request_hash ~ '^[0-9a-f]{64}$'),
  request_id uuid NOT NULL,
  response_status integer NOT NULL CHECK (response_status IN (200,201,202)),
  response_body jsonb NOT NULL CHECK (jsonb_typeof(response_body)='object'),
  completed_at timestamptz NOT NULL,
  CHECK ((actor_type='HUMAN' AND login_account_id IS NOT NULL AND service_identity_id IS NULL AND requested_by_login_account_id IS NULL) OR (actor_type='SERVICE' AND service_identity_id IS NOT NULL AND login_account_id IS NULL)),
  CHECK (response_body->>'request_id' IS NOT DISTINCT FROM request_id::text),
  UNIQUE(company_id, idempotency_key),
  UNIQUE(company_id, request_id)
);
ALTER TABLE sales.c2_sales_command_receipt ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_sales_command_receipt FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_sales_command_receipt FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.c2_sales_command_receipt FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

-- Immutable committed command receipt (not business authority). Owner: 04.order-management.
CREATE TABLE sales.c2_order_command_receipt (
  command_receipt_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  owner_module text NOT NULL CHECK (owner_module='04.order-management'),
  idempotency_key uuid NOT NULL,
  method text NOT NULL CHECK (method='POST'),
  route_template text NOT NULL CHECK (btrim(route_template)<>''),
  normalized_path text NOT NULL CHECK (btrim(normalized_path)<>''),
  actor_type text NOT NULL CHECK (actor_type IN ('HUMAN','SERVICE')),
  login_account_id uuid REFERENCES security.login_account(login_account_id),
  service_identity_id uuid REFERENCES security.service_identity(service_identity_id),
  requested_by_login_account_id uuid REFERENCES security.login_account(login_account_id),
  request_hash text NOT NULL CHECK (request_hash ~ '^[0-9a-f]{64}$'),
  request_id uuid NOT NULL,
  response_status integer NOT NULL CHECK (response_status IN (200,201,202)),
  response_body jsonb NOT NULL CHECK (jsonb_typeof(response_body)='object'),
  completed_at timestamptz NOT NULL,
  CHECK ((actor_type='HUMAN' AND login_account_id IS NOT NULL AND service_identity_id IS NULL AND requested_by_login_account_id IS NULL) OR (actor_type='SERVICE' AND service_identity_id IS NOT NULL AND login_account_id IS NULL)),
  CHECK (response_body->>'request_id' IS NOT DISTINCT FROM request_id::text),
  UNIQUE(company_id, idempotency_key),
  UNIQUE(company_id, request_id)
);
ALTER TABLE sales.c2_order_command_receipt ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_order_command_receipt FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_order_command_receipt FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.c2_order_command_receipt FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();

-- Immutable committed command receipt (not business authority). Owner: 05.billing.
CREATE TABLE sales.c2_billing_command_receipt (
  command_receipt_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  owner_module text NOT NULL CHECK (owner_module='05.billing'),
  idempotency_key uuid NOT NULL,
  method text NOT NULL CHECK (method='POST'),
  route_template text NOT NULL CHECK (btrim(route_template)<>''),
  normalized_path text NOT NULL CHECK (btrim(normalized_path)<>''),
  actor_type text NOT NULL CHECK (actor_type IN ('HUMAN','SERVICE')),
  login_account_id uuid REFERENCES security.login_account(login_account_id),
  service_identity_id uuid REFERENCES security.service_identity(service_identity_id),
  requested_by_login_account_id uuid REFERENCES security.login_account(login_account_id),
  request_hash text NOT NULL CHECK (request_hash ~ '^[0-9a-f]{64}$'),
  request_id uuid NOT NULL,
  response_status integer NOT NULL CHECK (response_status IN (200,201,202)),
  response_body jsonb NOT NULL CHECK (jsonb_typeof(response_body)='object'),
  completed_at timestamptz NOT NULL,
  CHECK ((actor_type='HUMAN' AND login_account_id IS NOT NULL AND service_identity_id IS NULL AND requested_by_login_account_id IS NULL) OR (actor_type='SERVICE' AND service_identity_id IS NOT NULL AND login_account_id IS NULL)),
  CHECK (response_body->>'request_id' IS NOT DISTINCT FROM request_id::text),
  UNIQUE(company_id, idempotency_key),
  UNIQUE(company_id, request_id)
);
ALTER TABLE sales.c2_billing_command_receipt ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_billing_command_receipt FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_billing_command_receipt FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_append_only BEFORE UPDATE OR DELETE ON sales.c2_billing_command_receipt FOR EACH ROW EXECUTE FUNCTION sales.c2_reject_evidence_mutation();
