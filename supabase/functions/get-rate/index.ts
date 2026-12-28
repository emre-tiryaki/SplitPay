import { createClient } from "npm:@supabase/supabase-js@2";
import { fetchRate, parseRequest } from "./rate.ts";

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json" } });

// JWT verification stays on (Supabase default), but the public anon key is also a valid JWT.
async function isSignedIn(req: Request) {
  const token = req.headers.get("Authorization")?.replace(/^Bearer /, "");
  if (!token) return false;
  const { data } = await db.auth.getUser(token);
  return data.user !== null;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);
  if (!(await isSignedIn(req))) return json({ error: "not_allowed" }, 401);

  const query = parseRequest(await req.json().catch(() => null), new Date());
  if (!query) return json({ error: "bad_request" }, 400);

  const cached = await db.from("exchange_rates").select("rate, source_date")
    .eq("base", query.base).eq("quote", query.quote).eq("rate_date", query.date).maybeSingle();
  if (cached.data) return json(cached.data);

  try {
    const row = await fetchRate(query, fetch, new Date());
    const { error } = await db.from("exchange_rates").upsert(row, { ignoreDuplicates: true });
    if (error) throw error;
    return json({ rate: row.rate, source_date: row.source_date });
  } catch (error) {
    console.error("get-rate failed", query, error);
    return json({ error: "rate_unavailable" }, 502);
  }
});
