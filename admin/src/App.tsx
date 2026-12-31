import { FormEvent, useEffect, useState } from 'react';
import { Activity, ClipboardCheck, FileBadge, History, LayoutDashboard, Megaphone, Menu, ShieldCheck } from 'lucide-react';
import { Session, act, clearSession, savedSession, signIn, whenExpired, ask} from './api';
import { Complaint, ComplaintDrawer, ComplaintTable } from './Complaints';
import { Moderation, Verifications } from './Reviews';
import { useLoad, when, words } from './ui';

type Metrics = {active_users: number; open_complaints: number; resolution_rate: number; pending_verifications: number; service_bookings: number; median_response_hours: number};

function SignIn({onSignedIn}: {onSignedIn: (s: Session) => void}) {
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  return <div className="signin">
    <form className="panel" onSubmit={async (e) => {
      e.preventDefault(); setBusy(true); setError('');
      const data = new FormData(e.currentTarget);
      try { onSignedIn(await signIn(String(data.get('username')), String(data.get('password')))); }
      catch (err) { setError(err instanceof TypeError ? 'Cannot reach the server. Wait a minute and try again.' : (err as Error).message); }
      finally { setBusy(false); }
    }}>
      <div className="brand"><img className="brandmark" src="/logo.png" alt=""/><div><strong>Naanjil</strong><span>Operations sign-in</span></div></div>
      <label className="field">Username<input name="username" autoComplete="username" required/></label>
      <label className="field">Password<input name="password" type="password" autoComplete="current-password" required/></label>
      {error && <p role="alert" className="error">{error}</p>}
      <button className="primary full" disabled={busy}>{busy ? 'Signing in…' : 'Sign in'}</button>
    </form>
  </div>;
}

export function App() {
  const [session, setSession] = useState<Session | null>(savedSession());
  useEffect(() => whenExpired(() => setSession(null)), []);
  if (!session) return <SignIn onSignedIn={setSession}/>;
  return <Dashboard session={session} onSignOut={() => { clearSession(); setSession(null); }}/>;
}

function Metric({label, value, note, tone = 'green'}: {label: string; value: string; note: string; tone?: string}) {
  return <article className="metric"><div className={`metric-icon ${tone}`}><Activity size={19}/></div><p>{label}</p><strong>{value}</strong><span>{note}</span></article>;
}

function Complaints({filterable}: {filterable: boolean}) {
  const {data, error, reload} = useLoad<Complaint[]>('/complaints');
  const [filter, setFilter] = useState('open');
  const [selected, setSelected] = useState<Complaint | null>(null);
  const done = ['resolved', 'closed', 'rejected', 'duplicate'];
  const list = (data ?? []).filter((c) => filter === 'all' || (filter === 'open') !== done.includes(c.status));
  return <section className="panel">
    <div className="panel-head"><h3>Complaints</h3><button className="outline" onClick={reload}>Refresh</button></div>
    {filterable && <div className="filters">{['open', 'finished', 'all'].map((f) => <button key={f} className={f === filter ? 'chosen' : ''} onClick={() => setFilter(f)}>{words(f)}</button>)}</div>}
    {error && <p className="error pad" role="alert">{error}</p>}
    {data ? <ComplaintTable list={list} open={setSelected}/> : !error && <p className="muted pad">Loading…</p>}
    {selected && <ComplaintDrawer key={selected.id} complaint={selected} close={() => setSelected(null)} saved={() => { setSelected(null); reload(); }}/>}
  </section>;
}

function Overview() {
  const {data: m, error} = useLoad<Metrics>('/admin/metrics');
  return <>
    {error && <p className="error" role="alert">{error}</p>}
    {m && <div className="metrics">
      <Metric label="Active residents" value={m.active_users.toLocaleString()} note="Registered, active accounts"/>
      <Metric label="Open complaints" value={m.open_complaints.toLocaleString()} note="Not yet resolved" tone="orange"/>
      <Metric label="Resolution rate" value={`${m.resolution_rate}%`} note="Resolved or closed, all time" tone="blue"/>
      <Metric label="Pending verification" value={m.pending_verifications.toLocaleString()} note="Tick requests waiting" tone="purple"/>
      <Metric label="Median first response" value={`${m.median_response_hours}h`} note="From complaint to first action"/>
      <Metric label="Service bookings" value={m.service_bookings.toLocaleString()} note="All time" tone="blue"/>
    </div>}
    <Complaints filterable={false}/>
  </>;
}

