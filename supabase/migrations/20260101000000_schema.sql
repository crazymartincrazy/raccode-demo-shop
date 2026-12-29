-- Northstar Supply customer portal schema.
-- Intentionally contains 4 realistic access-control flaws for Raccode demo.

create table public.products (
  id uuid primary key default gen_random_uuid(),
  sku text not null unique,
  name text not null,
  price_cents integer not null check (price_cents >= 0),
  in_stock boolean not null default true
);

create table public.profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users (id) on delete cascade,
  full_name text not null,
  shipping_address text not null default '',
  tier text not null default 'standard' check (tier in ('standard', 'vip'))
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  product_id uuid not null references public.products (id) on delete restrict,
  status text not null default 'pending' check (status in ('pending', 'paid', 'shipped')),
  total_cents integer not null check (total_cents >= 0),
  notes text not null default ''
);

alter table public.products enable row level security;
alter table public.profiles enable row level security;
alter table public.orders enable row level security;

revoke all on all tables in schema public from anon, authenticated;
grant select on public.products to anon, authenticated;
grant select, insert, update, delete on public.profiles, public.orders to authenticated;
grant all on all tables in schema public to service_role;

-- Public catalog (intentionally readable by everyone).
create policy "everyone reads products" on public.products
  for select using (true);

-- FLAW 1: any signed-in user can read all customer profiles and shipping addresses.
create policy "read profiles" on public.profiles
  for select to authenticated using (true);

create policy "create own profile" on public.profiles
  for insert to authenticated with check (user_id = auth.uid());

create policy "update own profile" on public.profiles
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- FLAW 2: any signed-in user can read and update every customer's orders.
create policy "read orders" on public.orders
  for select to authenticated using (true);

create policy "create own orders" on public.orders
  for insert to authenticated with check (user_id = auth.uid());

create policy "update orders" on public.orders
  for update to authenticated using (true);

-- Private customer invoices bucket.
insert into storage.buckets (id, name, public)
values ('invoices', 'invoices', false);

-- FLAW 3: missing owner folder check allows any signed-in user to download any invoice.
create policy "read invoices" on storage.objects
  for select to authenticated
  using (bucket_id = 'invoices');

create policy "upload own invoices" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'invoices'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- FLAW 4: SECURITY DEFINER RPC callable by anon and authenticated without checking order ownership.
create function public.get_order_total(p_order_id uuid) returns integer
language sql stable security definer set search_path = ''
as $$
  select o.total_cents from public.orders o where o.id = p_order_id;
$$;

revoke execute on all functions in schema public from public;
grant execute on function public.get_order_total(uuid) to anon, authenticated, service_role;
