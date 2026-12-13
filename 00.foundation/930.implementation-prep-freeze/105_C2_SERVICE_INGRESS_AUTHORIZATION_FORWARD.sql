-- Proposed additive Login/Auth-owned resolver for verified service ingress only.
-- No credential authentication occurs here; caller must already be a trusted authenticated gateway.
-- Never execute against production without separate reviewed DB GO.
CREATE FUNCTION security.c2_has_verified_ingress_permission(
  p_service_identity_id uuid,
  p_service_credential_id uuid,
  p_authorization_version bigint,
  p_company_id uuid,
  p_module_code text,
  p_resource_code text,
  p_action_code text,
  p_required_role_code text
) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = ''
AS $c2_service_auth$
 SELECT COALESCE(EXISTS (
   SELECT 1
   FROM security.service_identity AS si
   JOIN security.service_credential AS sc
     ON sc.service_identity_id=si.service_identity_id
   JOIN security.service_company_access AS ca
     ON ca.service_identity_id=si.service_identity_id
   JOIN security.service_role_assignment AS sra
     ON sra.service_identity_id=si.service_identity_id
    AND sra.service_company_access_id=ca.service_company_access_id
   JOIN security.role_definition AS rd ON rd.role_definition_id=sra.role_definition_id
   JOIN security.role_permission AS rp ON rp.role_definition_id=rd.role_definition_id
   JOIN security.permission_definition AS pd ON pd.permission_definition_id=rp.permission_definition_id
   WHERE si.service_identity_id=p_service_identity_id
     AND si.status='ACTIVE'
     AND si.authorization_version=p_authorization_version
     AND sc.service_credential_id=p_service_credential_id
     AND sc.status='ACTIVE' AND sc.revoked_at IS NULL
     AND sc.valid_from<=pg_catalog.now()
     AND (sc.expires_at IS NULL OR pg_catalog.now()<sc.expires_at)
     AND ca.company_id=p_company_id AND ca.status='ACTIVE'
     AND ca.effective_from<=pg_catalog.now()
     AND (ca.effective_to IS NULL OR pg_catalog.now()<ca.effective_to)
     AND sra.status='ACTIVE' AND sra.effective_from<=pg_catalog.now()
     AND (sra.effective_to IS NULL OR pg_catalog.now()<sra.effective_to)
     AND rd.status='ACTIVE' AND rd.scope_type='company' AND rd.role_category='service'
     AND rd.role_origin='MODULE_BUILTIN' AND rd.owner_company_id IS NULL
     AND rd.module_code=p_module_code AND rd.role_code=p_required_role_code
     AND rp.status='ACTIVE' AND rp.effective_from<=pg_catalog.now()
     AND (rp.effective_to IS NULL OR pg_catalog.now()<rp.effective_to)
     AND pd.status='ACTIVE' AND pd.module_code=p_module_code
     AND pd.resource_code=p_resource_code AND pd.action_code=p_action_code
 ), false);
$c2_service_auth$;
REVOKE ALL ON FUNCTION security.c2_has_verified_ingress_permission(uuid,uuid,bigint,uuid,text,text,text,text) FROM PUBLIC, anon, authenticated, service_role;
-- No GRANT: real runtime caller, credential binding and function ownership still require approval.
