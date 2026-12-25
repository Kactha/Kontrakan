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
        JSON.stringify({ error: "MIDTRANS_SERVER_KEY belum diatur." }),
        { status: 503, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const body = await req.json();
    const orderId = String(body.order_id ?? "").trim();
    if (!orderId) {
      return new Response(
        JSON.stringify({ error: "order_id wajib diisi." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const isProd = Deno.env.get("MIDTRANS_IS_PRODUCTION") === "true";
    const statusUrl = isProd
      ? `https://api.midtrans.com/v2/${encodeURIComponent(orderId)}/status`
      : `https://api.sandbox.midtrans.com/v2/${encodeURIComponent(orderId)}/status`;

    const res = await fetch(statusUrl, {
      headers: {
        "Accept": "application/json",
        "Authorization": "Basic " + btoa(`${serverKey}:`),
      },
    });
    const data = await res.json();
    const txStatus = String(data.transaction_status ?? "pending");
    const fraudStatus = String(data.fraud_status ?? "");
    const paymentType = data.payment_type ? String(data.payment_type) : null;
    const isPaid =
      txStatus === "settlement" ||
      (txStatus === "capture" && (fraudStatus === "" || fraudStatus === "accept"));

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

    return new Response(
      JSON.stringify({
        order_id: orderId,
        transaction_status: txStatus,
        fraud_status: fraudStatus,
        payment_type: paymentType,
        is_paid: isPaid,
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