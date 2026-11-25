-- Harden exposed public tables against privileges that bypass row-level security.
-- RLS does not protect TRUNCATE, and clients should never create triggers or references.
REVOKE TRUNCATE, REFERENCES, TRIGGER ON ALL TABLES IN SCHEMA public FROM anon, authenticated;

-- Keep the same protections for future tables created by the postgres migration role.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE TRUNCATE, REFERENCES, TRIGGER ON TABLES FROM anon, authenticated;
