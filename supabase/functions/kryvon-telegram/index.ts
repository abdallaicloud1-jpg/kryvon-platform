import { createClient } from "npm:@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const botToken = Deno.env.get("TELEGRAM_BOT_TOKEN") || "";
const publishableKeys = JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "{}");
const publishableKey = publishableKeys.default || Deno.env.get("SUPABASE_ANON_KEY") || "sb_publishable_SL2GK8lz9nqfKxACPE8VoQ_8kGK2oL6";
const secretKeys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}");
const serviceKey = secretKeys.default || Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
const admin = createClient(SUPABASE_URL, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-telegram-bot-api-secret-token",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8"
};
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), { status, headers: cors });
const nowIso = () => new Date().toISOString();
const hex = (bytes: Uint8Array) => Array.from(bytes).map(x => x.toString(16).padStart(2, "0")).join("");
async function sha256(value: string) {
  return hex(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value))));
}
async function hmac(value: string) {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(botToken), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  return hex(new Uint8Array(await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(value))));
}
function randomToken(bytes = 32) {
  const b = crypto.getRandomValues(new Uint8Array(bytes));
  return btoa(String.fromCharCode(...b)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}
function randomCode() {
  const b = crypto.getRandomValues(new Uint32Array(1))[0];
  return String(b % 1000000).padStart(6, "0");
}
function equal(a: string, b: string) {
  if (a.length !== b.length) return false;
  let v = 0;
  for (let i = 0; i < a.length; i++) v |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return v === 0;
}
function webhookSecret() {
  return sha256(botToken + ":" + SUPABASE_URL + "/functions/v1/kryvon-telegram");
}
async function telegram(method: string, body: unknown) {
  if (!botToken) throw new Error("TELEGRAM_BOT_TOKEN غير مضبوط في Supabase.");
  const r = await fetch("https://api.telegram.org/bot" + botToken + "/" + method, {
    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body)
  });
  const data = await r.json();
  if (!r.ok || !data.ok) throw new Error(data.description || "تعذر الاتصال ببوت تيليجرام.");
  return data.result;
}
async function sendMessage(chatId: string, text: string) {
  return telegram("sendMessage", { chat_id: chatId, text, parse_mode: "HTML", disable_web_page_preview: true });
}

