"use client";

import { useEffect, useState } from "react";
import { supabase } from "@/lib/supabase";

type Product = { id: string; sku: string; name: string; price_cents: number; in_stock: boolean };
type Profile = { id: string; user_id: string; full_name: string; shipping_address: string; tier: string };
type Order = { id: string; user_id: string; product_id: string; status: string; total_cents: number; notes: string };

export default function PortalPage() {
  const [products, setProducts] = useState<Product[]>([]);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [orders, setOrders] = useState<Order[]>([]);
  const [orderTotal, setOrderTotal] = useState<number | null>(null);

  useEffect(() => {
    void (async () => {
      const { data: catalog } = await supabase.from("products").select("id, sku, name, price_cents, in_stock").limit(20);
      if (catalog) setProducts(catalog);

      const { data: sessionData } = await supabase.auth.getSession();
      if (!sessionData.session) return;

      const [{ data: prof }, { data: ord }] = await Promise.all([
        supabase.from("profiles").select("id, user_id, full_name, shipping_address, tier").maybeSingle(),
        supabase.from("orders").select("id, user_id, product_id, status, total_cents, notes").order("id"),
      ]);
      if (prof) setProfile(prof);
      if (ord) {
        setOrders(ord);
        if (ord[0]) {
          const { data: total } = await supabase.rpc("get_order_total", { p_order_id: ord[0].id });
          if (typeof total === "number") setOrderTotal(total);
        }
      }
    })();
  }, []);

  async function downloadInvoice(userId: string, orderId: string) {
    await supabase.storage.from("invoices").download(`${userId}/${orderId}.pdf`);
  }

  return (
    <main style={{ maxWidth: 820, margin: "0 auto" }}>
      <h1>Northstar Supply — Customer Portal</h1>
      <p>Demo Next.js + Supabase store used to showcase Raccode proof-driven security audits.</p>

      <section>
        <h2>Catalog ({products.length})</h2>
        <ul>
          {products.map((p) => (
            <li key={p.id}>
              {p.sku} — {p.name} (${(p.price_cents / 100).toFixed(2)})
            </li>
          ))}
        </ul>
      </section>

      {profile && (
        <section>
          <h2>Customer Profile</h2>
          <p>{profile.full_name} ({profile.tier}) — {profile.shipping_address}</p>
        </section>
      )}

      <section>
        <h2>Orders ({orders.length})</h2>
        {orderTotal !== null && <p>Latest order total (RPC): ${(orderTotal / 100).toFixed(2)}</p>}
        <ul>
          {orders.map((o) => (
            <li key={o.id}>
              Order {o.id.slice(0, 8)} — {o.status} — ${(o.total_cents / 100).toFixed(2)}{" "}
              <button type="button" onClick={() => void downloadInvoice(o.user_id, o.id)}>
                Download invoice
              </button>
            </li>
          ))}
        </ul>
      </section>
    </main>
  );
}
