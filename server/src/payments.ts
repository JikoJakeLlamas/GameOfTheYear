import { createHmac, timingSafeEqual } from 'node:crypto';

/** What the payment company says about one payment page. pesos: what really arrived, 0 while nothing did. */
export type Receipt = { paid: boolean; pesos: number; payment: string };
export type Payments = {
  /** Play money only: nobody is charged. */
  test: boolean;
  /** Opens a page where the player pays. Asking twice with the same reference gives the same page. */
  open(order: { reference: string; pesos: number; backTo: string }): Promise<{ session: string; url: string }>;
  look(session: string): Promise<Receipt>;
  /** The payment page a message is about, or null if the message is not a payment. Throws when someone else sent it. */
  message(body: string, signature: string, now: number): string | null;
};

const LATE_MS = 10 * 60_000;

/**
 * PayMongo's hosted checkout: GCash, Maya, GrabPay, QR Ph and cards. The game never sees card or wallet numbers.
 * Money is only believed when PayMongo itself says so in look(); its messages just say when to look.
 */
export function createPayments(options: {
  secretKey: string;
  webhookSecret: string;
  /** Names from PayMongo's docs. Each must be turned on in the PayMongo account. */
  methods?: string[];
  base?: string; // tests point this at a fake PayMongo
}): Payments {
  const { secretKey, webhookSecret } = options;
  const methods = options.methods?.length ? options.methods : ['gcash', 'paymaya', 'qrph', 'card'];
  const base = options.base ?? 'https://api.paymongo.com';
  const test = secretKey.startsWith('sk_test_');

  async function ask(path: string, body?: object, once?: string) {
    const res = await fetch(`${base}/v1/${path}`, {
      method: body ? 'POST' : 'GET',
      headers: {
        authorization: `Basic ${Buffer.from(`${secretKey}:`).toString('base64')}`,
        ...(body ? { 'content-type': 'application/json' } : {}),
        ...(once ? { 'idempotency-key': once } : {}),
      },
      body: body && JSON.stringify(body),
      signal: AbortSignal.timeout(8_000),
    });
    if (!res.ok) throw new Error(`PayMongo answered ${res.status}: ${(await res.text()).slice(0, 300)}`);
    return ((await res.json()) as { data: { id: string; attributes: Record<string, any> } }).data;
  }

  return {
    test,
    async open({ reference, pesos, backTo }) {
      const { id, attributes } = await ask(
        'checkout_sessions',
        {
          data: {
            attributes: {
              line_items: [{ name: `${pesos} LlamaCash`, amount: pesos * 100, currency: 'PHP', quantity: 1 }], // in centavos
              payment_method_types: methods,
              description: `${pesos} LlamaCash for Llama Town`,
              reference_number: reference,
              success_url: backTo,
              cancel_url: backTo,
            },
          },
        },
        reference,
      );
      const url = String(attributes.checkout_url);
      if (!/^cs_\w+$/.test(id) || !(url.startsWith('https://') || options.base)) throw new Error('PayMongo sent no payment page');
      return { session: id, url };
    },
    async look(session) {
      const { attributes } = await ask(`checkout_sessions/${encodeURIComponent(session)}`);
      const payments = (attributes.payments ?? []) as { id: string; attributes: { amount: number; currency: string; status: string } }[];
      const paid = payments.find((p) => p.attributes.status === 'paid' && p.attributes.currency === 'PHP');
      return paid ? { paid: true, pesos: Math.floor(paid.attributes.amount / 100), payment: paid.id } : { paid: false, pesos: 0, payment: '' };
    },
    message(body, signature, now) {
      const parts = Object.fromEntries(signature.split(',').map((part) => part.trim().split('=', 2)));
      const mine = Buffer.from(createHmac('sha256', webhookSecret).update(`${parts.t}.${body}`).digest('hex'));
      const theirs = Buffer.from(String((test ? parts.te : parts.li) ?? ''));
      if (!webhookSecret || mine.length !== theirs.length || !timingSafeEqual(mine, theirs)) throw new Error('not from PayMongo');
      if (!(Math.abs(now - Number(parts.t) * 1000) < LATE_MS)) throw new Error('an old message');
      const event = JSON.parse(body)?.data?.attributes;
      return event?.type === 'checkout_session.payment.paid' && typeof event.data?.id === 'string' ? event.data.id : null;
    },
  };
}
