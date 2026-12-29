import type { ReactNode } from "react";

export const metadata = {
  title: "Northstar Supply — Customer Portal",
  description: "Intentionally vulnerable Next.js + Supabase demo app for Raccode.",
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body style={{ fontFamily: "system-ui, sans-serif", margin: 0, padding: "2rem", background: "#0b0d12", color: "#e8ecf1" }}>
        {children}
      </body>
    </html>
  );
}
