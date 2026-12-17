import { useEffect, useState } from 'react';
import { Activity, Bell, BriefcaseBusiness, CheckCircle2, ChevronRight, ClipboardCheck, FileBadge, LayoutDashboard, MapPin, Megaphone, Menu, Search, ShieldCheck, Users, X } from 'lucide-react';
import { ComplaintRow, DashboardMetrics, Session, clearSession, loadDashboard, savedSession, signIn } from './api';

const emptyMetrics: DashboardMetrics = {active_users:0,open_complaints:0,resolution_rate:0,pending_verifications:0,service_bookings:0,median_response_hours:0};

function SignIn({onSignedIn}:{onSignedIn:(s:Session)=>void}) {
  const [error,setError] = useState('');
  const [busy,setBusy] = useState(false);
  return <div className="shell" style={{display:'grid',placeItems:'center',minHeight:'100vh'}}>
    <form className="panel" style={{width:360,padding:28,display:'grid',gap:14}} onSubmit={async (e)=>{
      e.preventDefault(); setBusy(true); setError('');
      const data = new FormData(e.currentTarget);
      try { onSignedIn(await signIn(String(data.get('username')), String(data.get('password')))); }
      catch (err) { setError(err instanceof Error && err.message.includes('authorised') ? err.message : 'Sign-in failed. Check your username and password.'); }
      finally { setBusy(false); }
    }}>
      <div className="brand"><div className="brandmark">ந</div><div><strong>Namma Kumari</strong><span>Operations sign-in</span></div></div>
      <label className="field">Username<input name="username" autoComplete="username" required/></label>
      <label className="field">Password<input name="password" type="password" autoComplete="current-password" required/></label>
      {error&&<p role="alert" style={{color:'#c0392b',margin:0}}>{error}</p>}
      <button className="primary full" disabled={busy}>{busy?'Signing in…':'Sign in'}</button>
    </form>
  </div>;
}

const nav = [
  [LayoutDashboard,'Overview'],[ClipboardCheck,'Complaints'],[FileBadge,'Verifications'],[ShieldCheck,'Moderation'],[BriefcaseBusiness,'Services'],[Megaphone,'Announcements'],[Users,'Users'],[Activity,'Analytics']
] as const;

function Metric({label,value,note,tone='green'}:{label:string,value:string,note:string,tone?:string}) {
  return <article className="metric"><div className={`metric-icon ${tone}`}><Activity size={19}/></div><p>{label}</p><strong>{value}</strong><span>{note}</span></article>
}

export function App() {
  const [session,setSession] = useState<Session | null>(savedSession());
  if (!session) return <SignIn onSignedIn={setSession}/>;
  return <Dashboard session={session} onSignOut={()=>{clearSession(); setSession(null);}}/>;
}

