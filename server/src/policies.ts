/** Plain pages about privacy, rules and deleting data. Facebook and the app stores ask for their addresses. Keep them true to what the game does. */
const UPDATED = '26 December 2026';

export const POLICIES: Record<string, { title: string; body: string }> = {
  '/privacy': {
    title: 'Privacy policy',
    body: `<p>This is what Llama Town keeps about you, and why. Last changed on ${UPDATED}.</p>
<h2>What we keep</h2>
<ul>
<li><p>Your farm: the name and look you chose for your farmer, and what you own, plant and do in the game.</p></li>
<li><p>If you sign in with email: your email address, to send login codes and give you your farm back.</p></li>
<li><p>If you sign in with Facebook: your Facebook name, your profile picture and an ID number that Facebook gives this game. Only you see the picture, at the top of your own screen. We do not see your password, email, friends or posts, and we never post for you.</p></li>
<li><p>Other players you befriend, hide or report, and gifts you send.</p></li>
<li><p>Chat passes through our server and is not kept. If someone reports you, the last five lines they read from you are kept with the report.</p></li>
<li><p>If you buy LlamaCash: the amount, the time and the number of the payment. We never see or keep your GCash, bank or card details.</p></li>
<li><p>When you last played.</p></li>
</ul>
<p>As a guest you give no email address and no Facebook account.</p>
<h2>What others see</h2>
<p>Other players see your farmer's name and look, your farm if you allow visits, what you sell, and what you write in the chat. Private messages are only shown to the player you send them to. Others never see your email address, your Facebook name or picture, or your coins. Those who run the game can see accounts, to help players and to keep the game safe.</p>
<h2>Who else handles it</h2>
<p>The game runs on servers of Render in Singapore, which keeps safety copies for seven days. Login codes are sent through an email service such as Gmail. Payments for LlamaCash are handled by PayMongo in the Philippines, on its own page and under its own privacy policy. We do not sell your data, show ads or use trackers.</p>
<h2>On your device</h2>
<p>The game stores a login key, your settings and your photos on your own device. Photos are never sent to us.</p>
<h2>Children</h2>
<p>Children should ask a parent before they sign in with email or Facebook. Playing as a guest needs neither. They must also ask a parent before buying LlamaCash.</p>
<h2>Deleting it</h2>
<p>You can erase everything yourself at any time. See <a href="/delete-data">how to delete your data</a>.</p>`,
  },
  '/terms': {
    title: 'Terms of use',
    body: `<p>By playing Llama Town you agree to these simple rules. Last changed on ${UPDATED}.</p>
<ul>
<li><p>Be kind. Do not use names that insult or threaten others or that pretend to be someone else.</p></li>
<li><p>In the chat, do not insult, threaten or flood others, and do not ask for passwords, codes, money, addresses or phone numbers. You can hide and report anyone who does. Never share your own.</p></li>
<li><p>Do not cheat, attack the servers or disturb the game for others.</p></li>
<li><p>Coins and other things in the game have no value outside it and cannot be exchanged for money.</p></li>
<li><p>LlamaCash is bought with real money, one for each Philippine peso. It is spent on things in this game, which arrive at once. It cannot be sent to other players or changed back into money. If you paid and nothing arrived, or paid by mistake, write to us. Your rights under the law stay as they are.</p></li>
<li><p>If you are under 18, ask a parent or guardian before you buy LlamaCash.</p></li>
<li><p>A farm that breaks these rules can be suspended or renamed.</p></li>
<li><p>The game is still being made. It can change, pause or contain mistakes, and we cannot promise that it is always available.</p></li>
<li><p>Keep your farm safe by signing in. A guest farm cannot be recovered when the device or browser loses it.</p></li>
</ul>
<p>How we handle your data is in the <a href="/privacy">privacy policy</a>.</p>`,
  },
  '/delete-data': {
    title: 'Delete your data',
    body: `<p>You can erase your farm and everything we keep about you, at once and without asking anyone.</p>
<ol>
<li><p>Open <a href="/">Llama Town</a> and sign in with the same email or Facebook account.</p></li>
<li><p>Tap your picture at the top left.</p></li>
<li><p>Tap <strong>Delete account</strong> and confirm.</p></li>
</ol>
<p>This erases your farm, your email address, and your Facebook name, picture and ID. It cannot be undone. Unused LlamaCash is lost too. Safety copies disappear within seven days. Of payments we keep only the amount, the time and the payment number, without your name, because records of real money must be kept.</p>
<p>To also remove the game from your Facebook account, open Facebook, then Settings, then Apps and websites, choose Llama Town and tap Remove.</p>`,
  },
};
