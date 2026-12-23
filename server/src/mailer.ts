import { createTransport } from 'nodemailer';

export type Mailer = { live: boolean; sendCode(email: string, code: string): Promise<void> };

/** Without SMTP settings, codes appear in the server window so the flow can be tried on this PC. */
export function createMailer(smtpUrl: string | undefined, from: string | undefined): Mailer {
  if (!smtpUrl) {
    return {
      live: false,
      sendCode: async (email, code) => console.log(`\n*** TEST MODE, no email sent. Code for ${email}: ${code} ***\n`),
    };
  }
  if (!from) throw new Error('Set MAIL_FROM in server/.env together with SMTP_URL');
  const transport = createTransport(smtpUrl);
  return {
    live: true,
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
