"""Fills an empty test server with a few accounts and posts, so every screen has something to show."""
import datetime as dt, json, os, sys, urllib.error, urllib.request
API = 'http://127.0.0.1:8099/api/v1'
def call(m, path, body=None, tok=None):
    r = urllib.request.Request(API + path, method=m, data=None if body is None else json.dumps(body).encode(), headers={'Content-Type': 'application/json', **({'Authorization': f'Bearer {tok}'} if tok else {})})
    try:
        with urllib.request.urlopen(r, timeout=30) as x: t = x.read(); return json.loads(t) if t else {}
    except urllib.error.HTTPError as e:
        print('SEED', m, path, e.code, e.read()[:300].decode()); return {}
def user(n, full): return call('POST', '/auth/register', dict(username=n, full_name=full, password='Testing-only-1234', locality='Nagercoil'))['access_token']
a, b = user('qa_anu', 'Anu Test'), user('qa_bala', 'Bala Test')
adm = call('POST', '/auth/login', dict(username='admin', password=os.environ['ADMIN_PASSWORD']))['access_token']
ida, idb = call('GET', '/users/me', tok=a)['id'], call('GET', '/users/me', tok=b)['id']
call('POST', f'/users/{idb}/follow', tok=a); call('POST', f'/users/{ida}/follow', tok=b)
day = lambda n: (dt.datetime.now(dt.UTC) + dt.timedelta(days=n, hours=5.5)).date().isoformat()
now = dt.datetime.now(dt.UTC)
p = call('POST', '/posts', dict(body='Sunrise at the beach today', category='Community', location='Kanyakumari'), b)
call('POST', '/posts', dict(body='My own post', category='Community'), a)
if p: call('POST', f"/posts/{p['id']}/comments", dict(body='Lovely'), a)
call('POST', '/threads', dict(body='Which bus goes to Muttom?'), b)
call('POST', f'/chat/{idb}', dict(body='Hello'), a); call('POST', f'/chat/{ida}', dict(body='Hi there'), b)
call('PUT', '/me/presence', dict(lat=8.18, lng=77.43), b)
call('PUT', '/me/worker', dict(category='Electrician', locality='Nagercoil', about='House wiring and repairs, ten years.', starting_price=300), b)
for w in call('GET', '/admin/workers/pending', tok=adm) or []: call('POST', f"/admin/workers/{w['id']}/decision", dict(approve=True), adm)
pr = call('GET', '/services/providers') or []
if pr: call('POST', '/bookings', dict(provider_id=pr[0]['id'], service_type='Electrician', description='Kitchen light is not working', locality='Nagercoil'), a)
for who in (a, b): call('POST', '/complaints', dict(title='Street light not working', category='Street light', description='The light near the bus stop is off at night.', locality='Nagercoil', urgency='normal'), who)
e = call('POST', '/city-events', dict(title='Free yoga class', kind='health', place='Anna Stadium', town='Nagercoil', summary='Open morning class for everyone.', day=day(3), end_day=day(3), time='06:30'), b)
if e: call('POST', f"/admin/city-events/{e['id']}/decision", dict(approve=True), adm)
call('POST', '/board', dict(kind='lost', category='keys', title='Lost bike keys', details='Two keys on a red ring', town='Nagercoil', place='Vadasery bus stand', day=day(0), phone='9000000000'), b)
call('PUT', '/charity/mine', dict(name='Test Elders Home', kind='elders', town='Nagercoil', about='Home for elders, test entry.', phone='9000000001'), b)
call('POST', '/charity/food', dict(occasion='wedding', food='Rice and sambar', people=40, veg=True, cooked_at=now.isoformat(), pickup_by=(now + dt.timedelta(hours=3)).isoformat(), town='Nagercoil', address='Test hall, Court Road', phone='9000000002', safe=True), a)
call('POST', '/green/trees', dict(species='neem', count=2, town='Nagercoil', place='School gate'), a)
call('POST', '/announcements', dict(title='Heavy rain expected', body='Test notice: rain likely this evening.', locality='Nagercoil', expires_in_hours=24), adm)
# Left waiting, so the review pages have something to decide.
call('POST', '/city-events', dict(title='Book fair', kind='other', place='SLB school', town='Nagercoil', summary='Stalls from many publishers for all ages.', day=day(5), end_day=day(6), time='10:00'), a)
print('SEED done')
