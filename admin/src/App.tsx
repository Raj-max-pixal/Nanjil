import { useEffect, useState } from 'react';
import { Activity, Bell, BriefcaseBusiness, CheckCircle2, ChevronRight, ClipboardCheck, FileBadge, LayoutDashboard, MapPin, Megaphone, Menu, Search, ShieldCheck, Users, X } from 'lucide-react';
import { ComplaintRow, DashboardMetrics, loadDashboard } from './api';

const seedComplaints: ComplaintRow[] = [
  {id:'c1',ref:'NK-261112-0042',title:'Streetlight not working',place:'Suchindram',status:'Assigned',rawStatus:'assigned',acknowledgement:'officially_acknowledged',age:'3h',dept:'Town Panchayat',priority:'Normal'},
  {id:'c2',ref:'NK-261111-0031',title:'Garbage accumulation',place:'Nagercoil',status:'In progress',rawStatus:'in_progress',acknowledgement:'officially_acknowledged',age:'8h',dept:'Municipal Sanitation',priority:'High'},
  {id:'c3',ref:'NK-261110-0018',title:'Pothole on school road',place:'Vadasery',status:'Awaiting review',rawStatus:'awaiting_review',acknowledgement:'community_submitted',age:'3d',dept:'Unassigned',priority:'High'},
  {id:'c4',ref:'NK-261109-0011',title:'Blocked storm-water drain',place:'Kottar',status:'Resolved',rawStatus:'resolved',acknowledgement:'officially_acknowledged',age:'4d',dept:'Municipal Works',priority:'Normal'},
];

const seedMetrics: DashboardMetrics = {active_users:2847,open_complaints:146,resolution_rate:72.4,pending_verifications:38,service_bookings:214,median_response_hours:5.8};

const nav = [
  [LayoutDashboard,'Overview'],[ClipboardCheck,'Complaints'],[FileBadge,'Verifications'],[ShieldCheck,'Moderation'],[BriefcaseBusiness,'Services'],[Megaphone,'Announcements'],[Users,'Users'],[Activity,'Analytics']
] as const;

function Metric({label,value,note,tone='green'}:{label:string,value:string,note:string,tone?:string}) {
  return <article className="metric"><div className={`metric-icon ${tone}`}><Activity size={19}/></div><p>{label}</p><strong>{value}</strong><span>{note}</span></article>
}

