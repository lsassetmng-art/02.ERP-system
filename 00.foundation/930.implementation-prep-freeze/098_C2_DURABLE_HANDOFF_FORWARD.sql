-- C2 durable wire evidence. Design-owned SQL fragment, not authorization to apply.
-- Prerequisites: approved CRM/SFA schemas, core.company, security.service_identity.
-- Full deployment must compose with owner command/grant policies. No client table access.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL lock_timeout='5s';
SET LOCAL statement_timeout='60s';
SET LOCAL search_path=pg_catalog;
DO $precheck$
BEGIN
 IF to_regnamespace('crm') IS NULL OR to_regnamespace('sfa') IS NULL OR to_regnamespace('sales') IS NULL THEN RAISE EXCEPTION 'C2 owner schema missing'; END IF;
END;
$precheck$;

CREATE FUNCTION crm.c2_guard_wire_evidence() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' OR TG_ARGV[0]='inbox' THEN RAISE EXCEPTION 'C2 wire evidence is immutable'; END IF;
 IF (to_jsonb(NEW) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) THEN RAISE EXCEPTION 'C2 released wire identity/payload is immutable'; END IF;
 IF OLD.acknowledged_at IS NOT NULL AND (NEW.acknowledged_at,NEW.consumer_decision,NEW.consumer_reference) IS DISTINCT FROM (OLD.acknowledged_at,OLD.consumer_decision,OLD.consumer_reference) THEN RAISE EXCEPTION 'C2 acknowledgement cannot be rewritten'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION crm.c2_guard_wire_evidence() FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE crm.c2_outbox (
  outbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_outbox_id uuid,
  release_actor jsonb NOT NULL CHECK (jsonb_typeof(release_actor)='object'),
  released_at timestamptz NOT NULL,
  delivery_state text NOT NULL DEFAULT 'pending' CHECK (delivery_state IN ('pending','processing','retry_wait','sent','failed','cancelled','conflict')),
  attempt_count bigint NOT NULL DEFAULT 0 CHECK (attempt_count>=0),
  next_attempt_at timestamptz,
  lease_until timestamptz,
  lease_token uuid,
  last_error_code text,
  last_error_message text,
  acknowledged_at timestamptz,
  consumer_decision text CHECK (consumer_decision IN ('accepted','rejected')),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  CHECK ((delivery_state='processing' AND lease_until IS NOT NULL AND lease_token IS NOT NULL) OR (delivery_state<>'processing' AND lease_until IS NULL AND lease_token IS NULL)),
  CHECK ((acknowledged_at IS NULL AND consumer_decision IS NULL AND consumer_reference IS NULL) OR (acknowledged_at IS NOT NULL AND consumer_decision IS NOT NULL)),
  CHECK (consumer_decision IS DISTINCT FROM 'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='crm_to_sfa_lead_candidate' AND source_module='03.crm' AND target_module='02.sfa')),
  CHECK (predecessor_outbox_id IS NULL OR predecessor_outbox_id<>outbox_id),
  UNIQUE(company_id,outbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,outbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_outbox_id) REFERENCES crm.c2_outbox(company_id,source_module,contract_name,package_id,outbox_id)
);
ALTER TABLE crm.c2_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.c2_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.c2_outbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON crm.c2_outbox FOR EACH ROW EXECUTE FUNCTION crm.c2_guard_wire_evidence('outbox');
CREATE INDEX c2_outbox_claim_idx ON crm.c2_outbox(company_id,delivery_state,next_attempt_at,lease_until);

CREATE TABLE crm.c2_inbox (
  inbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_inbox_id uuid,
  received_at timestamptz NOT NULL,
  source_service_identity_id uuid NOT NULL REFERENCES security.service_identity(service_identity_id),
  decision text NOT NULL CHECK (decision IN ('accepted','rejected')),
  decision_code text NOT NULL CHECK (btrim(decision_code)<>''),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  decided_at timestamptz NOT NULL CHECK (decided_at>=received_at),
  decision_actor jsonb NOT NULL CHECK (jsonb_typeof(decision_actor)='object'),
  CHECK (decision<>'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='order_to_crm_customer_lifecycle_feedback' AND source_module='04.order-management' AND target_module='03.crm')
    OR (contract_name='billing_to_crm_customer_billing_signal' AND source_module='05.billing' AND target_module='03.crm')),
  CHECK (predecessor_inbox_id IS NULL OR predecessor_inbox_id<>inbox_id),
  UNIQUE(company_id,inbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,inbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_inbox_id) REFERENCES crm.c2_inbox(company_id,source_module,contract_name,package_id,inbox_id)
);
ALTER TABLE crm.c2_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE crm.c2_inbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE crm.c2_inbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON crm.c2_inbox FOR EACH ROW EXECUTE FUNCTION crm.c2_guard_wire_evidence('inbox');

CREATE FUNCTION sfa.c2_guard_wire_evidence() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' OR TG_ARGV[0]='inbox' THEN RAISE EXCEPTION 'C2 wire evidence is immutable'; END IF;
 IF (to_jsonb(NEW) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) THEN RAISE EXCEPTION 'C2 released wire identity/payload is immutable'; END IF;
 IF OLD.acknowledged_at IS NOT NULL AND (NEW.acknowledged_at,NEW.consumer_decision,NEW.consumer_reference) IS DISTINCT FROM (OLD.acknowledged_at,OLD.consumer_decision,OLD.consumer_reference) THEN RAISE EXCEPTION 'C2 acknowledgement cannot be rewritten'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sfa.c2_guard_wire_evidence() FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sfa.c2_outbox (
  outbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_outbox_id uuid,
  release_actor jsonb NOT NULL CHECK (jsonb_typeof(release_actor)='object'),
  released_at timestamptz NOT NULL,
  delivery_state text NOT NULL DEFAULT 'pending' CHECK (delivery_state IN ('pending','processing','retry_wait','sent','failed','cancelled','conflict')),
  attempt_count bigint NOT NULL DEFAULT 0 CHECK (attempt_count>=0),
  next_attempt_at timestamptz,
  lease_until timestamptz,
  lease_token uuid,
  last_error_code text,
  last_error_message text,
  acknowledged_at timestamptz,
  consumer_decision text CHECK (consumer_decision IN ('accepted','rejected')),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  CHECK ((delivery_state='processing' AND lease_until IS NOT NULL AND lease_token IS NOT NULL) OR (delivery_state<>'processing' AND lease_until IS NULL AND lease_token IS NULL)),
  CHECK ((acknowledged_at IS NULL AND consumer_decision IS NULL AND consumer_reference IS NULL) OR (acknowledged_at IS NOT NULL AND consumer_decision IS NOT NULL)),
  CHECK (consumer_decision IS DISTINCT FROM 'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='sfa_to_sales_quote_request_basis' AND source_module='02.sfa' AND target_module='01.sales')),
  CHECK (predecessor_outbox_id IS NULL OR predecessor_outbox_id<>outbox_id),
  UNIQUE(company_id,outbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,outbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_outbox_id) REFERENCES sfa.c2_outbox(company_id,source_module,contract_name,package_id,outbox_id)
);
ALTER TABLE sfa.c2_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.c2_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.c2_outbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sfa.c2_outbox FOR EACH ROW EXECUTE FUNCTION sfa.c2_guard_wire_evidence('outbox');
CREATE INDEX c2_outbox_claim_idx ON sfa.c2_outbox(company_id,delivery_state,next_attempt_at,lease_until);

CREATE TABLE sfa.c2_inbox (
  inbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_inbox_id uuid,
  received_at timestamptz NOT NULL,
  source_service_identity_id uuid NOT NULL REFERENCES security.service_identity(service_identity_id),
  decision text NOT NULL CHECK (decision IN ('accepted','rejected')),
  decision_code text NOT NULL CHECK (btrim(decision_code)<>''),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  decided_at timestamptz NOT NULL CHECK (decided_at>=received_at),
  decision_actor jsonb NOT NULL CHECK (jsonb_typeof(decision_actor)='object'),
  CHECK (decision<>'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='crm_to_sfa_lead_candidate' AND source_module='03.crm' AND target_module='02.sfa')
    OR (contract_name='sales_to_sfa_quote_feedback' AND source_module='01.sales' AND target_module='02.sfa')
    OR (contract_name='order_to_sfa_win_loss_feedback' AND source_module='04.order-management' AND target_module='02.sfa')),
  CHECK (predecessor_inbox_id IS NULL OR predecessor_inbox_id<>inbox_id),
  UNIQUE(company_id,inbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,inbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_inbox_id) REFERENCES sfa.c2_inbox(company_id,source_module,contract_name,package_id,inbox_id)
);
ALTER TABLE sfa.c2_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sfa.c2_inbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sfa.c2_inbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sfa.c2_inbox FOR EACH ROW EXECUTE FUNCTION sfa.c2_guard_wire_evidence('inbox');

CREATE FUNCTION sales.c2_sales_guard_wire_evidence() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' OR TG_ARGV[0]='inbox' THEN RAISE EXCEPTION 'C2 wire evidence is immutable'; END IF;
 IF (to_jsonb(NEW) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) THEN RAISE EXCEPTION 'C2 released wire identity/payload is immutable'; END IF;
 IF OLD.acknowledged_at IS NOT NULL AND (NEW.acknowledged_at,NEW.consumer_decision,NEW.consumer_reference) IS DISTINCT FROM (OLD.acknowledged_at,OLD.consumer_decision,OLD.consumer_reference) THEN RAISE EXCEPTION 'C2 acknowledgement cannot be rewritten'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_sales_guard_wire_evidence() FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.c2_sales_outbox (
  outbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_outbox_id uuid,
  release_actor jsonb NOT NULL CHECK (jsonb_typeof(release_actor)='object'),
  released_at timestamptz NOT NULL,
  delivery_state text NOT NULL DEFAULT 'pending' CHECK (delivery_state IN ('pending','processing','retry_wait','sent','failed','cancelled','conflict')),
  attempt_count bigint NOT NULL DEFAULT 0 CHECK (attempt_count>=0),
  next_attempt_at timestamptz,
  lease_until timestamptz,
  lease_token uuid,
  last_error_code text,
  last_error_message text,
  acknowledged_at timestamptz,
  consumer_decision text CHECK (consumer_decision IN ('accepted','rejected')),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  CHECK ((delivery_state='processing' AND lease_until IS NOT NULL AND lease_token IS NOT NULL) OR (delivery_state<>'processing' AND lease_until IS NULL AND lease_token IS NULL)),
  CHECK ((acknowledged_at IS NULL AND consumer_decision IS NULL AND consumer_reference IS NULL) OR (acknowledged_at IS NOT NULL AND consumer_decision IS NOT NULL)),
  CHECK (consumer_decision IS DISTINCT FROM 'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='sales_to_order_authorized_order_basis' AND source_module='01.sales' AND target_module='04.order-management')
    OR (contract_name='sales_to_sfa_quote_feedback' AND source_module='01.sales' AND target_module='02.sfa')),
  CHECK (predecessor_outbox_id IS NULL OR predecessor_outbox_id<>outbox_id),
  UNIQUE(company_id,outbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,outbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_outbox_id) REFERENCES sales.c2_sales_outbox(company_id,source_module,contract_name,package_id,outbox_id)
);
ALTER TABLE sales.c2_sales_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_sales_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_sales_outbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sales.c2_sales_outbox FOR EACH ROW EXECUTE FUNCTION sales.c2_sales_guard_wire_evidence('outbox');
CREATE INDEX c2_sales_outbox_claim_idx ON sales.c2_sales_outbox(company_id,delivery_state,next_attempt_at,lease_until);

CREATE TABLE sales.c2_sales_inbox (
  inbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_inbox_id uuid,
  received_at timestamptz NOT NULL,
  source_service_identity_id uuid NOT NULL REFERENCES security.service_identity(service_identity_id),
  decision text NOT NULL CHECK (decision IN ('accepted','rejected')),
  decision_code text NOT NULL CHECK (btrim(decision_code)<>''),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  decided_at timestamptz NOT NULL CHECK (decided_at>=received_at),
  decision_actor jsonb NOT NULL CHECK (jsonb_typeof(decision_actor)='object'),
  CHECK (decision<>'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='sfa_to_sales_quote_request_basis' AND source_module='02.sfa' AND target_module='01.sales')
    OR (contract_name='order_to_sales_conversion_feedback' AND source_module='04.order-management' AND target_module='01.sales')
    OR (contract_name='billing_to_sales_invoice_feedback' AND source_module='05.billing' AND target_module='01.sales')),
  CHECK (predecessor_inbox_id IS NULL OR predecessor_inbox_id<>inbox_id),
  UNIQUE(company_id,inbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,inbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_inbox_id) REFERENCES sales.c2_sales_inbox(company_id,source_module,contract_name,package_id,inbox_id)
);
ALTER TABLE sales.c2_sales_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_sales_inbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_sales_inbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sales.c2_sales_inbox FOR EACH ROW EXECUTE FUNCTION sales.c2_sales_guard_wire_evidence('inbox');

CREATE FUNCTION sales.c2_order_guard_wire_evidence() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' OR TG_ARGV[0]='inbox' THEN RAISE EXCEPTION 'C2 wire evidence is immutable'; END IF;
 IF (to_jsonb(NEW) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) THEN RAISE EXCEPTION 'C2 released wire identity/payload is immutable'; END IF;
 IF OLD.acknowledged_at IS NOT NULL AND (NEW.acknowledged_at,NEW.consumer_decision,NEW.consumer_reference) IS DISTINCT FROM (OLD.acknowledged_at,OLD.consumer_decision,OLD.consumer_reference) THEN RAISE EXCEPTION 'C2 acknowledgement cannot be rewritten'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_order_guard_wire_evidence() FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.c2_order_outbox (
  outbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_outbox_id uuid,
  release_actor jsonb NOT NULL CHECK (jsonb_typeof(release_actor)='object'),
  released_at timestamptz NOT NULL,
  delivery_state text NOT NULL DEFAULT 'pending' CHECK (delivery_state IN ('pending','processing','retry_wait','sent','failed','cancelled','conflict')),
  attempt_count bigint NOT NULL DEFAULT 0 CHECK (attempt_count>=0),
  next_attempt_at timestamptz,
  lease_until timestamptz,
  lease_token uuid,
  last_error_code text,
  last_error_message text,
  acknowledged_at timestamptz,
  consumer_decision text CHECK (consumer_decision IN ('accepted','rejected')),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  CHECK ((delivery_state='processing' AND lease_until IS NOT NULL AND lease_token IS NOT NULL) OR (delivery_state<>'processing' AND lease_until IS NULL AND lease_token IS NULL)),
  CHECK ((acknowledged_at IS NULL AND consumer_decision IS NULL AND consumer_reference IS NULL) OR (acknowledged_at IS NOT NULL AND consumer_decision IS NOT NULL)),
  CHECK (consumer_decision IS DISTINCT FROM 'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='order_to_billing_invoice_request' AND source_module='04.order-management' AND target_module='05.billing')
    OR (contract_name='order_to_sales_conversion_feedback' AND source_module='04.order-management' AND target_module='01.sales')
    OR (contract_name='order_to_sfa_win_loss_feedback' AND source_module='04.order-management' AND target_module='02.sfa')
    OR (contract_name='order_to_crm_customer_lifecycle_feedback' AND source_module='04.order-management' AND target_module='03.crm')),
  CHECK (predecessor_outbox_id IS NULL OR predecessor_outbox_id<>outbox_id),
  UNIQUE(company_id,outbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,outbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_outbox_id) REFERENCES sales.c2_order_outbox(company_id,source_module,contract_name,package_id,outbox_id)
);
ALTER TABLE sales.c2_order_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_order_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_order_outbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sales.c2_order_outbox FOR EACH ROW EXECUTE FUNCTION sales.c2_order_guard_wire_evidence('outbox');
CREATE INDEX c2_order_outbox_claim_idx ON sales.c2_order_outbox(company_id,delivery_state,next_attempt_at,lease_until);

CREATE TABLE sales.c2_order_inbox (
  inbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_inbox_id uuid,
  received_at timestamptz NOT NULL,
  source_service_identity_id uuid NOT NULL REFERENCES security.service_identity(service_identity_id),
  decision text NOT NULL CHECK (decision IN ('accepted','rejected')),
  decision_code text NOT NULL CHECK (btrim(decision_code)<>''),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  decided_at timestamptz NOT NULL CHECK (decided_at>=received_at),
  decision_actor jsonb NOT NULL CHECK (jsonb_typeof(decision_actor)='object'),
  CHECK (decision<>'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='sales_to_order_authorized_order_basis' AND source_module='01.sales' AND target_module='04.order-management')
    OR (contract_name='billing_to_order_billing_status_feedback' AND source_module='05.billing' AND target_module='04.order-management')),
  CHECK (predecessor_inbox_id IS NULL OR predecessor_inbox_id<>inbox_id),
  UNIQUE(company_id,inbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,inbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_inbox_id) REFERENCES sales.c2_order_inbox(company_id,source_module,contract_name,package_id,inbox_id)
);
ALTER TABLE sales.c2_order_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_order_inbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_order_inbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sales.c2_order_inbox FOR EACH ROW EXECUTE FUNCTION sales.c2_order_guard_wire_evidence('inbox');

CREATE FUNCTION sales.c2_billing_guard_wire_evidence() RETURNS trigger LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' OR TG_ARGV[0]='inbox' THEN RAISE EXCEPTION 'C2 wire evidence is immutable'; END IF;
 IF (to_jsonb(NEW) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY['delivery_state','attempt_count','next_attempt_at','lease_until','lease_token','last_error_code','last_error_message','acknowledged_at','consumer_decision','consumer_reference']::text[]) THEN RAISE EXCEPTION 'C2 released wire identity/payload is immutable'; END IF;
 IF OLD.acknowledged_at IS NOT NULL AND (NEW.acknowledged_at,NEW.consumer_decision,NEW.consumer_reference) IS DISTINCT FROM (OLD.acknowledged_at,OLD.consumer_decision,OLD.consumer_reference) THEN RAISE EXCEPTION 'C2 acknowledgement cannot be rewritten'; END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_billing_guard_wire_evidence() FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE sales.c2_billing_outbox (
  outbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_outbox_id uuid,
  release_actor jsonb NOT NULL CHECK (jsonb_typeof(release_actor)='object'),
  released_at timestamptz NOT NULL,
  delivery_state text NOT NULL DEFAULT 'pending' CHECK (delivery_state IN ('pending','processing','retry_wait','sent','failed','cancelled','conflict')),
  attempt_count bigint NOT NULL DEFAULT 0 CHECK (attempt_count>=0),
  next_attempt_at timestamptz,
  lease_until timestamptz,
  lease_token uuid,
  last_error_code text,
  last_error_message text,
  acknowledged_at timestamptz,
  consumer_decision text CHECK (consumer_decision IN ('accepted','rejected')),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  CHECK ((delivery_state='processing' AND lease_until IS NOT NULL AND lease_token IS NOT NULL) OR (delivery_state<>'processing' AND lease_until IS NULL AND lease_token IS NULL)),
  CHECK ((acknowledged_at IS NULL AND consumer_decision IS NULL AND consumer_reference IS NULL) OR (acknowledged_at IS NOT NULL AND consumer_decision IS NOT NULL)),
  CHECK (consumer_decision IS DISTINCT FROM 'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='billing_to_accounting_invoice_posting_basis' AND source_module='05.billing' AND target_module='30.accounting')
    OR (contract_name='billing_to_sales_invoice_feedback' AND source_module='05.billing' AND target_module='01.sales')
    OR (contract_name='billing_to_crm_customer_billing_signal' AND source_module='05.billing' AND target_module='03.crm')
    OR (contract_name='billing_to_order_billing_status_feedback' AND source_module='05.billing' AND target_module='04.order-management')),
  CHECK (predecessor_outbox_id IS NULL OR predecessor_outbox_id<>outbox_id),
  UNIQUE(company_id,outbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,outbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_outbox_id) REFERENCES sales.c2_billing_outbox(company_id,source_module,contract_name,package_id,outbox_id)
);
ALTER TABLE sales.c2_billing_outbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_billing_outbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_billing_outbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sales.c2_billing_outbox FOR EACH ROW EXECUTE FUNCTION sales.c2_billing_guard_wire_evidence('outbox');
CREATE INDEX c2_billing_outbox_claim_idx ON sales.c2_billing_outbox(company_id,delivery_state,next_attempt_at,lease_until);

CREATE TABLE sales.c2_billing_inbox (
  inbox_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  company_id uuid NOT NULL REFERENCES core.company(company_id),
  source_module text NOT NULL,
  target_module text NOT NULL,
  contract_name text NOT NULL,
  contract_version integer NOT NULL CHECK (contract_version=1),
  package_id uuid NOT NULL,
  package_version bigint NOT NULL CHECK (package_version BETWEEN 1 AND 9007199254740991),
  canonical_payload_text text NOT NULL CHECK (jsonb_typeof(canonical_payload_text::jsonb)='object'),
  payload_hash text NOT NULL CHECK (payload_hash ~ '^[0-9a-f]{64}$'),
  lineage_reference text NOT NULL CHECK (btrim(lineage_reference)<>''),
  predecessor_inbox_id uuid,
  received_at timestamptz NOT NULL,
  source_service_identity_id uuid NOT NULL REFERENCES security.service_identity(service_identity_id),
  decision text NOT NULL CHECK (decision IN ('accepted','rejected')),
  decision_code text NOT NULL CHECK (btrim(decision_code)<>''),
  consumer_reference jsonb CHECK (jsonb_typeof(consumer_reference)='object'),
  decided_at timestamptz NOT NULL CHECK (decided_at>=received_at),
  decision_actor jsonb NOT NULL CHECK (jsonb_typeof(decision_actor)='object'),
  CHECK (decision<>'accepted' OR consumer_reference IS NOT NULL),
  CHECK ((contract_name='order_to_billing_invoice_request' AND source_module='04.order-management' AND target_module='05.billing')),
  CHECK (predecessor_inbox_id IS NULL OR predecessor_inbox_id<>inbox_id),
  UNIQUE(company_id,inbox_id),
  UNIQUE(company_id,source_module,contract_name,package_id,package_version),
  UNIQUE(company_id,source_module,contract_name,package_id,inbox_id),
  FOREIGN KEY(company_id,source_module,contract_name,package_id,predecessor_inbox_id) REFERENCES sales.c2_billing_inbox(company_id,source_module,contract_name,package_id,inbox_id)
);
ALTER TABLE sales.c2_billing_inbox ENABLE ROW LEVEL SECURITY;
ALTER TABLE sales.c2_billing_inbox FORCE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE sales.c2_billing_inbox FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_wire_evidence_guard BEFORE UPDATE OR DELETE ON sales.c2_billing_inbox FOR EACH ROW EXECUTE FUNCTION sales.c2_billing_guard_wire_evidence('inbox');

-- Deny by default: command-specific RLS/grants must be composed in final migration.
-- Verify all ten relations exist with enabled and forced RLS, before commit.
DO $verify$
BEGIN
 IF (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname||'.'||c.relname IN ('crm.c2_outbox','crm.c2_inbox','sfa.c2_outbox','sfa.c2_inbox','sales.c2_sales_outbox','sales.c2_sales_inbox','sales.c2_order_outbox','sales.c2_order_inbox','sales.c2_billing_outbox','sales.c2_billing_inbox') AND c.relkind='r' AND c.relrowsecurity AND c.relforcerowsecurity) <> 10 THEN RAISE EXCEPTION 'C2 wire RLS gate failed'; END IF;
END;
$verify$;
COMMIT;
