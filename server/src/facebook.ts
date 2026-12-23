export type FacebookUser = { id: string; name: string };
export type Facebook = { loginUrl(state: string): string; identify(code: string): Promise<FacebookUser> };

const VERSION = 'v27.0';

/** Server side of Facebook Login's code flow. The app secret never leaves the server. */
export function createFacebook(options: {
  appId: string;
  appSecret: string;
  publicUrl: string;
  dialogBase?: string; // tests point these two at a fake Facebook
  graphBase?: string;
}): Facebook {
  const { appId, appSecret, publicUrl } = options;
  const dialog = options.dialogBase ?? 'https://www.facebook.com';
  const graph = options.graphBase ?? 'https://graph.facebook.com';
  const redirectUri = `${publicUrl}/auth/facebook/callback`;

  async function get(url: string, headers: Record<string, string> = {}) {
    const res = await fetch(url, { headers, signal: AbortSignal.timeout(10_000) });
    if (!res.ok) throw new Error(`Facebook answered ${res.status}`);
    return (await res.json()) as Record<string, unknown>;
  }

  return {
    loginUrl: (state) =>
      `${dialog}/${VERSION}/dialog/oauth?${new URLSearchParams({ client_id: appId, redirect_uri: redirectUri, state, response_type: 'code', scope: 'public_profile' })}`,
    async identify(code) {
      const query = new URLSearchParams({ client_id: appId, client_secret: appSecret, redirect_uri: redirectUri, code });
      const { access_token } = await get(`${graph}/${VERSION}/oauth/access_token?${query}`);
      const me = await get(`${graph}/${VERSION}/me?fields=id,name`, { authorization: `Bearer ${access_token}` });
      if (typeof me.id !== 'string' || !me.id) throw new Error('Facebook sent no user id');
      return { id: me.id, name: typeof me.name === 'string' ? me.name : 'Facebook user' };
    },
  };
}
