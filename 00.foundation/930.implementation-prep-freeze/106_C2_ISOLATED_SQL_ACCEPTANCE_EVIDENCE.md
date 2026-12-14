# C2 isolated SQL acceptance evidence

Status: PASS for the existing schema-only rehearsal, not final production apply or runtime acceptance.

- Design HEAD tested: `50a31eb4ec31761bb8f4959dbf22ff15ef2c2325`; implementation HEAD: `21132502f9edabc5e193914f61c631254e11eea9`.
- Private CI run identity is retained in the local finalized evidence, not published to the public design repository. Run conclusion: success.
- Evidence: 033_C2_CI_FINALIZED_RESULT.txt (2026-12-14 JST, SHA256 37e7301a25e8c87c7dc7a8d160927c78041bcd325dd4206e6adab8ff07e643d0, recovered from the existing run; no new run). PostgreSQL 170006 and all seven installed extension versions matched; selected image `supabase/postgres:17.6.1.063`, local image ID `sha256:c79f99fc0785881687a1669fb5af37ff57c8c9aac968555c71545f5ad71388fb`. Image ID is the Docker image configuration identifier, not a registry manifest digest; on subsequent use compare actual image ID after pull and verify server/extension versions again.
- Five tested fragments (SHA256):
- ` 6da44f23d1a7e0996ebe078de422f008072825a140e1fcd398a923498334f3bc  096_C2_ROLE_CATALOG_FORWARD.sql`
- ` 1b2542fc5820effab6105820db7d77e07ea41f58d2b76266c2df2ee9231afc7f  098_C2_DURABLE_HANDOFF_FORWARD.sql`
- ` 0a505e3ce357be433faf84537f1ff2d0c12c0a5c2d31770308f7de7d6cec888a  099_C2_CORE_STORAGE_FORWARD.sql`
- ` 4f9c50e182230f9750490860ac521e21bf87a43535e31df2dc53e027fd636498  100_C2_AUXILIARY_STORAGE_FORWARD.sql`
- ` c103c44f7d46c99af5591834d8e2259b5cd0edcb78d9a34fdb070132361f17bc  105_C2_SERVICE_INGRESS_AUTHORIZATION_FORWARD.sql`
- Schema restore, SQL execution (51 new relations and six extensions), rollback schema and role fingerprint: PASS. Secret and branch cleanup: PASS. No canonical Git, production DB or AWS mutation. Source ACL/ownership not reproduced. No business rows exported. No AWS UI acceptance.
- Reuse this PASS for the exact five byte-identical fragments under the tested schema baseline. A subsequent SQL change, source schema drift, or addition of final runtime grants/cutover requires a new combined rehearsal, not another run of the unchanged baseline. Existing public compatibility view privileges, data-dependent constraint/transaction tests, actual role and service credentials, deployed caller inventory and production apply remain separate gates.
- CI operating rule: private dedicated repository, standard hosted Linux runner, one job with 15-minute timeout, no artifacts/cache, no payment method registration, no new AWS infrastructure; use only while free usage is available. Do not send business data or database connection credentials to CI. No automatic retry. Secret, test branch and runner cleanup must be verified. Keep existing AWS for UI acceptance.