function Announcements() {
  const {data, error, reload} = useLoad<{id: string; title: string; body: string; severity: string; locality: string | null; author_name: string; created_at: string}[]>('/announcements');
  const [busy, setBusy] = useState(false);
  const [result, setResult] = useState('');
  async function publish(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const form = e.currentTarget, data = new FormData(form);
    setBusy(true); setResult('');
    try {
      const days = Number(data.get('days'));
      await act('/announcements', {title: data.get('title'), body: data.get('body'), severity: data.get('severity'), locality: String(data.get('locality')).trim() || null, expires_in_hours: days ? days * 24 : null});
      form.reset(); setResult('Published.'); reload();
    } catch (err) { setResult((err as Error).message); }
    setBusy(false);
  }
  async function remove(id: string, title: string) {
    if (!window.confirm(`Remove "${title}"? People will stop seeing it.`)) return;
    setBusy(true); setResult('');
    try { await act(`/announcements/${id}`, undefined, 'DELETE'); setResult('Removed.'); reload(); }
    catch (err) { setResult((err as Error).message); }
    setBusy(false);
  }
  return <>
    <form className="panel form" onSubmit={publish}>
      <h3>New announcement</h3>
      <label className="field">Title<input name="title" required minLength={4} maxLength={140}/></label>
      <label className="field">Message<textarea name="body" required minLength={10} maxLength={4000}/></label>
      <label className="field">Importance<select name="severity"><option value="info">Information</option><option value="advisory">Advisory</option><option value="emergency">Emergency</option></select></label>
      <label className="field">Area (leave empty for the whole district)<input name="locality" maxLength={120}/></label>
      <label className="field">Show for how many days (empty = until removed)<input name="days" type="number" min={1} max={90}/></label>
      <button className="primary full" disabled={busy}>{busy ? 'Publishing…' : 'Publish to everyone'}</button>
      {result && <p role="status">{result}</p>}
    </form>
    <section className="panel queue">
      <div className="panel-head"><h3>Live now</h3></div>
      {error && <p className="error pad">{error}</p>}
      {data && !data.length && <p className="muted pad">No announcements.</p>}
      {data?.map((a) => <article className="card" key={a.id}><h4>{a.title}</h4><p>{a.body}</p><p className="muted">{words(a.severity)} · {a.locality ?? 'Whole district'} · {a.author_name} · {when(a.created_at)}</p><button className="outline" disabled={busy} onClick={() => remove(a.id, a.title)}>Remove</button></article>)}
    </section>
  </>;
}

function Polls() {
  const {data, error, reload} = useLoad<{id: string; question: string; options: string[]; votes: number[]; closes_on: string; open: boolean}[]>('/polls');
  const [question, setQuestion] = useState('');
  const [answers, setAnswers] = useState('');
  const [closes, setCloses] = useState('');
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState('');
  async function run(work: () => Promise<void>) {
    setBusy(true); setFailed('');
    try { await work(); await reload(); } catch (e) { setFailed((e as Error).message); }
    setBusy(false);
  }
  const add = () => run(async () => {
    await act('/admin/polls', {question: question.trim(), options: answers.split('\n').map((a) => a.trim()).filter(Boolean), closes_on: closes});
    setQuestion(''); setAnswers(''); setCloses('');
  });
  return <>
    <section className="panel queue">
      <div className="panel-head"><h3>New poll</h3></div>
      <article className="card">
        <input aria-label="Question" placeholder="Question" value={question} maxLength={200} onChange={(e) => setQuestion(e.target.value)}/>
        <textarea aria-label="Answers" placeholder="Answers, one on each line (2 to 5)" rows={5} value={answers} onChange={(e) => setAnswers(e.target.value)}/>
        <label>Last day to vote <input type="date" value={closes} onChange={(e) => setCloses(e.target.value)}/></label>
        <div className="choices"><button className="primary" disabled={busy || !question.trim() || !closes} onClick={add}>Publish poll</button></div>
        {failed && <p className="error" role="alert">{failed}</p>}
      </article>
    </section>
    <section className="panel queue">
      <div className="panel-head"><h3>Polls</h3></div>
      {error && <p className="error pad">{error}</p>}
      {data && !data.length && <p className="muted pad">No polls yet.</p>}
      {data?.map((p) => <article className="card" key={p.id}><h4>{p.question}</h4>{p.options.map((o, i) => <p key={o}>{o}: {p.votes[i]}</p>)}<p className="muted">{p.open ? 'Open until' : 'Closed on'} {p.closes_on}</p><button className="outline" disabled={busy} onClick={() => { if (window.confirm(`Remove "${p.question}" and its votes?`)) run(() => act(`/admin/polls/${p.id}`, undefined, 'DELETE')); }}>Remove</button></article>)}
    </section>
  </>;
}

