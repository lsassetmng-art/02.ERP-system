-- C2 additional final forward fragment. Assemble after 099,098,100,096,105.
-- Not covered by previous rehearsal. No standalone apply or COMMIT.
-- Existing 099 order root source_type is nonempty; direct entry evidence is its immutable canonical lineage.
ALTER TABLE sales.order_header ADD CONSTRAINT c2_direct_order_source_guard
CHECK (source_type <> 'direct_order' OR (authorized_order_basis_id IS NULL AND octet_length(lineage_reference) BETWEEN 1 AND 1024));
CREATE UNIQUE INDEX c2_direct_order_source_unique ON sales.order_header(company_id,lineage_reference) WHERE source_type='direct_order';

CREATE FUNCTION sales.c2_guard_numbered_root() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'C2 numbered root cannot be deleted'; END IF;
 IF NEW.company_id IS DISTINCT FROM OLD.company_id OR (to_jsonb(NEW)->>TG_ARGV[0]) IS DISTINCT FROM (to_jsonb(OLD)->>TG_ARGV[0]) THEN
   RAISE EXCEPTION 'C2 company and document number are immutable';
 END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_guard_numbered_root() FROM PUBLIC, anon, authenticated, service_role;
-- The SFA tables use an equivalent owner-local trigger function, not a shared write API.
CREATE FUNCTION sfa.c2_guard_numbered_root() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'C2 numbered root cannot be deleted'; END IF;
 IF NEW.company_id IS DISTINCT FROM OLD.company_id OR (to_jsonb(NEW)->>TG_ARGV[0]) IS DISTINCT FROM (to_jsonb(OLD)->>TG_ARGV[0]) THEN
   RAISE EXCEPTION 'C2 company and document number are immutable';
 END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sfa.c2_guard_numbered_root() FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_numbered_root BEFORE UPDATE OR DELETE ON sfa.sfa_lead FOR EACH ROW EXECUTE FUNCTION sfa.c2_guard_numbered_root('lead_number');
CREATE TRIGGER c2_numbered_root BEFORE UPDATE OR DELETE ON sfa.sfa_opportunity FOR EACH ROW EXECUTE FUNCTION sfa.c2_guard_numbered_root('opportunity_number');
CREATE TRIGGER c2_numbered_root BEFORE UPDATE OR DELETE ON sales.sales_quotation FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_numbered_root('quotation_no');
CREATE TRIGGER c2_numbered_root BEFORE UPDATE OR DELETE ON sales.order_header FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_numbered_root('order_no');
CREATE TRIGGER c2_numbered_root BEFORE UPDATE OR DELETE ON sales.billing_header FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_numbered_root('billing_no');

CREATE FUNCTION sales.c2_guard_order_source() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog AS $guard$
BEGIN
 IF NEW.source_type IS DISTINCT FROM OLD.source_type OR NEW.authorized_order_basis_id IS DISTINCT FROM OLD.authorized_order_basis_id OR
    (OLD.source_type='direct_order' AND NEW.lineage_reference IS DISTINCT FROM OLD.lineage_reference) THEN
  RAISE EXCEPTION 'C2 order source intent cannot change';
 END IF;
 RETURN NEW;
END;
$guard$;
REVOKE ALL ON FUNCTION sales.c2_guard_order_source() FROM PUBLIC, anon, authenticated, service_role;
CREATE TRIGGER c2_order_source BEFORE UPDATE ON sales.order_header FOR EACH ROW EXECUTE FUNCTION sales.c2_guard_order_source();
-- This guard does not authenticate evidence, validate canonical JSON, or prevent a privileged truncate.
-- Owner API canonicalizes the verified immutable reference; runtime has no DELETE/TRUNCATE or DDL capability.
