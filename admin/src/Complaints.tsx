import { useState } from 'react';
import { CheckCircle2, ChevronRight, MapPin, X } from 'lucide-react';
import { act } from './api';
import { when, words } from './ui';

export type Complaint = {id: string; reference: string; title: string; description: string; locality: string; status: string; acknowledgement: string; department: string | null; category: string; photo_url: string | null; created_at: string; updated_at: string};

// The same steps the server allows.
const NEXT: Record<string, string[]> = {
  submitted: ['awaiting_review', 'rejected', 'duplicate'],
  awaiting_review: ['verified', 'awaiting_information', 'rejected', 'duplicate'],
  verified: ['assigned'],
  assigned: ['in_progress', 'awaiting_information'],
  in_progress: ['resolved', 'awaiting_information'],
  resolved: ['closed', 'reopened'],
  reopened: ['assigned', 'in_progress'],
  awaiting_information: ['awaiting_review', 'in_progress'],
};

export function ComplaintTable({list, open}: {list: Complaint[]; open: (c: Complaint) => void}) {
  if (!list.length) return <p className="muted pad">No complaints here.</p>;
  return <div className="table"><div className="tr labels"><span>Issue</span><span>Location</span><span>Status</span><span>Updated</span><span/></div>
    {list.map((c) => <button className="tr" key={c.id} onClick={() => open(c)}>
      <span><b>{c.title}</b><small>{c.reference} · {words(c.category)}</small></span>
      <span><MapPin size={14}/>{c.locality}</span>
      <span><i className={'status ' + c.status.replaceAll('_', '-')}/>{words(c.status)}</span>
      <span>{new Date(c.updated_at).toLocaleDateString('en-IN', {day: 'numeric', month: 'short'})}</span><ChevronRight size={17}/>
    </button>)}
  </div>;
}

export function ComplaintDrawer({complaint: c, close, saved}: {complaint: Complaint; close: () => void; saved: () => void}) {
  const next = NEXT[c.status] ?? [];
  const [status, setStatus] = useState(next[0] ?? '');
  const [department, setDepartment] = useState(c.department ?? '');
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function save() {
    setBusy(true); setError('');
    try {
      await act(`/complaints/${c.id}/status`, {status, department: department.trim() || null, public_note: note.trim() || null}, 'PATCH');
      saved();
    } catch (e) { setError((e as Error).message); setBusy(false); }
  }
  return <div className="drawer-backdrop" onClick={close}><aside className="drawer" onClick={(e) => e.stopPropagation()}>
    <button className="close" onClick={close} aria-label="Close"><X/></button>
    <span className="eyebrow">{c.reference}</span><h2>{c.title}</h2><p><MapPin size={15}/>{c.locality}</p>
    <p className="body">{c.description}</p>
    <div className="ack"><CheckCircle2/><div><strong>{c.acknowledgement === 'officially_acknowledged' ? 'Officially acknowledged' : 'Community submitted'}</strong><span>{c.acknowledgement === 'officially_acknowledged' ? 'This report is in the department workflow.' : 'No government department has acknowledged this report yet.'}</span></div></div>
    <dl><div><dt>Status</dt><dd>{words(c.status)}</dd></div><div><dt>Department</dt><dd>{c.department ?? 'Unassigned'}</dd></div><div><dt>Sent</dt><dd>{when(c.created_at)}</dd></div><div><dt>Last update</dt><dd>{when(c.updated_at)}</dd></div></dl>
    {next.length ? <>
      <label className="field">Move to<select value={status} onChange={(e) => setStatus(e.target.value)}>{next.map((s) => <option key={s} value={s}>{words(s)}</option>)}</select></label>
      <label className="field">Department<input value={department} maxLength={120} placeholder="For example, Municipal Works" onChange={(e) => setDepartment(e.target.value)}/></label>
      <label className="field">Public update<textarea value={note} maxLength={1000} placeholder="Write a clear update residents can see…" onChange={(e) => setNote(e.target.value)}/></label>
      <button className="primary full" disabled={busy} onClick={save}>{busy ? 'Saving…' : 'Save update'}</button>
      {error && <p className="error" role="alert">{error}</p>}
    </> : <p className="muted">This complaint is finished. No further steps.</p>}
  </aside></div>;
}