function PasswordCodes() {
  const [username, setUsername] = useState('');
  const [made, setMade] = useState<{username: string; full_name: string; code: string; minutes: number} | null>(null);
  const [busy, setBusy] = useState(false);
  const [failed, setFailed] = useState('');
  async function make() {
    setBusy(true); setFailed(''); setMade(null);
    try { setMade(await ask('/admin/password-codes', {username: username.trim()})); } catch (e) { setFailed((e as Error).message); }
    setBusy(false);
  }
  return <section className="panel queue">
    <div className="panel-head"><h3>Forgot password</h3></div>
    <article className="card">
      <p>Give a code only after you are sure the person owns the account, for example by calling a number you already know is theirs.</p>
      <input aria-label="Username" placeholder="Username" value={username} maxLength={30} onChange={(e) => setUsername(e.target.value)}/>
      <div className="choices"><button className="primary" disabled={busy || username.trim().length < 3} onClick={make}>Make code</button></div>
      {failed && <p className="error" role="alert">{failed}</p>}
      {made && <div role="status"><h4>{made.code}</h4><p className="muted">For {made.full_name} (@{made.username}). Works once, for {made.minutes} minutes.</p></div>}
    </article>
  </section>;
}

function ActivityLog() {
  const {data, error} = useLoad<{id: number; actor_username: string | null; action: string; target_type: string; target_id: string; created_at: string}[]>('/admin/audit-log');
  return <section className="panel queue">
    <div className="panel-head"><h3>Who did what</h3></div>
    {error && <p className="error pad">{error}</p>}
    {data && !data.length && <p className="muted pad">Nothing recorded yet.</p>}
    {data?.map((a) => <article className="card" key={a.id}><h4>{words(a.action.replaceAll('.', ' '))}</h4><p className="muted">{a.actor_username ?? 'Removed account'} · {words(a.target_type)} {a.target_id} · {when(a.created_at)}</p></article>)}
  </section>;
}

function Dashboard({session, onSignOut}: {session: Session; onSignOut: () => void}) {
  const admin = session.roles.includes('platform_admin');
  // Officials handle complaints and announcements; only the administrator reviews people and content.
  const pages = [
    {name: 'Overview', icon: LayoutDashboard}, {name: 'Complaints', icon: ClipboardCheck},
    ...(admin ? [{name: 'Verifications', icon: FileBadge}, {name: 'Moderation', icon: ShieldCheck}, {name: 'Polls', icon: ClipboardCheck}, {name: 'Passwords', icon: ShieldCheck}] : []),
    {name: 'Announcements', icon: Megaphone},
    ...(admin ? [{name: 'Activity log', icon: History}] : []),
  ];
  const [active, setActive] = useState('Overview');
  const [menu, setMenu] = useState(false);
  const [decided, setDecided] = useState(0);
  const initials = session.name.split(' ').map((w) => w[0]).join('').slice(0, 2).toUpperCase();
  return <div className="shell">
    <aside className={menu ? 'sidebar open' : 'sidebar'}>
      <div className="brand"><img className="brandmark" src="/logo.png" alt=""/><div><strong>Naanjil</strong><span>Operations</span></div></div>
      <nav>{pages.map(({name, icon: Icon}) => <button className={active === name ? 'active' : ''} onClick={() => { setActive(name); setMenu(false); }} key={name}><Icon size={19}/><span>{name}</span></button>)}</nav>
      <div className="operator"><div className="avatar">{initials}</div><div><strong>{session.name}</strong><span>{admin ? 'Platform administrator' : 'Official'}</span></div><button className="outline" onClick={onSignOut}>Sign out</button></div>
    </aside>
    {menu && <div className="menu-backdrop" onClick={() => setMenu(false)}/>}
    <main>
      <header><button className="mobile-menu" aria-label="Menu" onClick={() => setMenu(true)}><Menu/></button><div><h1>{active}</h1><p>{new Date().toLocaleDateString('en-IN', {weekday: 'long', day: 'numeric', month: 'long'})} · District operations</p></div></header>
      <section className="content">
        {active === 'Overview' && <Overview/>}
        {active === 'Complaints' && <Complaints filterable/>}
        {active === 'Verifications' && <Verifications key={decided} onChange={() => setDecided((n) => n + 1)}/>}
        {active === 'Moderation' && <Moderation/>}
        {active === 'Polls' && <Polls/>}
        {active === 'Passwords' && <PasswordCodes/>}
        {active === 'Announcements' && <Announcements/>}
        {active === 'Activity log' && <ActivityLog/>}
      </section>
    </main>
  </div>;
}
