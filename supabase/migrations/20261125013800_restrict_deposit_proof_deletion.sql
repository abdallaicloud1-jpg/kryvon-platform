-- Deposit evidence is retained after submission; only the owner may delete it.
drop policy if exists "deposit_proofs_owner_delete_admin" on storage.objects;
create policy "deposit_proofs_admin_delete" on storage.objects
for delete to authenticated
using (bucket_id='deposit-proofs' and (select private.is_admin()));
