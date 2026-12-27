export type RateRow = {
  base: string;
  quote: string;
  rate_date: string;
  rate: number;
  source_date: string;
};

export type RateRequest = { base: string; quote: string; date: string };

const API = "https://api.frankfurter.dev/v2/rate";
const CURRENCIES = new Set(["TRY", "EUR", "USD", "GBP", "CHF"]);

/** Returns null when the body is not a valid request. */
export function parseRequest(body: unknown, today: Date): RateRequest | null {
  const { base, quote, date } = (body ?? {}) as Record<string, unknown>;
  if (typeof base !== "string" || typeof quote !== "string" || typeof date !== "string") return null;
  if (!CURRENCIES.has(base) || !CURRENCIES.has(quote) || base === quote) return null;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(date)) return null;
  const time = Date.parse(date);
  // One day of slack: the device may be ahead of UTC.
  if (Number.isNaN(time) || time > today.getTime() + 86_400_000) return null;
  return { base, quote, date };
}

export async function fetchRate(req: RateRequest, fetcher: typeof fetch, today: Date): Promise<RateRow> {
  // The provider has no data for a date that has not started in UTC yet.
  const todayUtc = today.toISOString().slice(0, 10);
  const asOf = req.date > todayUtc ? todayUtc : req.date;
  const response = await fetcher(
    `${API}/${req.base.toLowerCase()}/${req.quote.toLowerCase()}?date=${asOf}`,
    { signal: AbortSignal.timeout(8000) },
  );
  if (!response.ok) throw new Error(`Rate provider answered ${response.status}`);
  const data = await response.json();
  if (typeof data.rate !== "number" || !(data.rate > 0)) throw new Error("Rate provider sent no usable rate");
  return {
    base: req.base,
    quote: req.quote,
    rate_date: req.date,
    rate: data.rate,
    source_date: typeof data.date === "string" ? data.date : asOf,
  };
}
