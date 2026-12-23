import { ReactNode, useCallback, useEffect, useState } from 'react';
import { act, get, picture } from './api';

export const words = (value: string) => value.replaceAll('_', ' ').replace(/^./, (l) => l.toUpperCase());
export const when = (value: string) => new Date(value).toLocaleString('en-IN', {dateStyle: 'medium', timeStyle: 'short'});

export function useLoad<T>(path: string) {
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState('');
  const reload = useCallback(() => get<T>(path).then((d) => { setData(d); setError(''); }).catch((e) => setError(e.message)), [path]);
  useEffect(() => { reload(); }, [reload]);
  return {data, error, reload};
}

export function Photo({path, alt}: {path: string; alt: string}) {
  const [url, setUrl] = useState('');
  useEffect(() => {
    let made = '';
    picture(path).then((u) => { made = u; setUrl(u); }).catch(() => setUrl(''));
    return () => { if (made) URL.revokeObjectURL(made); };
  }, [path]);
  return url ? <img className="review-photo" src={url} alt={alt}/> : <p className="muted">Loading photo…</p>;
}

export type Choice = {label: string; path: string; body?: unknown; primary?: boolean; /** Ask for a reason and send it as review_note. */ reason?: boolean};
export type Item = {id: string; title: string; lines: (string | null | undefined)[]; photo?: string; choices: Choice[]};

function Card({item, done}: {item: Item; done: () => void}) {
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const needsNote = item.choices.some((c) => c.reason);
  async function run(choice: Choice) {
    if (choice.reason && !note.trim()) { setError('Write a reason first. The person will see it.'); return; }
    setBusy(true); setError('');
    try {
      await act(choice.path, choice.reason ? {...(choice.body as object), review_note: note.trim()} : choice.body);
      done();
    } catch (e) { setError((e as Error).message); setBusy(false); }
  }
  return <article className="card">
    <h4>{item.title}</h4>
    {item.lines.filter(Boolean).map((line, i) => <p key={i}>{line}</p>)}
    {item.photo && <Photo path={item.photo} alt={item.title}/>}
    {needsNote && <input aria-label="Reason" placeholder="Reason (needed to reject)" value={note} maxLength={300} onChange={(e) => setNote(e.target.value)}/>}
    <div className="choices">{item.choices.map((c) => <button key={c.label} disabled={busy} className={c.primary ? 'primary' : 'outline'} onClick={() => run(c)}>{c.label}</button>)}</div>
    {error && <p className="error" role="alert">{error}</p>}
  </article>;
}

/** One list of things waiting for a decision. */
export function Queue<T>({title, path, items, onChange}: {title: string; path: string; items: (data: T) => Item[]; onChange?: () => void}) {
  const {data, error, reload} = useLoad<T>(path);
  const list = data ? items(data) : [];
  return <section className="panel queue">
    <div className="panel-head"><h3>{title}</h3><span className="count">{data ? list.length : '…'}</span></div>
    {error && <p className="error pad" role="alert">{error} <button className="outline" onClick={reload}>Retry</button></p>}
    {data && !list.length && <p className="muted pad">Nothing waiting.</p>}
    {list.map((item) => <Card key={item.id} item={item} done={() => { reload(); onChange?.(); }}/>)}
  </section>;
}

export function Page({note, children}: {note?: string; children: ReactNode}) {
  return <>{note && <p className="muted">{note}</p>}{children}</>;
}
