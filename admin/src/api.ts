export type ComplaintRow = {
  id: string;
  ref: string;
  title: string;
  place: string;
  status: string;
  rawStatus: string;
  acknowledgement: string;
  age: string;
  dept: string;
  priority: string;
};

export type DashboardMetrics = {
  active_users: number;
  open_complaints: number;
  resolution_rate: number;
  pending_verifications: number;
  service_bookings: number;
  median_response_hours: number;
};

const baseUrl = import.meta.env.VITE_API_URL ?? 'http://127.0.0.1:8000/api/v1';

const titleCase = (value: string) => value.replaceAll('_', ' ').replace(/^./, (letter) => letter.toUpperCase());

function relativeAge(value: string): string {
  const hours = Math.max(1, Math.round((Date.now() - new Date(value).getTime()) / 3_600_000));
  return hours < 24 ? `${hours}h` : `${Math.round(hours / 24)}d`;
}

async function request<T>(path: string, init?: RequestInit): Promise<T> {
  const response = await fetch(`${baseUrl}${path}`, init);
  if (!response.ok) throw new Error(`API request failed (${response.status})`);
  return response.json() as Promise<T>;
}

export type Session = {token: string; name: string; roles: string[]};

const SESSION_KEY = 'nk_admin_session';

export function savedSession(): Session | null {
  try { return JSON.parse(sessionStorage.getItem(SESSION_KEY) ?? 'null'); } catch { return null; }
}

export function clearSession() { sessionStorage.removeItem(SESSION_KEY); }

export async function signIn(username: string, password: string): Promise<Session> {
  const result = await request<{access_token: string; user: {full_name: string; roles: string[]}}>('/auth/login', {
    method: 'POST',
    headers: {'Content-Type': 'application/json'},
    body: JSON.stringify({username, password}),
  });
  const allowed = ['platform_admin', 'official'];
  if (!result.user.roles.some((role) => allowed.includes(role))) throw new Error('This account is not authorised for operations access.');
  const session = {token: result.access_token, name: result.user.full_name, roles: result.user.roles};
  sessionStorage.setItem(SESSION_KEY, JSON.stringify(session));
  return session;
}

export async function loadDashboard(token: string): Promise<{metrics: DashboardMetrics; complaints: ComplaintRow[]}> {
  const headers = {Authorization: `Bearer ${token}`};
  const [metrics, records] = await Promise.all([
    request<DashboardMetrics>('/admin/metrics', {headers}),
    request<Array<{id:string;reference:string;title:string;locality:string;status:string;acknowledgement:string;department:string|null;category:string;updated_at:string}>>('/complaints', {headers}),
  ]);
  return {
    metrics,
    complaints: records.map((record) => ({
      id: record.id,
      ref: record.reference,
      title: record.title,
      place: record.locality,
      rawStatus: record.status,
      status: titleCase(record.status),
      acknowledgement: record.acknowledgement,
      age: relativeAge(record.updated_at),
      dept: record.department ?? 'Unassigned',
      priority: ['Road', 'Electricity', 'Emergency'].includes(record.category) ? 'High' : 'Normal',
    })),
  };
}
