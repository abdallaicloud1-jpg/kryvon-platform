const SUPABASE_URL = "https://jdvhiavdpscimbndmygd.supabase.co";
const PUBLIC_KEY = "sb_publishable_SL2GK8lz9nqfKxACPE8VoQ_8kGK2oL6";
const SITE = "https://kryvon-platform.vercel.app";

const escapeHtml = (value) => String(value ?? "").replace(/[&<>"']/g, (char) => ({
  "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"
}[char]));

const safeImage = (value) => {
  try {
    const url = new URL(value || "/icon.svg", SITE);
    return url.protocol === "https:" ? url.href : SITE + "/icon.svg";
  } catch {
    return SITE + "/icon.svg";
  }
};

async function readRow(table, id, columns) {
  const url = new URL(SUPABASE_URL + "/rest/v1/" + table);
  url.searchParams.set("id", "eq." + id);
  url.searchParams.set("select", columns);
  url.searchParams.set("limit", "1");
  const response = await fetch(url, {
    headers: { apikey: PUBLIC_KEY, Authorization: "Bearer " + PUBLIC_KEY }
  });
  if (!response.ok) throw new Error("Catalog data unavailable");
  const rows = await response.json();
  return rows[0] || null;
}

module.exports = async function handler(req, res) {
  const id = String(req.query?.id || "");
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) {
    res.status(404).setHeader("Content-Type", "text/html; charset=utf-8");
    return res.end("<!doctype html><html lang='ar' dir='rtl'><meta charset='utf-8'><title>الخدمة غير موجودة | KRYVON</title><h1>الخدمة غير موجودة</h1><a href='/'>العودة إلى KRYVON</a></html>");
  }

  try {
    const service = await readRow("services", id, "id,name,name_ar,slug,description,description_ar,price,currency,status,is_active,estimated_time,requirements,requirements_ar,image_url,category_id");
    const publicText = [service?.name, service?.name_ar, service?.description, service?.description_ar, service?.slug].filter(Boolean).join(" ");
    if (!service || /(bypass|\\bfrp\\b|remove.{0,25}account|account.{0,25}remove|icloud.{0,25}(unlock|bypass)|mi.{0,25}(remove|unlock)|mdm.{0,25}(remove|bypass)|تجاوز.{0,15}(حماية|حساب|قفل)|تخطي.{0,15}(حماية|حساب|قفل)|إزالة.{0,15}(حساب|قفل)|ازالة.{0,15}(حساب|قفل)|فك.{0,15}(حساب|قفل|حماية))/i.test(publicText)) {
      res.status(404).setHeader("Content-Type", "text/html; charset=utf-8");
      return res.end("<!doctype html><html lang='ar' dir='rtl'><meta charset='utf-8'><title>الخدمة غير موجودة | KRYVON</title><h1>الخدمة غير موجودة</h1><a href='/'>العودة إلى KRYVON</a></html>");
    }
    const category = service.category_id ? await readRow("service_categories", service.category_id, "id,name,name_ar,slug") : null;
    const title = service.name_ar || service.name || "خدمة KRYVON";
    const description = service.description_ar || service.description || "تفاصيل خدمة من كتالوج KRYVON GSM.";
    const canonical = SITE + "/service/" + service.id;
    const image = safeImage(service.image_url);
    const orderable = service.is_active !== false && service.status === "available" && service.price !== null && ["EGP", "USDT"].includes(service.currency);
    const status = orderable ? "متاحة للطلب" : service.status === "maintenance" ? "تحت الصيانة" : "قيد التجهيز";
    const price = service.price === null ? "السعر قيد التحديد" : new Intl.NumberFormat("ar-EG", { maximumFractionDigits: 2 }).format(Number(service.price)) + " " + escapeHtml(service.currency || "");
    const schema = {
      "@context": "https://schema.org",
      "@type": "Service",
      name: title,
      description,
      provider: { "@type": "Organization", name: "KRYVON GSM", url: SITE },
      url: canonical,
      ...(orderable ? { offers: { "@type": "Offer", price: Number(service.price), priceCurrency: service.currency, availability: "https://schema.org/InStock", url: canonical } } : {})
    };
    const jsonLd = JSON.stringify(schema).replace(/</g, "\\u003c");
    const html = `<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${escapeHtml(title)} | KRYVON GSM</title><meta name="description" content="${escapeHtml(description).slice(0, 300)}"><link rel="canonical" href="${canonical}"><meta property="og:type" content="website"><meta property="og:site_name" content="KRYVON GSM"><meta property="og:title" content="${escapeHtml(title)} | KRYVON"><meta property="og:description" content="${escapeHtml(description).slice(0, 300)}"><meta property="og:url" content="${canonical}"><meta property="og:image" content="${image}"><meta name="twitter:card" content="summary"><meta name="twitter:title" content="${escapeHtml(title)} | KRYVON"><meta name="twitter:description" content="${escapeHtml(description).slice(0, 300)}"><meta name="twitter:image" content="${image}"><script type="application/ld+json">${jsonLd}</script><style>*{box-sizing:border-box}body{margin:0;background:#080d18;color:#f4f7fc;font-family:Arial,sans-serif;line-height:1.8}.wrap{max-width:900px;margin:auto;padding:28px 20px}.card{padding:24px;border:1px solid #31445f;border-radius:22px;background:linear-gradient(145deg,#14243a,#0d1625)}.brand{color:#00d4ff;font-weight:800;letter-spacing:3px}.hero{display:flex;gap:20px;align-items:center;flex-wrap:wrap}.hero img{width:112px;height:112px;object-fit:cover;border-radius:16px;background:#101d2f}.muted{color:#a6b5ca}.pill{display:inline-block;padding:5px 12px;border:1px solid #00d4ff55;border-radius:99px;color:#8deaff}.price{font-size:22px;font-weight:800;color:#fff;margin:12px 0}.actions{display:flex;gap:10px;flex-wrap:wrap;margin-top:20px}a.btn{display:inline-block;padding:11px 17px;border-radius:11px;text-decoration:none;background:#15253b;color:#fff;border:1px solid #38516e}a.primary{background:linear-gradient(110deg,#00b9e5,#765bff);border:0}@media(max-width:520px){.wrap{padding:16px}.card{padding:18px}.hero img{width:84px;height:84px}}</style></head><body><main class="wrap"><div class="brand">KRYVON GSM</div><p class="muted">ENGINEERED FOR WHAT'S NEXT</p><article class="card"><div class="hero">${service.image_url ? `<img src="${image}" alt="${escapeHtml(title)}">` : ""}<div><span class="pill">${status}</span><h1>${escapeHtml(title)}</h1><p class="muted">${escapeHtml(category?.name_ar || category?.name || "خدمات GSM")}</p></div></div><p>${escapeHtml(description)}</p><div class="price">${price}</div>${service.estimated_time ? `<p><b>المدة المتوقعة:</b> ${escapeHtml(service.estimated_time)}</p>` : ""}${service.requirements_ar || service.requirements ? `<p><b>المتطلبات:</b> ${escapeHtml(service.requirements_ar || service.requirements)}</p>` : ""}<div class="actions"><a class="btn primary" href="/?service=${encodeURIComponent(service.id)}">${orderable ? "عرض الخدمة وطلبها" : "عرض تفاصيل الخدمة"}</a>${category ? `<a class="btn" href="/category/${encodeURIComponent(category.id)}">العودة إلى القسم</a>` : ""}<a class="btn" href="/">الصفحة الرئيسية</a></div></article></main></body></html>`;
    res.setHeader("Content-Type", "text/html; charset=utf-8");
    res.setHeader("Cache-Control", "public, s-maxage=300, stale-while-revalidate=3600");
    res.setHeader("X-Content-Type-Options", "nosniff");
    return res.status(200).end(html);
  } catch (error) {
    res.setHeader("Content-Type", "text/html; charset=utf-8");
    res.setHeader("Cache-Control", "no-store");
    return res.status(503).end("<!doctype html><html lang='ar' dir='rtl'><meta charset='utf-8'><title>تعذر تحميل الخدمة | KRYVON</title><h1>تعذر تحميل تفاصيل الخدمة الآن</h1><a href='/'>العودة إلى KRYVON</a></html>");
  }
};
