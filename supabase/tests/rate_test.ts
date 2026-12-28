import assert from "node:assert/strict";
import { test } from "node:test";
import { fetchRate, parseRequest } from "../functions/get-rate/rate.ts";

const now = new Date("2026-12-27T21:30:00Z");

test("rejects malformed requests", () => {
  const ok = { base: "EUR", quote: "TRY", date: "2026-12-20" };
  assert.deepEqual(parseRequest(ok, now), ok);
  for (const bad of [null, {}, { ...ok, base: "XXX" }, { ...ok, quote: "EUR" }, { ...ok, date: "2026-13-40" },
    { ...ok, date: "2026-12-30" }, { ...ok, date: "../latest" }]) {
    assert.equal(parseRequest(bad, now), null, JSON.stringify(bad));
  }
});

test("keeps the requested date and records the provider's date", async () => {
  let url = "";
  const fetcher = (async (input: string) => {
    url = input;
    return new Response(JSON.stringify({ date: "2026-12-25", base: "EUR", quote: "TRY", rate: 50.5 }));
  }) as unknown as typeof fetch;
  const row = await fetchRate({ base: "EUR", quote: "TRY", date: "2026-12-28" }, fetcher, now);
  assert.equal(url, "https://api.frankfurter.dev/v2/rate/eur/try?date=2026-12-27");
  assert.deepEqual(row, { base: "EUR", quote: "TRY", rate_date: "2026-12-28", rate: 50.5, source_date: "2026-12-25" });
});

test("fails instead of storing an unusable rate", async () => {
  const reply = (body: string, status = 200) => (async () => new Response(body, { status })) as unknown as typeof fetch;
  const req = { base: "EUR", quote: "TRY", date: "2026-12-20" };
  await assert.rejects(fetchRate(req, reply("{}"), now));
  await assert.rejects(fetchRate(req, reply('{"rate":0}'), now));
  await assert.rejects(fetchRate(req, reply("{}", 500), now));
});
