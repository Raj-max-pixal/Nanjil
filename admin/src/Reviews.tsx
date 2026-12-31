import { Choice, Page, Queue, when, words } from './ui';

const approve = (path: string, reason = true): Choice[] => [
  {label: 'Approve', path, body: {approve: true}, primary: true},
  {label: 'Reject', path, body: {approve: false}, reason},
];

export function Verifications({onChange}: {onChange: () => void}) {
  return <Page note="Check an official through their office or official email before you give a blue tick.">
    <Queue<any[]> title="Tick requests" path="/admin/verification/requests" onChange={onChange} items={(list) => list.map((r) => ({
      id: r.id, title: `${r.full_name} (@${r.username})`,
      lines: [`Asks for: ${words(r.badge)}${r.organisation ? ` · ${r.organisation}` : ''}`, r.evidence_note, `Sent ${when(r.created_at)}`],
      choices: approve(`/admin/verification/requests/${r.id}/decision`),
    }))}/>
  </Page>;
}

export function Moderation() {
  return <Page note="Everything people have sent that needs a decision.">
    <Queue<any[]> title="Photos" path="/admin/spot-photos/pending" items={(list) => list.map((p) => ({
      id: p.id, title: p.name, lines: [p.caption, `For: ${p.spot_id}`], photo: `/admin/spot-photos/${p.id}/image`,
      choices: approve(`/admin/spot-photos/${p.id}/decision`),
    }))}/>
    <Queue<any[]> title="Reports from users" path="/admin/reports" items={(list) => list.map((r) => ({
      id: r.id, title: `${words(r.reason)} · ${words(r.target_type)}`, lines: [r.detail, `Item: ${r.target_id}`, when(r.created_at)],
      choices: [
        {label: 'Action taken', path: `/admin/reports/${r.id}/decision`, body: {action_taken: true}, primary: true},
        {label: 'Dismiss', path: `/admin/reports/${r.id}/decision`, body: {action_taken: false}},
      ],
    }))}/>
    <Queue<any[]> title="Flagged problems and comments" path="/admin/problem-flags" items={(list) => list.map((f) => ({
      id: f.kind + f.id, title: f.title, lines: [f.body, `By ${f.person}`, `Flagged: ${f.reasons.map(words).join(', ')}`],
      choices: [
        {label: 'Keep it', path: `/admin/problem-flags/${f.kind}/${f.id}`, body: {remove: false}, primary: true},
        {label: 'Remove it', path: `/admin/problem-flags/${f.kind}/${f.id}`, body: {remove: true}},
      ],
    }))}/>
    <Queue<any[]> title="Flagged community posts" path="/admin/board-flags" items={(list) => list.map((f) => ({
      id: f.id, title: f.title, lines: [f.body, `By ${f.person}`, `Flagged: ${f.reasons.map(words).join(', ')}`],
      choices: [
        {label: 'Keep it', path: `/admin/board-flags/${f.id}`, body: {remove: false}, primary: true},
        {label: 'Remove it', path: `/admin/board-flags/${f.id}`, body: {remove: true}},
      ],
    }))}/>
    <Queue<{salons: any[]; claims: any[]}> title="Shops and owner claims" path="/admin/salons/pending" items={(q) => [
      ...q.salons.map((s) => ({id: s.id, title: `New: ${s.name}`, lines: [words(s.kind), s.address, s.phone, s.about], choices: approve(`/admin/salons/${s.id}/decision`)})),
      ...q.claims.map((c) => ({id: c.id, title: `Owner claim: ${c.salon_name}`, lines: [`${c.person} (@${c.username}) · ${c.phone}`, c.message, `Shop's listed phone: ${c.salon_phone || 'none'}. Call it before approving.`], choices: approve(`/admin/salon-claims/${c.id}/decision`)})),
    ]}/>
    <Queue<any[]> title="Events" path="/admin/city-events/pending" items={(list) => list.map((e) => ({
      id: e.id, title: e.title, lines: [`${e.day}${e.end_day !== e.day ? ` to ${e.end_day}` : ''} ${e.time}`, `${e.place}, ${e.town}`, e.summary, e.link],
      choices: approve(`/admin/city-events/${e.id}/decision`),
    }))}/>
    <Queue<any[]> title="Jobs and rentals" path="/admin/listings/pending" items={(list) => list.map((l) => ({
      id: l.kind + l.id, title: `${words(l.kind)}: ${l.title}`, lines: l.lines,
      choices: [
        {label: 'Approve', path: `/admin/listings/${l.kind}/${l.id}/decision`, body: {approve: true}, primary: true},
        {label: 'Reject', path: `/admin/listings/${l.kind}/${l.id}/decision`, body: {approve: false}},
      ],
    }))}/>
    <Queue<any[]> title="Places" path="/admin/places/pending" items={(list) => list.map((p) => ({
      id: p.id, title: p.name, lines: [`${words(p.category)} · ${p.locality}`, p.address, p.summary],
      choices: approve(`/admin/places/${p.id}/decision`),
    }))}/>
    <Queue<any[]> title="Workers" path="/admin/workers/pending" items={(list) => list.map((w) => ({
      id: w.id, title: `${w.name} (@${w.username})`, lines: [`${w.category} · ${w.locality}`, w.about, w.starting_price == null ? '' : `From ₹${w.starting_price}`],
      choices: approve(`/admin/workers/${w.id}/decision`),
    }))}/>
    <Queue<any[]> title="Kumari People" path="/admin/city/people/pending" items={(list) => list.map((p) => ({
      id: p.id, title: p.name, lines: [p.headline, `${p.building} · ${p.town}`, p.link],
      choices: approve(`/admin/city/people/${p.id}/decision`),
    }))}/>
    <Queue<any[]> title="Charities" path="/admin/charities" items={(list) => list.filter((c) => c.status === 'pending').map((c) => ({
      id: c.id, title: c.name, lines: [`${words(c.kind)} · ${c.town}`, c.about, c.phone, 'Check the charity is real before approving.'],
      choices: [
        {label: 'Approve', path: `/admin/charities/${c.id}/approve`, primary: true},
        {label: 'Reject', path: `/admin/charities/${c.id}/reject`},
      ],
    }))}/>
  </Page>;
}