export function App() {
  const [active,setActive] = useState('Overview');
  const [complaints,setComplaints] = useState(seedComplaints);
  const [metrics,setMetrics] = useState(seedMetrics);
  const [selected,setSelected] = useState<ComplaintRow | null>(null);
  const [connection,setConnection] = useState<'connecting'|'live'|'demo'>('connecting');
  useEffect(() => { loadDashboard().then((data) => { setComplaints(data.complaints); setMetrics(data.metrics); setConnection('live'); }).catch(() => setConnection('demo')); }, []);
  return <div className="shell">
    <aside className="sidebar">
      <div className="brand"><div className="brandmark">ந</div><div><strong>Namma Kumari</strong><span>Operations</span></div></div>
      <nav>{nav.map(([Icon,name])=><button className={active===name?'active':''} onClick={()=>setActive(name)} key={name}><Icon size={19}/><span>{name}</span>{name==='Verifications'&&<b>38</b>}</button>)}</nav>
      <div className="operator"><div className="avatar">AS</div><div><strong>Arun S.</strong><span>Platform administrator</span></div><ChevronRight size={18}/></div>
    </aside>
    <main>
      <header><button className="mobile-menu"><Menu/></button><div><h1>{active}</h1><p>Friday, 13 November · District operations</p></div><div className="head-actions"><label><Search size={18}/><input placeholder="Search reports, users…"/></label><button className="bell"><Bell size={20}/><i/></button><button className="primary">Create announcement</button></div></header>
      <section className="content">
        <div className="notice"><ShieldCheck/><div><strong>Official access</strong><span>Actions are permission-checked and audited · {connection === 'live' ? 'Live API connected' : connection === 'connecting' ? 'Connecting to API…' : 'Offline demo data'}</span></div><button>View permissions</button></div>
        <div className="section-heading"><div><h2>Good morning, Arun</h2><p>Here’s what needs attention across Kanyakumari today.</p></div><button className="date">Last 7 days⌄</button></div>
        <div className="metrics"><Metric label="Active residents" value={metrics.active_users.toLocaleString()} note="↑ 12.4% this week"/><Metric label="Open complaints" value={metrics.open_complaints.toLocaleString()} note="23 need review" tone="orange"/><Metric label="Resolution rate" value={`${metrics.resolution_rate}%`} note="↑ 4.8% this month" tone="blue"/><Metric label="Pending verification" value={metrics.pending_verifications.toLocaleString()} note="9 older than 48h" tone="purple"/></div>
        <div className="grid">
          <section className="panel complaints"><div className="panel-head"><div><h3>Complaint queue</h3><p>Recent civic issues requiring action</p></div><button onClick={()=>setActive('Complaints')}>View all <ChevronRight size={16}/></button></div>
            <div className="filters"><button className="chosen">All <b>{complaints.length}</b></button><button>Needs review <b>{complaints.filter(c=>c.rawStatus==='awaiting_review').length}</b></button><button>Overdue <b>11</b></button></div>
            <div className="table"><div className="tr labels"><span>Issue</span><span>Location</span><span>Status</span><span>Updated</span><span/></div>{complaints.map(c=><button className="tr" key={c.ref} onClick={()=>setSelected(c)}><span><b>{c.title}</b><small>{c.ref} · {c.priority}</small></span><span><MapPin size={14}/>{c.place}</span><span><i className={'status '+c.status.toLowerCase().replace(' ','-')}/>{c.status}</span><span>{c.age}</span><ChevronRight size={17}/></button>)}</div>
          </section>
          <aside className="panel sidepanel"><div className="panel-head"><div><h3>Operations health</h3><p>Today at a glance</p></div></div>
            <div className="ring"><div><strong>{Math.round(metrics.resolution_rate)}%</strong><span>resolved</span></div></div>
            <div className="health-row"><span><i className="green-dot"/>Median first response</span><strong>{metrics.median_response_hours}h</strong></div><div className="health-row"><span><i className="orange-dot"/>Overdue reports</span><strong>11</strong></div><div className="health-row"><span><i className="blue-dot"/>Service bookings</span><strong>{metrics.service_bookings}</strong></div>
            <button className="outline">Open analytics</button>
          </aside>
        </div>
      </section>
    </main>
    {selected&&<div className="drawer-backdrop" onClick={()=>setSelected(null)}><aside className="drawer" onClick={e=>e.stopPropagation()}><button className="close" onClick={()=>setSelected(null)}><X/></button><span className="eyebrow">{selected.ref}</span><h2>{selected.title}</h2><p><MapPin size={15}/>{selected.place}</p><div className="ack"><CheckCircle2/><div><strong>{selected.acknowledgement==='officially_acknowledged'?'Officially acknowledged':'Community submitted'}</strong><span>{selected.acknowledgement==='officially_acknowledged'?'This report has been accepted into the department workflow.':'No government department has acknowledged this report yet.'}</span></div></div><dl><div><dt>Status</dt><dd>{selected.status}</dd></div><div><dt>Department</dt><dd>{selected.dept}</dd></div><div><dt>Priority</dt><dd>{selected.priority}</dd></div><div><dt>Last update</dt><dd>{selected.age} ago</dd></div></dl><label className="field">Internal assignment<select defaultValue={selected.dept}><option>{selected.dept}</option><option>Municipal Works</option><option>Town Panchayat</option></select></label><label className="field">Public update<textarea placeholder="Write a clear update residents can see…"/></label><button className="primary full">Save update</button><button className="outline full">Open full record</button></aside></div>}
  </div>
}
