import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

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

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const serverKey = findMidtransKey();
    if (!serverKey) {
      return new Response(
        JSON.stringify({
          error: "MIDTRANS_SERVER_KEY belum diatur di Supabase Edge Function Secrets.",
          code: "MISSING_MIDTRANS_KEY",
        }),
        { status: 503, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const isProd = Deno.env.get("MIDTRANS_IS_PRODUCTION") === "true";
    const snapUrl = isProd
      ? "https://app.midtrans.com/snap/v1/transactions"
      : "https://app.sandbox.midtrans.com/snap/v1/transactions";

    const body = await req.json();
    const amount = Number(body.amount ?? 0);
    const kontrakanId = String(body.kontrakan_id ?? "");
    const kontrakanTitle = String(body.kontrakan_title ?? "KontrakanKita");
    const paymentKind = body.payment_kind === "pelunasan" ? "pelunasan" : "dp";
    const durationMonths = Number(body.duration_months ?? 1);
    const isSplitBill = Boolean(body.is_split_bill ?? false);
    const splitWithCount = Number(body.split_with_count ?? 1);
    const customerName = String(body.customer_name ?? "Penyewa KontrakanKita");
    const customerEmail = String(body.customer_email ?? "penyewa@kontrakankita.id");
    const customerPhone = String(body.customer_phone ?? "083877737631");
    const userId = body.user_id ? String(body.user_id) : null;

    if (!kontrakanId || !Number.isFinite(amount) || amount <= 0) {
      return new Response(
        JSON.stringify({ error: "kontrakan_id dan amount (> 0) wajib diisi." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const orderId = `KK-${paymentKind.toUpperCase()}-${Date.now()}-${Math.floor(Math.random() * 900 + 100)}`;
    const authHeader = "Basic " + btoa(`${serverKey}:`);
    const itemName = `${paymentKind === "dp" ? "DP Kunci Unit" : "Pelunasan Sewa"} - ${kontrakanTitle}`.slice(0, 50);

    const midtransRes = await fetch(snapUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/json",
        "Authorization": authHeader,
      },
      body: JSON.stringify({
        transaction_details: {
          order_id: orderId,
          gross_amount: Math.round(amount),
        },
        item_details: [
          {
            id: kontrakanId.slice(0, 50),
            price: Math.round(amount),
            quantity: 1,
            name: itemName,
          },
        ],
        customer_details: {
          first_name: customerName.slice(0, 50),
          email: customerEmail,
          phone: customerPhone,
        },
      }),
    });

    const midtransData = await midtransRes.json();
    if (!midtransRes.ok || !midtransData.token) {
      return new Response(
        JSON.stringify({
          error: midtransData.error_messages?.join(", ") || "Gagal membuat transaksi Midtrans.",
          details: midtransData,
        }),
        { status: 502, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
    const validUuid = userId && uuidRegex.test(userId) ? userId : null;

    if (supabaseUrl && serviceRoleKey) {
      await fetch(`${supabaseUrl}/rest/v1/payments`, {
        method: "POST",
        headers: {
          "apikey": serviceRoleKey,
          "Authorization": `Bearer ${serviceRoleKey}`,
          "Content-Type": "application/json",
          "Prefer": "return=minimal",
        },
        body: JSON.stringify({
          order_id: orderId,
          user_id: validUuid,
          kontrakan_id: kontrakanId,
          kontrakan_title: kontrakanTitle,
          payment_kind: paymentKind,
          amount: Math.round(amount),
          duration_months: durationMonths,
          is_split_bill: isSplitBill,
          split_with_count: splitWithCount,
          status: "pending",
          snap_token: midtransData.token,
          redirect_url: midtransData.redirect_url,
        }),
      });
    }

    return new Response(
      JSON.stringify({
        order_id: orderId,
        token: midtransData.token,
        redirect_url: midtransData.redirect_url,
        is_sandbox: !isProd,
      }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: `Server error: ${err}` }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});