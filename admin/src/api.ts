export type Session = {token: string; refresh: string; name: string; roles: string[]};

const baseUrl = import.meta.env.VITE_API_URL ?? 'http://127.0.0.1:8000/api/v1';
const SESSION_KEY = 'nk_admin_session';

export function savedSession(): Session | null {
  try { return JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null'); } catch { return null; }
}
function keep(session: Session) { try { sessionStorage.setItem(SESSION_KEY, JSON.stringify(session)); } catch { /* private window */ } }
export function clearSession() { sessionStorage.removeItem(SESSION_KEY); }

// Set by the app so an expired sign-in returns to the sign-in page.
export let onExpired = () => {};
export function whenExpired(handler: () => void) { onExpired = handler; }

async function send(path: string, init: RequestInit = {}): Promise<Response> {
  const session = savedSession();
  const headers: Record<string, string> = {};
  if (init.body) headers['Content-Type'] = 'application/json';
  if (session) headers.Authorization = `Bearer ${session.token}`;
  return fetch(`${baseUrl}${path}`, {...init, headers});
}

let refreshing: Promise<boolean> | null = null;
async function refresh(): Promise<boolean> {
  const session = savedSession();
  if (!session?.refresh) return false;
  const response = await fetch(`${baseUrl}/auth/refresh`, {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({refresh_token: session.refresh})});
  if (!response.ok) return false;
  const result = await response.json();
  keep({...session, token: result.access_token, refresh: result.refresh_token});
  return true;
}

function message(body: any, status: number): string {
  const detail = body?.error ?? body?.detail ?? body;
  return typeof detail?.message === 'string' ? detail.message : `The server refused this (${status}).`;
}

async function checked(path: string, init?: RequestInit): Promise<Response> {
  let response = await send(path, init);
  if (response.status === 401) {
    // One refresh at a time: each refresh token works only once.
    refreshing ??= refresh().finally(() => { refreshing = null; });
    if (await refreshing) response = await send(path, init);
    if (response.status === 401) { clearSession(); onExpired(); }
  }
  if (!response.ok) throw new Error(message(await response.json().catch(() => null), response.status));
  return response;
}

export async function get<T>(path: string): Promise<T> { return (await checked(path)).json(); }
export async function act(path: string, body?: unknown, method = 'POST'): Promise<void> {
  await checked(path, {method, body: body === undefined ? undefined : JSON.stringify(body)});
}
export async function ask<T>(path: string, body: unknown): Promise<T> {
  return (await checked(path, {method: 'POST', body: JSON.stringify(body)})).json();
}
export async function picture(path: string): Promise<string> { return URL.createObjectURL(await (await checked(path)).blob()); }

export async function signIn(username: string, password: string, code = ''): Promise<Session> {
  const response = await fetch(`${baseUrl}/auth/login`, {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({username, password, code})});
  const result = await response.json().catch(() => null);
  if (!response.ok) throw new Error(message(result, response.status));
  if (!result.user.roles.some((role: string) => ['platform_admin', 'official'].includes(role))) throw new Error('This account is not authorised for operations access.');
  const session = {token: result.access_token, refresh: result.refresh_token, name: result.user.full_name, roles: result.user.roles};
  keep(session);
  return session;
}
