-- Profiles: each customer reads only their own row, writes are server only.
drop policy "read profiles" on public.profiles;
drop policy "create own profile" on public.profiles;
drop policy "update own profile" on public.profiles;

create policy "read profiles" on public.profiles
  for select to authenticated using (user_id = auth.uid());

revoke insert, update on public.profiles from anon, authenticated;

-- Orders: each customer reads only their own rows, writes are server only.
drop policy "read orders" on public.orders;
drop policy "create own orders" on public.orders;
drop policy "update orders" on public.orders;

create policy "read orders" on public.orders
  for select to authenticated using (user_id = auth.uid());

revoke insert, update on public.orders from anon, authenticated;

-- Invoices: each customer reads only their own folder, uploads are server only.
drop policy "read invoices" on storage.objects;
drop policy "upload own invoices" on storage.objects;

create policy "read invoices" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'invoices'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Order total: only for the order owner (and the server).
create or replace function public.get_order_total(p_order_id uuid) returns integer
language sql stable security definer set search_path = ''
as $$
  select o.total_cents from public.orders o
  where o.id = p_order_id
    and (o.user_id = auth.uid() or auth.role() = 'service_role');
$$;

revoke execute on function public.get_order_total(uuid) from public, anon;
