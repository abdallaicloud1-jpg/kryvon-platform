-- Newly created public RPCs should not be executable by anonymous clients by default.
REVOKE ALL ON FUNCTION public.admin_refund_service_order(uuid,text,text) FROM anon, PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE EXECUTE ON FUNCTIONS FROM anon, PUBLIC;