async function recordActivity(customerUserId: string, entityType: string, action: string, summary: string, details: Record<string, unknown> = {}, actorUserId: string | null = null, actorRole = "system") {
  try {
    await admin.from("customer_activity_logs").insert({
      customer_user_id: customerUserId, actor_user_id: actorUserId, actor_role: actorRole,
      entity_type: entityType, action, summary, details
    });
  } catch (_) {}
}
async function userFromRequest(req: Request) {
  const auth = req.headers.get("authorization") || "";
  const jwt = auth.replace(/^Bearer\s+/i, "");
  if (!jwt) return null;
  const client = createClient(SUPABASE_URL, publishableKey, { global: { headers: { Authorization: "Bearer " + jwt } }, auth: { persistSession: false, autoRefreshToken: false } });
  const { data, error } = await client.auth.getUser(jwt);
  if (error || !data.user) return null;
  return { user: data.user, client, jwt };
}
async function requireAdmin(req: Request) {
  const auth = await userFromRequest(req);
  if (!auth) return { error: json({ error: "يلزم تسجيل دخول المالك." }, 401) };
  const { data, error } = await admin.from("profiles").select("role").eq("id", auth.user.id).maybeSingle();
  if (error || data?.role !== "admin") return { error: json({ error: "غير مصرح بهذا الإجراء." }, 403) };
  return { auth };
}
async function passwordGrant(email: string, password: string) {
  const r = await fetch(SUPABASE_URL + "/auth/v1/token?grant_type=password", {
    method: "POST",
    headers: { "Content-Type": "application/json", apikey: publishableKey },
    body: JSON.stringify({ email, password })
  });
  const data = await r.json().catch(() => ({}));
  if (!r.ok || !data.access_token || !data.user?.id) throw new Error("البريد الإلكتروني أو كلمة المرور غير صحيحة، أو الحساب يحتاج إلى تأكيد البريد.");
  return data;
}
async function revokeSession(accessToken: string) {
  try {
    await fetch(SUPABASE_URL + "/auth/v1/logout", {
      method: "POST", headers: { apikey: publishableKey, Authorization: "Bearer " + accessToken }
    });
  } catch (_) {}
}
async function handleWebhook(req: Request) {
  const expected = await webhookSecret();
  const supplied = req.headers.get("x-telegram-bot-api-secret-token") || "";
  if (!equal(expected, supplied)) return json({ ok: false }, 401);
  const update = await req.json().catch(() => ({}));
  const msg = update.message;
  if (!msg?.chat?.id || typeof msg.text !== "string") return json({ ok: true });
  const chatId = String(msg.chat.id);
  const text = msg.text.trim();
  if (!text.startsWith("/start")) return json({ ok: true });
  const token = text.split(/\s+/, 2)[1] || "";
  if (!token) {
    await sendMessage(chatId, "أهلاً بك في KRYVON.\nلربط حسابك: افتح حسابك في الموقع ثم أمان الحساب ← ربط تيليجرام، وأنشئ رابط الربط.");
    return json({ ok: true });
  }
  const tokenHash = await sha256(token);
  const { data: linkToken } = await admin.from("telegram_link_tokens").select("user_id,expires_at,used_at").eq("token_hash", tokenHash).maybeSingle();
  if (!linkToken || linkToken.used_at || new Date(linkToken.expires_at).getTime() < Date.now()) {
    await sendMessage(chatId, "رابط الربط غير صالح أو انتهت صلاحيته. ارجع إلى موقع KRYVON وأنشئ رابطًا جديدًا.");
    return json({ ok: true });
  }
  const claimed = await admin.from("telegram_link_tokens").update({ used_at: nowIso() })
    .eq("token_hash", tokenHash).is("used_at", null).gt("expires_at", nowIso())
    .select("user_id").maybeSingle();
  if (claimed.error || !claimed.data) {
    await sendMessage(chatId, "رابط الربط تم استخدامه بالفعل أو انتهت صلاحيته. أنشئ رابطًا جديدًا من الموقع.");
    return json({ ok: true });
  }
  const { data: occupied } = await admin.from("telegram_links").select("user_id").eq("chat_id", chatId).maybeSingle();
  if (occupied && occupied.user_id !== linkToken.user_id) {
    await sendMessage(chatId, "حساب تيليجرام هذا مرتبط بالفعل بحساب KRYVON آخر. افصل الربط القديم أولاً.");
    return json({ ok: true });
  }
  const invalidated = await admin.from("telegram_login_challenges").delete().eq("user_id", linkToken.user_id).is("consumed_at", null);
  if (invalidated.error) {
    await sendMessage(chatId, "تعذر تحديث حماية تسجيل الدخول. ارجع إلى الموقع وحاول مرة أخرى.");
    return json({ ok: true });
  }
  const link = await admin.from("telegram_links").upsert({
    user_id: linkToken.user_id,
    chat_id: chatId,
    telegram_username: msg.from?.username || null,
    telegram_first_name: msg.from?.first_name || null,
    linked_at: nowIso()
  }, { onConflict: "user_id" });
  if (link.error) {
    await sendMessage(chatId, "تعذر إتمام الربط الآن. ارجع للموقع وحاول مرة أخرى.");
    return json({ ok: true });
  }
  await recordActivity(linkToken.user_id, "telegram_links", "telegram_linked", "تم ربط حساب تيليجرام");
  await sendMessage(chatId, "تم ربط تيليجرام بحساب KRYVON بنجاح.\nستصلك هنا أكواد تأكيد تسجيل الدخول.");
  return json({ ok: true });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);
  if (!SUPABASE_URL || !serviceKey) return json({ error: "إعدادات Supabase الخلفية غير مكتملة." }, 500);

  if (req.headers.has("x-telegram-bot-api-secret-token")) return await handleWebhook(req);

  const body = await req.json().catch(() => ({}));
  const action = body.action;

  try {
    if (action === "login_start") {
      if (!botToken) return json({ error: "إعداد بوت تيليجرام غير مكتمل." }, 503);
      const email = String(body.email || "").trim().toLowerCase();
      const password = String(body.password || "");
      if (!email || !password || password.length > 256) return json({ error: "أدخل البريد الإلكتروني وكلمة المرور." }, 400);
      const emailHash = await sha256("kryvon-login:" + email);
      const lockCheck = await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "check" });
      if (lockCheck.error) return json({ error: "تعذر التحقق من حالة حماية تسجيل الدخول. حاول لاحقًا." }, 503);
      const waitSeconds = Number(lockCheck.data || 0);
      if (waitSeconds > 0) return json({ error: "تم إيقاف تسجيل الدخول مؤقتًا. حاول بعد " + waitSeconds + " ثانية.", retry_after: waitSeconds }, 429);
      let authData;
      try { authData = await passwordGrant(email, password); }
      catch (e) {
        const failed = await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "fail" });
        if (failed.error) return json({ error: "بيانات الدخول غير صحيحة، وتعذر تحديث عداد الحماية." }, 401);
        const wait = Number(failed.data || 0);
        return json({ error: wait > 0 ? "بيانات الدخول غير صحيحة. تم إيقاف المحاولات لمدة " + wait + " ثانية." : e.message, retry_after: wait }, 401);
      }
      await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "reset" });
      const userId = authData.user.id;
      const { data: ownerProfile, error: ownerProfileError } = await admin.from("profiles").select("role").eq("id", userId).maybeSingle();
      if (ownerProfileError || ownerProfile?.role !== "admin") {
        await revokeSession(authData.access_token);
        return json({ error: "غير مصرح بالدخول إلى مساحة المالك." }, 403);
      }

      // A trusted device is accepted only after password authentication and a server-side
      // lookup of its hashed, revocable token. The raw token is never stored in the database.
      const trustedDeviceToken = String(body.trusted_device_token || "");
      if (trustedDeviceToken && trustedDeviceToken.length <= 256) {
        const trustedHash = await sha256(trustedDeviceToken);
        const { data: trustedDevice, error: trustedError } = await admin
          .from("trusted_admin_devices")
          .select("id,expires_at,revoked_at")
          .eq("user_id", userId)
          .eq("token_hash", trustedHash)
          .maybeSingle();
        if (!trustedError && trustedDevice && !trustedDevice.revoked_at &&
            new Date(trustedDevice.expires_at).getTime() > Date.now()) {
          const used = await admin.from("trusted_admin_devices")
            .update({ last_used_at: nowIso() })
            .eq("id", trustedDevice.id)
            .eq("user_id", userId)
            .is("revoked_at", null)
            .gt("expires_at", nowIso())
            .select("id")
            .maybeSingle();
          if (used.data) {
            await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "reset" });
            await recordActivity(userId, "auth", "trusted_device_login", "تم تسجيل دخول المالك من جهاز موثوق");
            return json({
              ok: true,
              trusted_device: true,
              session: {
                access_token: authData.access_token,
                refresh_token: authData.refresh_token,
                token_type: authData.token_type,
                expires_in: authData.expires_in,
                expires_at: authData.expires_at,
                user: authData.user
              }
            });
          }
        }
      }
      await revokeSession(authData.access_token);
      const { data: link } = await admin.from("telegram_links").select("chat_id,telegram_username").eq("user_id", userId).maybeSingle();
      if (!link) return json({ error: "هذا الحساب غير مرتبط بتيليجرام بعد. إذا كان الحساب مفتوحًا على جهاز آخر، افتح أمان الحساب واربط تيليجرام أولاً." }, 409);
      const sinceMinute = new Date(Date.now() - 60_000).toISOString();
      const sinceHour = new Date(Date.now() - 3_600_000).toISOString();
      const [recent, hourly] = await Promise.all([
        admin.from("telegram_login_challenges").select("created_at").eq("user_id", userId).gt("created_at", sinceMinute),
        admin.from("telegram_login_challenges").select("created_at").eq("user_id", userId).gt("created_at", sinceHour)
      ]);
      if ((recent.data || []).length) return json({ error: "انتظر دقيقة قبل طلب كود جديد." }, 429);
      if ((hourly.data || []).length >= 5) return json({ error: "تم الوصول إلى الحد الأقصى لطلبات الأكواد. حاول بعد ساعة." }, 429);
      const invalidated = await admin.from("telegram_login_challenges").delete().eq("user_id", userId).is("consumed_at", null);
      if (invalidated.error) return json({ error: "تعذر إلغاء طلبات التحقق السابقة. حاول مرة أخرى." }, 500);
      const pendingToken = randomToken(32);
      const code = randomCode();
      const pendingHash = await sha256(pendingToken);
      const codeHash = await hmac(pendingToken + ":" + code);
      const insert = await admin.from("telegram_login_challenges").insert({
        pending_hash: pendingHash, user_id: userId, email,
        code_hash: codeHash, expires_at: new Date(Date.now() + 5 * 60_000).toISOString(), attempts: 0
      });
      if (insert.error) return json({ error: "تعذر إنشاء طلب التحقق. حاول مرة أخرى." }, 500);
      try {
        await sendMessage(link.chat_id, "رمز تسجيل الدخول إلى <b>KRYVON</b> هو:\n\n<code>" + code + "</code>\n\nصالح لمدة 5 دقائق. لا تشاركه مع أي شخص.");
      } catch (e) {
        await admin.from("telegram_login_challenges").delete().eq("pending_hash", pendingHash);
        return json({ error: "تعذر إرسال رسالة تيليجرام. تأكد أن البوت بدأ محادثة معك ثم حاول مجددًا." }, 502);
      }
      await recordActivity(userId, "auth", "login_otp_sent", "تم إرسال كود تسجيل الدخول عبر تيليجرام");
      return json({ ok: true, pending_token: pendingToken, expires_in: 300 });
    }

    if (action === "login_verify") {
      const email = String(body.email || "").trim().toLowerCase();
      const password = String(body.password || "");
      const pendingToken = String(body.pending_token || "");
      const code = String(body.code || "").trim();
      if (!email || !password || !pendingToken || !/^\d{6}$/.test(code)) return json({ error: "أدخل كود التحقق المكوّن من 6 أرقام." }, 400);
      const pendingHash = await sha256(pendingToken);
      const { data: challenge } = await admin.from("telegram_login_challenges").select("*").eq("pending_hash", pendingHash).maybeSingle();
      if (!challenge || new Date(challenge.expires_at).getTime() < Date.now() || challenge.consumed_at) {
        if (challenge) await admin.from("telegram_login_challenges").delete().eq("pending_hash", pendingHash);
        return json({ error: "انتهت صلاحية طلب التحقق. ابدأ تسجيل الدخول من جديد." }, 410);
      }
      if (challenge.attempts >= 5) {
        await admin.from("telegram_login_challenges").delete().eq("pending_hash", pendingHash);
        return json({ error: "تم تجاوز عدد المحاولات المسموح. ابدأ تسجيل الدخول من جديد." }, 429);
      }
      const expected = await hmac(pendingToken + ":" + code);
      if (!equal(expected, challenge.code_hash)) {
        const bumped = await admin.from("telegram_login_challenges").update({ attempts: challenge.attempts + 1 })
          .eq("pending_hash", pendingHash).eq("attempts", challenge.attempts)
          .is("consumed_at", null).select("attempts").maybeSingle();
        if (!bumped.data) return json({ error: "تم تحديث طلب التحقق بالتزامن. أعد المحاولة مرة أخرى." }, 409);
        if (bumped.data.attempts >= 5) return json({ error: "تم تجاوز عدد المحاولات المسموح. ابدأ تسجيل الدخول من جديد." }, 429);
        return json({ error: "كود التحقق غير صحيح." }, 401);
      }
      const emailHash = await sha256("kryvon-login:" + email);
      const lockCheck = await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "check" });
      if (lockCheck.error) return json({ error: "تعذر التحقق من حالة حماية تسجيل الدخول." }, 503);
      const waitSeconds = Number(lockCheck.data || 0);
      if (waitSeconds > 0) return json({ error: "تم إيقاف تسجيل الدخول مؤقتًا. حاول بعد " + waitSeconds + " ثانية.", retry_after: waitSeconds }, 429);
      let authData;
      try { authData = await passwordGrant(email, password); }
      catch (e) {
        const failed = await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "fail" });
        const wait = Number(failed.data || 0);
        return json({ error: wait > 0 ? "بيانات الدخول غير صحيحة. تم إيقاف المحاولات لمدة " + wait + " ثانية." : e.message, retry_after: wait }, 401);
      }
      await admin.rpc("kryvon_login_throttle", { p_email_hash: emailHash, p_action: "reset" });
      if (authData.user.id !== challenge.user_id || email !== String(challenge.email).toLowerCase()) {
        await revokeSession(authData.access_token);
        return json({ error: "بيانات الحساب لا تطابق طلب التحقق." }, 401);
      }
      const { data: verifiedOwner, error: verifiedOwnerError } = await admin.from("profiles")
        .select("role").eq("id", challenge.user_id).maybeSingle();
      if (verifiedOwnerError || verifiedOwner?.role !== "admin") {
        await revokeSession(authData.access_token);
        return json({ error: "غير مصرح بالدخول إلى مساحة المالك." }, 403);
      }
      const consumed = await admin.from("telegram_login_challenges").update({ consumed_at: nowIso() }).eq("pending_hash", pendingHash).is("consumed_at", null).select("pending_hash").maybeSingle();
      if (consumed.error || !consumed.data) {
        await revokeSession(authData.access_token);
        return json({ error: "كود التحقق تم استخدامه بالفعل. ابدأ تسجيل الدخول من جديد." }, 409);
      }
      let trustedDeviceToken: string | null = null;
      if (body.trust_device === true) {
        trustedDeviceToken = randomToken(32);
        const trustedInsert = await admin.from("trusted_admin_devices").insert({
          user_id: challenge.user_id,
          token_hash: await sha256(trustedDeviceToken),
          expires_at: new Date(Date.now() + 30 * 24 * 60 * 60_000).toISOString()
        });
        if (trustedInsert.error) trustedDeviceToken = null;
      }
      await recordActivity(challenge.user_id, "auth", "login_2fa_success", "نجح التحقق الثنائي لتسجيل الدخول", {
        trusted_device_created: !!trustedDeviceToken
      });
      return json({
        ok: true,
        ...(trustedDeviceToken ? { trusted_device_token: trustedDeviceToken } : {}),
        session: {
          access_token: authData.access_token,
          refresh_token: authData.refresh_token,
          token_type: authData.token_type,
          expires_in: authData.expires_in,
          expires_at: authData.expires_at,
          user: authData.user
        }
      });
    }

    if (action === "link_status" || action === "link_start" || action === "unlink") {
      const auth = await userFromRequest(req);
      if (!auth) return json({ error: "انتهت جلسة الدخول. سجّل الدخول مرة أخرى." }, 401);
      const userId = auth.user.id;
      if (action === "link_status") {
        const { data, error } = await admin.from("telegram_links").select("telegram_username,telegram_first_name,linked_at").eq("user_id", userId).maybeSingle();
        if (error) return json({ error: "تعذر قراءة حالة الربط." }, 500);
        return json({ linked: !!data, link: data || null });
      }
      if (action === "unlink") {
        const invalidated = await admin.from("telegram_login_challenges").delete().eq("user_id", userId).is("consumed_at", null);
        if (invalidated.error) return json({ error: "تعذر إلغاء طلبات التحقق المعلقة." }, 500);
        const { error } = await admin.from("telegram_links").delete().eq("user_id", userId);
        if (error) return json({ error: "تعذر إلغاء الربط." }, 500);
        return json({ ok: true });
      }
      const recentSince = new Date(Date.now() - 60_000).toISOString();
      const { data: recent } = await admin.from("telegram_link_tokens").select("created_at").eq("user_id", userId).gt("created_at", recentSince);
      if ((recent || []).length) return json({ error: "انتظر دقيقة قبل إنشاء رابط جديد." }, 429);
      const token = randomToken(32);
      const tokenHash = await sha256(token);
      await admin.from("telegram_link_tokens").delete().eq("user_id", userId);
      const { error } = await admin.from("telegram_link_tokens").insert({
        token_hash: tokenHash, user_id: userId, expires_at: new Date(Date.now() + 10 * 60_000).toISOString()
      });
      if (error) return json({ error: "تعذر إنشاء رابط الربط." }, 500);
      return json({ ok: true, link: "https://t.me/kryvon_bot?start=" + token, expires_in: 600 });
    }

    if (action === "setup_webhook") {
      const checked = await requireAdmin(req);
      if (checked.error) return checked.error;
      if (!botToken) return json({ error: "TELEGRAM_BOT_TOKEN غير موجود في أسرار Supabase." }, 503);
      const webhookUrl = SUPABASE_URL + "/functions/v1/kryvon-telegram";
      const secret = await webhookSecret();
      const result = await telegram("setWebhook", { url: webhookUrl, secret_token: secret, allowed_updates: ["message"], drop_pending_updates: false });
      const info = await telegram("getWebhookInfo", {});
      return json({ ok: true, webhook_url: webhookUrl, telegram_result: result, webhook_info: info });
    }

    if (action === "admin_list_links" || action === "admin_unlink") {
      const checked = await requireAdmin(req);
      if (checked.error) return checked.error;
      if (action === "admin_unlink") {
        const userId = String(body.user_id || "");
        if (!/^[0-9a-f-]{36}$/i.test(userId)) return json({ error: "معرّف العميل غير صالح." }, 400);
        const invalidated = await admin.from("telegram_login_challenges").delete().eq("user_id", userId).is("consumed_at", null);
        if (invalidated.error) return json({ error: "تعذر إلغاء طلبات التحقق المعلقة للعميل." }, 500);
        const { error } = await admin.from("telegram_links").delete().eq("user_id", userId);
        if (error) return json({ error: "تعذر إلغاء ربط العميل." }, 500);
        await recordActivity(userId, "telegram_links", "telegram_unlinked_by_admin", "ألغى المالك ربط تيليجرام", {}, checked.auth.user.id, "admin");
        return json({ ok: true });
      }
      const { data: links, error } = await admin.from("telegram_links").select("user_id,telegram_username,telegram_first_name,linked_at").order("linked_at", { ascending: false }).limit(500);
      if (error) return json({ error: "تعذر تحميل روابط تيليجرام." }, 500);
      if (!(links || []).length) return json({ links: [] });
      const { data: profiles } = await admin.from("profiles").select("id,full_name").in("id", (links || []).map(x => x.user_id));
      const profileMap = new Map((profiles || []).map(x => [x.id, x]));
      const { data: usersData } = await admin.auth.admin.listUsers({ page: 1, perPage: 1000 });
      const userMap = new Map((usersData?.users || []).map(x => [x.id, x]));
      return json({
        links: (links || []).map(x => ({
          ...x,
          full_name: profileMap.get(x.user_id)?.full_name || "",
          email: userMap.get(x.user_id)?.email || ""
        }))
      });
    }

    return json({ error: "إجراء غير معروف." }, 400);
  } catch (e) {
    return json({ error: e?.message || "حدث خطأ غير متوقع." }, 500);
  }
});