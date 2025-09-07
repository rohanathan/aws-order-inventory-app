import { useEffect, useState } from "react";

const BASE_URL = "/api";

export default function Home() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [modalOpen, setModalOpen] = useState(false);
  const [selectedItem, setSelectedItem] = useState(null);
  const [form, setForm] = useState({ customerName: "", customerEmail: "", quantity: 1 });
  const [orderMsg, setOrderMsg] = useState("");
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    async function load() {
      try {
        const res = await fetch(`${BASE_URL}/inventory`);
        if (!res.ok) throw new Error(`Failed to load inventory (${res.status})`);
        const data = await res.json();
        setItems(Array.isArray(data.items) ? data.items : []);
      } catch (e) {
        setError(e.message || "Unable to fetch inventory");
      } finally {
        setLoading(false);
      }
    }
    load();
  }, []);

  function openOrder(item) {
    setSelectedItem(item);
    setForm({ customerName: "", customerEmail: "", quantity: 1 });
    setOrderMsg("");
    setModalOpen(true);
  }

  function closeModal() {
    setModalOpen(false);
    setSelectedItem(null);
  }

  async function submitOrder(e) {
    e.preventDefault();
    if (!selectedItem) return;
    setSubmitting(true);
    setOrderMsg("");
    try {
      const res = await fetch(`${BASE_URL}/orders`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          sku: selectedItem.sku,
          quantity: Number(form.quantity || 1),
          customerEmail: form.customerEmail,
          customerName: form.customerName,
        }),
      });
      if (!res.ok) throw new Error(`Order failed (${res.status})`);
      setOrderMsg("Order placed! You will receive an invoice shortly.");
    } catch (e) {
      setOrderMsg(e.message || "Order failed. Please try again.");
    } finally {
      setSubmitting(false);
    }
  }

  const styles = {
    page: { fontFamily: "system-ui, -apple-system, Segoe UI, Roboto, Arial", background: "#0b1220", minHeight: "100vh", color: "#e5e7eb" },
    container: { maxWidth: 1200, margin: "0 auto", padding: "24px 16px" },
    header: { display: "flex", justifyContent: "space-between", alignItems: "center", padding: "24px 0" },
    brand: { fontSize: 24, fontWeight: 700, color: "#93c5fd" },
    tagline: { color: "#9ca3af" },
    grid: { display: "grid", gridTemplateColumns: "repeat(auto-fill, minmax(260px, 1fr))", gap: 16, marginTop: 16 },
    card: { background: "#111827", border: "1px solid #1f2937", borderRadius: 12, overflow: "hidden", display: "flex", flexDirection: "column" },
    image: { width: "100%", height: 160, objectFit: "cover", background: "#0f172a" },
    body: { padding: 16, display: "flex", flexDirection: "column", gap: 8 },
    title: { fontWeight: 600, color: "#f3f4f6" },
    desc: { fontSize: 14, color: "#9ca3af", lineHeight: 1.4 },
    priceRow: { display: "flex", justifyContent: "space-between", alignItems: "center", marginTop: 8 },
    price: { fontWeight: 700, color: "#86efac" },
    stock: { fontSize: 12, color: "#a5b4fc" },
    button: { marginTop: 12, padding: "10px 12px", borderRadius: 8, background: "#2563eb", border: "1px solid #1d4ed8", color: "white", cursor: "pointer" },
    footer: { marginTop: 40, padding: "24px 0", borderTop: "1px solid #1f2937", color: "#9ca3af", fontSize: 14, textAlign: "center" },
    alert: { marginTop: 12, padding: 12, borderRadius: 8, background: "#0b3b0e", border: "1px solid #14532d", color: "#d1fae5" },
    error: { marginTop: 12, padding: 12, borderRadius: 8, background: "#3b0b0b", border: "1px solid #7f1d1d", color: "#fecaca" },
    modalOverlay: { position: "fixed", inset: 0, background: "rgba(0,0,0,0.6)", display: "flex", alignItems: "center", justifyContent: "center", padding: 16, zIndex: 50 },
    modal: { width: "100%", maxWidth: 520, background: "#0f172a", border: "1px solid #1f2937", borderRadius: 12, padding: 20 },
    formRow: { display: "flex", flexDirection: "column", gap: 6, marginTop: 10 },
    label: { fontSize: 13, color: "#cbd5e1" },
    input: { padding: "10px 12px", background: "#111827", border: "1px solid #374151", borderRadius: 8, color: "#e5e7eb" },
    actions: { display: "flex", gap: 8, marginTop: 14, justifyContent: "flex-end" },
    cancel: { padding: "10px 12px", borderRadius: 8, background: "#111827", border: "1px solid #374151", color: "#e5e7eb", cursor: "pointer" },
    submit: { padding: "10px 12px", borderRadius: 8, background: "#22c55e", border: "1px solid #16a34a", color: "#052e16", fontWeight: 700, cursor: "pointer" },
  };

  return (
    <div style={styles.page}>
      <div style={styles.container}>
        <header style={styles.header}>
          <div>
            <div style={styles.brand}>OrderInventory MVP</div>
            <div style={styles.tagline}>Simple e‑commerce frontend fetching from FastAPI behind ALB.</div>
          </div>
        </header>

        {loading && <div>Loading products…</div>}
        {error && <div style={styles.error}>Error: {error}</div>}

        {!loading && !error && (
          <section style={styles.grid}>
            {items.map((item) => (
              <article key={item.sku} style={styles.card}>
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={item.imageUrl} alt={item.name} style={styles.image} />
                <div style={styles.body}>
                  <div style={styles.title}>{item.name}</div>
                  <div style={styles.desc}>{item.description}</div>
                  <div style={styles.priceRow}>
                    <div style={styles.price}>{formatPrice(item.price)}</div>
                    <div style={styles.stock}>In stock: {item.stock}</div>
                  </div>
                  <button style={styles.button} onClick={() => openOrder(item)} disabled={Number(item.stock) <= 0}>
                    Place Order
                  </button>
                </div>
              </article>
            ))}
          </section>
        )}

        <footer style={styles.footer}>
          This demo lists inventory and posts orders to the backend. No product detail pages; all info is on the cards.
        </footer>
      </div>

      {modalOpen && selectedItem && (
        <div style={styles.modalOverlay} role="dialog" aria-modal="true">
          <div style={styles.modal}>
            <h2 style={{ margin: 0, color: "#f3f4f6" }}>Order: {selectedItem.name}</h2>
            <form onSubmit={submitOrder}>
              <div style={styles.formRow}>
                <label style={styles.label}>Customer Name</label>
                <input
                  style={styles.input}
                  value={form.customerName}
                  onChange={(e) => setForm({ ...form, customerName: e.target.value })}
                  placeholder="Jane Doe"
                  required
                />
              </div>
              <div style={styles.formRow}>
                <label style={styles.label}>Customer Email</label>
                <input
                  style={styles.input}
                  type="email"
                  value={form.customerEmail}
                  onChange={(e) => setForm({ ...form, customerEmail: e.target.value })}
                  placeholder="jane@example.com"
                  required
                />
              </div>
              <div style={styles.formRow}>
                <label style={styles.label}>Quantity</label>
                <input
                  style={styles.input}
                  type="number"
                  min={1}
                  max={Number(selectedItem.stock) || undefined}
                  value={form.quantity}
                  onChange={(e) => setForm({ ...form, quantity: e.target.value })}
                  required
                />
              </div>

              {orderMsg && (
                <div style={orderMsg.startsWith("Order placed!") ? styles.alert : styles.error}>{orderMsg}</div>
              )}

              <div style={styles.actions}>
                <button type="button" onClick={closeModal} style={styles.cancel} disabled={submitting}>
                  Cancel
                </button>
                <button type="submit" style={styles.submit} disabled={submitting}>
                  {submitting ? "Placing…" : "Place Order"}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

function formatPrice(value) {
  const num = Number(value);
  if (Number.isNaN(num)) return value;
  return new Intl.NumberFormat(undefined, { style: "currency", currency: "USD" }).format(num);
}

