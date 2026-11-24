-- Add indexes for provider and deposit foreign keys and avoid per-row auth checks.
create index if not exists provider_integrations_created_by_idx
  on public.provider_integrations (created_by);
create index if not exists provider_integrations_service_id_idx
  on public.provider_integrations (service_id);
create index if not exists wallet_deposit_requests_reviewed_by_idx
  on public.wallet_deposit_requests (reviewed_by);
create index if not exists wallet_deposit_requests_user_id_idx
  on public.wallet_deposit_requests (user_id);

drop policy if exists provider_integrations_admin_insert on public.provider_integrations;
create policy provider_integrations_admin_insert
  on public.provider_integrations
  for insert
  to authenticated
  with check (
    (select private.is_admin())
    and (
      created_by is null
      or created_by = (select auth.uid())
    )
  );
