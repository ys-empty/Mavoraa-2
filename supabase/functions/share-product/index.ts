// @ts-ignore Deno resolves URL imports at runtime; TypeScript's Node resolver does not.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

declare const Deno: {
  env: {
    get(name: string): string | undefined;
  };
  serve(handler: (request: Request) => Response | Promise<Response>): void;
};

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

function escapeHtml(value: unknown): string {
  return String(value ?? "").replace(/[&<>"']/g, (char) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[char] ?? char);
}

function htmlPage(title: string, description: string, imageUrl: string, canonical: string, appLink: string) {
  const safeTitle = escapeHtml(title);
  const safeDescription = escapeHtml(description);
  const safeImage = escapeHtml(imageUrl);
  const safeCanonical = escapeHtml(canonical);
  const safeAppLink = escapeHtml(appLink);
  return `<!doctype html>
<html lang="id"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${safeTitle} | MAVORA</title><meta name="description" content="${safeDescription}">
<meta property="og:type" content="product"><meta property="og:site_name" content="MAVORA">
<meta property="og:title" content="${safeTitle}"><meta property="og:description" content="${safeDescription}">
<meta property="og:image" content="${safeImage}"><meta property="og:image:alt" content="${safeTitle}">
<meta property="og:url" content="${safeCanonical}">
<meta name="twitter:card" content="summary_large_image"><meta name="twitter:title" content="${safeTitle}">
<meta name="twitter:description" content="${safeDescription}"><meta name="twitter:image" content="${safeImage}">
<link rel="canonical" href="${safeCanonical}">
<style>
body{font-family:Arial,sans-serif;background:#f5f8fc;color:#172033;margin:0;padding:24px}
main{max-width:520px;margin:32px auto;background:white;border-radius:20px;overflow:hidden;box-shadow:0 8px 28px #0b25401a}
img{display:block;width:100%;aspect-ratio:1.2;object-fit:cover;background:#e8f1fc}
section{padding:22px}h1{font-size:22px;margin:0 0 8px}.brand{font-size:12px;color:#0875e8;font-weight:700;letter-spacing:.08em;margin-bottom:12px}
p{line-height:1.5;color:#526176}.btn{display:block;text-align:center;background:#0875e8;color:white;text-decoration:none;padding:14px;border-radius:14px;font-weight:700}
</style></head><body><main>
${imageUrl ? `<img src="${safeImage}" alt="${safeTitle}">` : ""}
<section><div class="brand">MAVORA • MARKETPLACE MAHASISWA</div><h1>${safeTitle}</h1>
<p>${safeDescription}</p><a class="btn" id="open-app" href="${safeAppLink}">Buka di aplikasi MAVORA</a></section>
</main>
<script>
const appButton = document.getElementById("open-app");
if (appButton) {
  appButton.addEventListener("click", (event) => {
    event.preventDefault();
    window.location.href = ${JSON.stringify(appLink)};
    // Jika aplikasi tidak terpasang, tetap tampilkan preview produk di browser.
    window.setTimeout(() => {
      if (document.visibilityState === "visible") {
        window.location.replace(${JSON.stringify(canonical)});
      }
    }, 1300);
  });
}
</script>
</body></html>`;
}

Deno.serve(async (request: Request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (request.method !== "GET") return new Response("Method not allowed", {
    status: 405, headers: { ...corsHeaders, "Allow": "GET, OPTIONS" },
  });

  const requestUrl = new URL(request.url);
  const productId = requestUrl.searchParams.get("id") ?? "";
  const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  if (!uuidPattern.test(productId)) return new Response("Link produk tidak valid.", {
    status: 400, headers: { ...corsHeaders, "Content-Type": "text/plain; charset=utf-8" },
  });

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceRoleKey) return new Response("Konfigurasi server belum lengkap.", { status: 500 });

  // Service-role key hanya dipakai di server Edge Function, tidak pernah dikirim ke Flutter.
  const supabase = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data: product, error } = await supabase.from("produk")
    .select("id_produk,nama_produk,harga,deskripsi,status_produk,id_kategori")
    .eq("id_produk", productId).maybeSingle();

  if (error || !product) return new Response("Produk tidak ditemukan.", {
    status: 404, headers: { ...corsHeaders, "Content-Type": "text/plain; charset=utf-8" },
  });

  const [{ data: category }, { data: images }] = await Promise.all([
    supabase.from("kategori").select("nama_kategori").eq("id_kategori", product.id_kategori).maybeSingle(),
    supabase.from("gambar_produk").select("storage_path").eq("id_produk", productId)
      .order("urutan", { ascending: true }).limit(1),
  ]);

  const imagePath = images?.[0]?.storage_path as string | undefined;
  const imageUrl = imagePath
    ? supabase.storage.from("mavora-public").getPublicUrl(imagePath).data.publicUrl
    : "";
  const title = String(product.nama_produk ?? "Produk MAVORA");
  const price = new Intl.NumberFormat("id-ID", {
    style: "currency", currency: "IDR", maximumFractionDigits: 0,
  }).format(Number(product.harga ?? 0));
  const categoryName = String(category?.nama_kategori ?? "Produk mahasiswa");
  const availability = String(product.status_produk ?? "tersedia");
  const description = `${price} • ${categoryName} • ${availability}. ${String(product.deskripsi ?? "").slice(0, 180)}`;
  const canonical = `${supabaseUrl}/functions/v1/share-product?id=${encodeURIComponent(productId)}`;
  const appLink = `mavora://produk/${productId}`;

  const html = htmlPage(title, description, imageUrl, canonical, appLink);
  const responseHeaders = new Headers();
  responseHeaders.set("Access-Control-Allow-Origin", "*");
  responseHeaders.set("Content-Type", "text/html; charset=UTF-8");
  responseHeaders.set("Cache-Control", "no-store, no-cache, must-revalidate");
  responseHeaders.set("X-Content-Type-Options", "nosniff");

  return new Response(html, {
    status: 200,
    headers: responseHeaders,
  });
});
