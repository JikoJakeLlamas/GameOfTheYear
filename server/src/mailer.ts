import { createTransport } from 'nodemailer';

export type Mailer = {
  live: boolean;
  /** No email can be sent and nobody could read the code either, so the game does not offer it. */
  off?: boolean;
  sendCode(email: string, code: string): Promise<void>;
  /** Tries to log in to the mail service. */
  check?(): Promise<unknown>;
};

type Settings = { [name: string]: string | undefined };

/** SMTP_URL and MAIL_FROM work with any service. For Gmail an address and an app password are enough. */
function account(env: Settings) {
  if (env.SMTP_URL) {
    if (!env.MAIL_FROM) throw new Error('Set MAIL_FROM together with SMTP_URL');
    return { transport: env.SMTP_URL, from: env.MAIL_FROM };
  }
  const user = env.GMAIL_USER?.trim();
  const pass = env.GMAIL_APP_PASSWORD?.replace(/\s/g, ''); // Google shows it in groups of four
  if (!user || !pass) return null;
  return { transport: { host: 'smtp.gmail.com', port: 465, secure: true, auth: { user, pass } }, from: env.MAIL_FROM || { name: 'Llama Town', address: user } };
}

/** Without mail settings, codes appear in the server window so the flow can be tried on this PC. Online, on Render, it is off. */
export function createMailer(env: Settings): Mailer {
  const settings = account(env);
  if (!settings) {
    if (env.RENDER) {
      return {
        live: false,
        off: true,
        sendCode: async () => {
          throw new Error('No mail settings');
        },
      };
    }
    return {
      live: false,
      sendCode: async (email, code) => console.log(`\n*** TEST MODE, no email sent. Code for ${email}: ${code} ***\n`),
    };
  }
  const { from } = settings;
  // Players wait for the answer, so give up soon when the service cannot be reached.
  const waits = { connectionTimeout: 10_000, greetingTimeout: 10_000, socketTimeout: 20_000 };
  const transport = typeof settings.transport === 'string' ? createTransport({ url: settings.transport, ...waits }) : createTransport({ ...settings.transport, ...waits });
  return {
    live: true,
    check: () => transport.verify(),
    sendCode: async (email, code) => {
      await transport.sendMail({
        from,
        to: email,
        subject: `${code} is your Llama Town code`,
        text: `Your Llama Town code is ${code}\n\nType it in the game to open or save your farm. It works for 10 minutes.\n\nNever share this code. If you did not ask for it, you can ignore this email.`,
      });
    },
  };
}
