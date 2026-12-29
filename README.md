# Northstar Supply — Raccode Demo Shop

This is an **intentionally vulnerable** Next.js + Supabase customer portal created to demonstrate how [Raccode](https://raccode.dev) finds, proves, and fixes access-control flaws in an isolated sandbox.

> **Do not deploy this repository to production.** It contains deliberate Row-Level Security (RLS), Storage, and RPC authorization flaws for demonstration purposes.

## What this app models

A small B2C customer portal backed by Supabase:

- `public.products` — public product catalog (intentionally readable without signing in)
- `public.profiles` — customer profiles and shipping addresses (private to each customer)
- `public.orders` — customer orders and statuses (private to each customer)
- `storage.buckets` (`invoices`) — private per-customer PDF invoices under `<user_id>/...`
- `public.get_order_total(p_order_id uuid)` — RPC returning an order total (intended for the order owner only)

## Intentional access-control flaws

1. **Open `profiles` SELECT policy** — `using (true)` lets any signed-in customer read every other customer's full name and shipping address.
2. **Open `orders` SELECT and UPDATE policies** — `using (true)` lets any signed-in customer read and modify another customer's orders.
3. **Unscoped `invoices` storage SELECT policy** — checks `bucket_id = 'invoices'` without checking the owner folder, letting any signed-in user download other customers' invoices.
4. **Over-privileged `get_order_total` RPC** — `SECURITY DEFINER` function granted to `anon` and `authenticated` without checking `user_id = auth.uid()`.

## Raccode verification

Raccode runs against an isolated copy of this repository in a throwaway sandbox, attacks it with test actors, proves each hole, opens a pull request with a migration fix, and re-runs every attack and legitimate check against the fixed copy.

- Website: [raccode.dev](https://raccode.dev)
- Security & sandbox isolation: [raccode.dev/security](https://raccode.dev/security)

<!-- pre-launch gate PR check 1 -->
<!-- pre-launch gate PR check 2 (builder) -->
<!-- pre-launch gate PR check 3 (builder active) -->
<!-- pre-launch gate PR check 4 (builder + pull_requests=true) -->
