const SUPABASE_URL = "https://jdvhiavdpscimbndmygd.supabase.co";
const PUBLIC_KEY = "sb_publishable_SL2GK8lz9nqfKxACPE8VoQ_8kGK2oL6";
const SITE = "https://kryvon-platform.vercel.app";
const escapeHtml = (value) => String(value ?? "").replace(/[&<>"']/g, (char) => ({
  "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"
}[char]));
async function readRows(table, filters, columns) {
  const url = new URL(SUPABASE_URL + "/rest/v1/" + table);
  for (const [key, value] of Object.entries(filters)) url.searchParams.set(key, value);
  url.searchParams.set("select", columns);
  const response = await fetch(url, { headers: { apikey: PUBLIC_KEY, Authorization: "Bearer " + PUBLIC_KEY } });
  if (!response.ok) throw new Error("Catalog data unavailable");
  return response.json();
}
module.exports = async function handler(req, res) {
  const id = String(req.query?.id || "");
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(id)) {
    res.setHeader("Content-Type", "text/html; charset=utf-8");
    return res.status(404).end("<!doctype html><html lang='ar' dir='rtl'><meta charset='utf-8'><title>القسم غير موجود | KRYVON</title><h1>القسم غير موجود</h1><a href='/'>العودة إلى KRYVON</a></html>");
  }
  try {
    const rows = await readRows("service_categories", { id: "eq." + id, limit: "1" }, "id,name,name_ar,slug,description,description_ar,parent_category_id,image_url,is_active");
    const category = rows[0];
    if (!category || category.is_active === false) return res.status(404).end("Not found");
    const [children, rawServices] = await Promise.all([
      readRows("service_categories", { parent_category_id: "eq." + id, is_active: "eq.true", order: "sort_order.asc" }, "id,name,name_ar,slug"),
      readRows("services", { category_id: "eq." + id, is_active: "eq.true", order: "sort_order.asc" }, "id,name,name_ar,slug,description,description_ar,price,currency,status,is_active,image_url")
    ]);
    const services = rawServices.filter(x => !/(bypass|\bfrp\b|remove.{0,25}account|account.{0,25}remove|icloud.{0,25}(unlock|bypass)|mi.{0,25}(remove|unlock)|mdm.{0,25}(remove|bypass)|تجاوز.{0,15}(حماية|حساب|قفل)|تخطي.{0,15}(حماية|حساب|قفل)|إزالة.{0,15}(حساب|قفل)|ازالة.{0,15}(حساب|قفل)|فك.{0,15}(حساب|قفل|حماية))/i.test([x.name,x.name_ar,x.description,x.description_ar,x.slug].filter(Boolean).join(" ")));
    const title = category.name_ar || category.name || "قسم KRYVON";
    const description = category.description_ar || category.description || "قسم من كتالوج خدمات KRYVON GSM.";
    const canonical = SITE + "/category/" + category.id;
    const image = category.image_url && /^https:\/\//i.test(category.image_url) ? category.image_url : SITE + "/icon.svg";
    const items = [
      ...children.map(x => ({ "@type": "ListItem", name: x.name_ar || x.name, url: SITE + "/category/" + x.id })),
      ...services.map(x => ({ "@type": "ListItem", name: x.name_ar || x.name, url: SITE + "/service/" + x.id }))
    ];
    const schema = { "@context": "https://schema.org", "@type": "CollectionPage", name: title, description, url: canonical, mainEntity: { "@type": "ItemList", itemListElement: items.map((x, i) => ({ "@type": "ListItem", position: i + 1, name: x.name, url: x.url })) } };
    const jsonLd = JSON.stringify(schema).replace(/</g, "\\u003c");
    const childHtml = children.map(x => `<a class="item" href="/category/${encodeURIComponent(x.id)}"><b>${escapeHtml(x.name_ar || x.name)}</b><span>فتح القسم ←</span></a>`).join("");
    const serviceHtml = services.map(x => {
      const available = x.is_active !== false && x.status === "available" && x.price !== null && ["EGP", "USDT"].includes(x.currency);
      const price = x.price === null ? "السعر قيد التحديد" : new Intl.NumberFormat("ar-EG", { maximumFractionDigits: 2 }).format(Number(x.price)) + " " + escapeHtml(x.currency || "");
      return `<a class="item" href="/service/${encodeURIComponent(x.id)}"><b>${escapeHtml(x.name_ar || x.name)}</b><span>${available ? "متاحة للطلب" : "قيد التجهيز"}</span><small>${price}</small></a>`;
    }).join("");
    const html = `<!doctype html><html lang="ar" dir="rtl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${escapeHtml(title)} | KRYVON GSM</title><meta name="description" content="${escapeHtml(description).slice(0,300)}"><link rel="canonical" href="${canonical}"><meta property="og:type" content="website"><meta property="og:site_name" content="KRYVON GSM"><meta property="og:title" content="${escapeHtml(title)} | KRYVON"><meta property="og:description" content="${escapeHtml(description).slice(0,300)}"><meta property="og:url" content="${canonical}"><meta property="og:image" content="${image}"><meta name="twitter:card" content="summary"><meta name="twitter:title" content="${escapeHtml(title)} | KRYVON"><meta name="twitter:description" content="${escapeHtml(description).slice(0,300)}"><meta name="twitter:image" content="${image}"><script type="application/ld+json">${jsonLd}</script><style>*{box-sizing:border-box}body{margin:0;background:#080d18;color:#f4f7fc;font-family:Arial,sans-serif;line-height:1.8}.wrap{max-width:980px;margin:auto;padding:28px 20px}.brand{color:#00d4ff;font-weight:800;letter-spacing:3px}.intro,.item{border:1px solid #2d425d;border-radius:16px;background:linear-gradient(145deg,#14243a,#0d1625);padding:17px 19px}.intro{margin:18px 0 22px}.muted,small{color:#a6b5ca}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}.item{display:grid;gap:4px;color:#f4f7fc;text-decoration:none}.item span{color:#82dfff;font-size:13px}.item small{font-size:12px}@media(max-width:600px){.wrap{padding:16px}.grid{grid-template-columns:1fr}}</style></head><body><main class="wrap"><div class="brand">KRYVON GSM</div><p class="muted">ENGINEERED FOR WHAT'S NEXT</p><h1>${escapeHtml(title)}</h1><p class="muted">${escapeHtml(description)}</p>${children.length ? `<h2>الأقسام الفرعية</h2><div class="grid">${childHtml}</div>` : ""}${services.length ? `<h2>الخدمات</h2><div class="grid">${serviceHtml}</div>` : "<p>سيتم إضافة الخدمات إلى هذا القسم عند تجهيزها.</p>"}<p><a href="/">العودة إلى الصفحة الرئيسية</a></p></main></body></html>`;
    res.setHeader("Content-Type", "text/html; charset=utf-8");
    res.setHeader("Cache-Control", "public, s-maxage=300, stale-while-revalidate=3600");
    res.setHeader("X-Content-Type-Options", "nosniff");
    return res.status(200).end(html);
  } catch {
    res.setHeader("Content-Type", "text/html; charset=utf-8");
    res.setHeader("Cache-Control", "no-store");
    return res.status(503).end("<!doctype html><html lang='ar' dir='rtl'><meta charset='utf-8'><title>تعذر تحميل القسم | KRYVON</title><h1>تعذر تحميل القسم الآن</h1><a href='/'>العودة إلى KRYVON</a></html>");
  }
};
