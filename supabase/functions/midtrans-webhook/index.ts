import "jsr:@supabase/functions-js/edge-runtime.d.ts";

function findMidtransKey(): string | undefined {
  const direct = Deno.env.get("MIDTRANS_SERVER_KEY")?.trim();
  if (direct) return direct;
  const all = Deno.env.toObject();
  for (const [k, v] of Object.entries(all)) {
    const upper = k.toUpperCase();
    if (upper.includes("MIDTRANS") && v.trim().length > 0) {
      return v.trim();
    }
  }
  return undefined;
}

async function sha512Hex(input: string): Promise<string> {
  const bytes = new TextEncoder().encode(input);
  const digest = await crypto.subtle.digest("SHA-512", bytes);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  try {
    const serverKey = findMidtransKey();
    if (!serverKey) {
      return new Response(JSON.stringify({ error: "Missing server key" }), { status: 500 });
    }

    const payload = await req.json();
    const orderId = String(payload.order_id ?? "");
    const statusCode = String(payload.status_code ?? "");
    const grossAmount = String(payload.gross_amount ?? "");
    const signatureKey = String(payload.signature_key ?? "");
    const txStatus = String(payload.transaction_status ?? "pending");
    const paymentType = payload.payment_type ? String(payload.payment_type) : null;

    const signatureSecret = Deno.env.get("MIDTRANS_SIGNATURE_KEY")?.trim() || serverKey;
    const expectedSig = await sha512Hex(`${orderId}${statusCode}${grossAmount}${signatureSecret}`);
    if (!signatureKey || expectedSig !== signatureKey) {
      return new Response(JSON.stringify({ error: "Invalid signature" }), { status: 403 });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (supabaseUrl && serviceRoleKey) {
      await fetch(
        `${supabaseUrl}/rest/v1/payments?order_id=eq.${encodeURIComponent(orderId)}`,
        {
          method: "PATCH",
          headers: {
            "apikey": serviceRoleKey,
            "Authorization": `Bearer ${serviceRoleKey}`,
            "Content-Type": "application/json",
            "Prefer": "return=minimal",
          },
          body: JSON.stringify({
            status: txStatus,
            payment_type: paymentType,
            updated_at: new Date().toISOString(),
          }),
        },
      );
    }

    return new Response(JSON.stringify({ ok: true }), {
      status: 200,
      headers: { "Content-Type": "application/json" },
    });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), { status: 500 });
  }
});