function Dashboard({session,onSignOut}:{session:Session,onSignOut:()=>void}) {
  const [active,setActive] = useState('Overview');
  const [complaints,setComplaints] = useState<ComplaintRow[]>([]);
  const [metrics,setMetrics] = useState(emptyMetrics);
  const [selected,setSelected] = useState<ComplaintRow | null>(null);
  const [connection,setConnection] = useState<'connecting'|'live'|'error'>('connecting');
  useEffect(() => { loadDashboard(session.token).then((data) => { setComplaints(data.complaints); setMetrics(data.metrics); setConnection('live'); }).catch(() => { setConnection('error'); }); }, [session.token]);
  const initials = session.name.split(' ').map(w=>w[0]).join('').slice(0,2).toUpperCase();
  const firstName = session.name.split(' ')[0];
  return <div className="shell">
    <aside className="sidebar">
      <div className="brand"><div className="brandmark">ந</div><div><strong>Namma Kumari</strong><span>Operations</span></div></div>
      <nav>{nav.map(([Icon,name])=><button className={active===name?'active':''} onClick={()=>setActive(name)} key={name}><Icon size={19}/><span>{name}</span>{name==='Verifications'&&metrics.pending_verifications>0&&<b>{metrics.pending_verifications}</b>}</button>)}</nav>
      <div className="operator"><div className="avatar">{initials}</div><div><strong>{session.name}</strong><span>{session.roles.includes('platform_admin')?'Platform administrator':'Official'}</span></div><button className="outline" onClick={onSignOut}>Sign out</button></div>
    </aside>
    <main>
      <header><button className="mobile-menu"><Menu/></button><div><h1>{active}</h1><p>{new Date().toLocaleDateString('en-IN',{weekday:'long',day:'numeric',month:'long'})} · District operations</p></div><div className="head-actions"><label><Search size={18}/><input placeholder="Search reports, users…"/></label><button className="bell"><Bell size={20}/><i/></button><button className="primary">Create announcement</button></div></header>
      <section className="content">
        <div className="notice"><ShieldCheck/><div><strong>Official access</strong><span>Actions are permission-checked and audited · {connection === 'live' ? 'Live API connected' : connection === 'connecting' ? 'Connecting to API…' : 'Could not load live data — sign in again or retry'}</span></div><button>View permissions</button></div>
        <div className="section-heading"><div><h2>Welcome, {firstName}</h2><p>Here’s what needs attention across Kanyakumari today.</p></div><button className="date">Last 7 days⌄</button></div>
        <div className="metrics"><Metric label="Active residents" value={metrics.active_users.toLocaleString()} note="Registered, active accounts"/><Metric label="Open complaints" value={metrics.open_complaints.toLocaleString()} note={`${complaints.filter(c=>c.rawStatus==='awaiting_review').length} awaiting review`} tone="orange"/><Metric label="Resolution rate" value={`${metrics.resolution_rate}%`} note="Resolved or closed, all time" tone="blue"/><Metric label="Pending verification" value={metrics.pending_verifications.toLocaleString()} note="Badge requests awaiting a decision" tone="purple"/></div>
        <div className="grid">
          <section className="panel complaints"><div className="panel-head"><div><h3>Complaint queue</h3><p>Recent civic issues requiring action</p></div><button onClick={()=>setActive('Complaints')}>View all <ChevronRight size={16}/></button></div>
            <div className="filters"><button className="chosen">All <b>{complaints.length}</b></button><button>Needs review <b>{complaints.filter(c=>c.rawStatus==='awaiting_review').length}</b></button></div>
            <div className="table"><div className="tr labels"><span>Issue</span><span>Location</span><span>Status</span><span>Updated</span><span/></div>{complaints.map(c=><button className="tr" key={c.ref} onClick={()=>setSelected(c)}><span><b>{c.title}</b><small>{c.ref} · {c.priority}</small></span><span><MapPin size={14}/>{c.place}</span><span><i className={'status '+c.status.toLowerCase().replace(' ','-')}/>{c.status}</span><span>{c.age}</span><ChevronRight size={17}/></button>)}</div>
          </section>
          <aside className="panel sidepanel"><div className="panel-head"><div><h3>Operations health</h3><p>Today at a glance</p></div></div>
            <div className="ring"><div><strong>{Math.round(metrics.resolution_rate)}%</strong><span>resolved</span></div></div>
            <div className="health-row"><span><i className="green-dot"/>Median first response</span><strong>{metrics.median_response_hours}h</strong></div><div className="health-row"><span><i className="blue-dot"/>Service bookings</span><strong>{metrics.service_bookings}</strong></div>
            <button className="outline">Open analytics</button>
          </aside>
        </div>
      </section>
    </main>
    {selected&&<div className="drawer-backdrop" onClick={()=>setSelected(null)}><aside className="drawer" onClick={e=>e.stopPropagation()}><button className="close" onClick={()=>setSelected(null)}><X/></button><span className="eyebrow">{selected.ref}</span><h2>{selected.title}</h2><p><MapPin size={15}/>{selected.place}</p><div className="ack"><CheckCircle2/><div><strong>{selected.acknowledgement==='officially_acknowledged'?'Officially acknowledged':'Community submitted'}</strong><span>{selected.acknowledgement==='officially_acknowledged'?'This report has been accepted into the department workflow.':'No government department has acknowledged this report yet.'}</span></div></div><dl><div><dt>Status</dt><dd>{selected.status}</dd></div><div><dt>Department</dt><dd>{selected.dept}</dd></div><div><dt>Priority</dt><dd>{selected.priority}</dd></div><div><dt>Last update</dt><dd>{selected.age} ago</dd></div></dl><label className="field">Internal assignment<select defaultValue={selected.dept}><option>{selected.dept}</option><option>Municipal Works</option><option>Town Panchayat</option></select></label><label className="field">Public update<textarea placeholder="Write a clear update residents can see…"/></label><button className="primary full">Save update</button><button className="outline full">Open full record</button></aside></div>}
  </div>
}
