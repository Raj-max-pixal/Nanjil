"""Opens the built app in Chrome, signs in, presses every button it can find, and reports errors, dead buttons and broken links."""
import collections, json, re, sys, time, zlib
from playwright.sync_api import sync_playwright
MODE, SHARD, SHARDS, BUDGET = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]) * 60
SKIP = re.compile(r'sign out|log out|delete my account|delete account', re.I)
URL = 'http://127.0.0.1:8098/?x=code'
SIZE = {'width': 1280, 'height': 860} if MODE == 'desktop' else {'width': 390, 'height': 844}
T0 = time.time(); issues = collections.OrderedDict(); links = {}; stats = collections.Counter(); screens = {}
trail = ['start']
def note(kind, what):
    k = (kind, re.sub(r'\d{4,}|[0-9a-f]{8}-[0-9a-f-]{27}', '#', what)[:600])
    if k not in issues: issues[k] = ' > '.join(trail); print('ISSUE', kind, '|', k[1].replace('\n', ' ~ '), '|', issues[k], flush=True)
JS = '''() => { const out=[]; const W=innerWidth,H=innerHeight;
 const root=document.querySelector('flt-semantics-host')||document;
 for (const e of root.querySelectorAll('flt-semantics,input,textarea,a')) {
  const r=e.getBoundingClientRect(); if(r.width<4||r.height<4) continue;
  const role=e.getAttribute('role')||e.tagName.toLowerCase();
  const tap=e.hasAttribute('flt-tappable')||role==='button'||role==='tab'||role==='checkbox'||role==='switch'||role==='radio'||role==='a'||role==='link'||role==='menuitem';
  const label=(e.getAttribute('aria-label')||e.innerText||e.getAttribute('placeholder')||'').trim().replace(/\\s+/g,' ').slice(0,90);
  out.push({role,tap,label,x:r.x,y:r.y,w:r.width,h:r.height,dis:e.getAttribute('aria-disabled')==='true',st:(e.getAttribute('aria-checked')||'')+(e.getAttribute('aria-selected')||'')+(e.getAttribute('aria-expanded')||'')+(e.value||'')}); }
 return out; }'''
with sync_playwright() as p:
    b = p.chromium.launch(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'])
    ctx = b.new_context(viewport=SIZE, service_workers='block')
    ctx.route(re.compile(r'onrender\.com/health'), lambda r: r.abort())
    pg = ctx.new_page()
    def con(m):
        t = m.text
        if re.search(r'overflowed by|EXCEPTION CAUGHT|Another exception|Null check|Assertion failed|NoSuchMethod|TypeError|RangeError|setState\(\) called', t): note('app-error', t)
    def resp(r):
        if '127.0.0.1:8099' in r.url and r.status >= 400: note(f'api-{r.status}', f'{r.request.method} {re.sub("http://127.0.0.1:8099/api/v1", "", r.url)}')
    pg.on('console', con); pg.on('pageerror', lambda e: note('js-error', str(e))); pg.on('response', resp)
    def popup(q):
        try: q.wait_for_load_state('commit', timeout=12000)
        except Exception: pass
        links.setdefault(q.url.split('#')[0][:200], ' > '.join(trail))
        try: q.close()
        except Exception: pass
    ctx.on('page', lambda q: None if q == pg else popup(q))
    def items():
        try: return pg.evaluate(JS)
        except Exception: return []
    def sig(its=None): return zlib.crc32(json.dumps([(i['role'], i['label'], i['st'], round(i['y'] / 8)) for i in (items() if its is None else its)]).encode())
    def settle(limit=5.0):
        last, t = None, time.time()
        while time.time() - t < limit:
            pg.wait_for_timeout(300); s = sig()
            if s == last: return s
            last = s
        return last
    def boot():
        pg.goto(URL); 
        for _ in range(60):
            pg.wait_for_timeout(500)
            if pg.evaluate("!!document.querySelector('flt-semantics-placeholder')"): break
        pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()"); pg.wait_for_timeout(1200); settle()
        if MODE == 'guest':
            pg.wait_for_timeout(1800); hit('Explore as a guest') or hit('Skip'); settle()
    def find(label, y=None):
        c = [i for i in items() if i['tap'] and i['label'] == label and 0 <= i['y'] + i['h'] / 2 < SIZE['height'] and 0 <= i['x'] + i['w'] / 2 < SIZE['width']]
        return min(c, key=lambda i: i['w'] * i['h']) if c else None
    def hit(label):
        i = find(label)
        if not i: return False
        pg.mouse.click(i['x'] + i['w'] / 2, i['y'] + i['h'] / 2); return True
    def wheel(d): pg.mouse.move(SIZE['width'] / 2, SIZE['height'] * .55); pg.mouse.wheel(0, d); pg.wait_for_timeout(350)
    def goto_item(label, scroll):
        for _ in range(scroll): wheel(SIZE['height'] * .6)
        for _ in range(3):
            if hit(label): return True
            wheel(SIZE['height'] * .3)
        return False
    def replay(path):
        boot()
        for lab, sc in path:
            if not goto_item(lab, sc): return False
            settle()
        return True
    def survey():
        found, seen, texts = [], set(), []
        for sc in range(0, 14):
            its = items(); 
            for i in its:
                if i['label']: texts.append(i['label'])
                if not i['tap'] or not (0 <= i['y'] + i['h'] / 2 < SIZE['height'] and 0 <= i['x'] + i['w'] / 2 < SIZE['width']): continue
                if i['w'] > SIZE['width'] * .97 and i['h'] > SIZE['height'] * .9: continue
                if not i['label']: note('no-label', f"{i['role']} at {round(i['x'])},{round(i['y'])} size {round(i['w'])}x{round(i['h'])}"); continue
                if i['label'] in seen: continue
                seen.add(i['label']); found.append((i['label'], sc, i['dis']))
                if i['role'] not in ('input', 'textarea') and (i['w'] < 24 or i['h'] < 24): note('tiny', f"{i['label']} {round(i['w'])}x{round(i['h'])}")
            s = sig(its); wheel(SIZE['height'] * .6); pg.wait_for_timeout(150)
            if sig() == s: break
        return found, texts
    # sign in once
    if MODE != 'guest':
        pg.goto(URL)
        for _ in range(80):
            pg.wait_for_timeout(500)
            if pg.evaluate("!!document.querySelector('flt-semantics-placeholder')"): break
        pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()"); pg.wait_for_timeout(5000)
        for i in range(3):
            if pg.locator('input').count() >= 2: break
            print('LOGIN-SEE', [x['label'] for x in items() if x['label']][:40]); hit('I have an account') or hit('Sign in'); pg.wait_for_timeout(1500)
        f = [i for i in items() if i['role'] in ('input', 'textarea')]
        for i, v in zip(f[-2:], ('qa_anu', 'Testing-only-1234')):
            pg.mouse.click(i['x'] + i['w'] / 2, i['y'] + i['h'] / 2); pg.wait_for_timeout(500); pg.keyboard.type(v); pg.wait_for_timeout(300)
        pg.keyboard.press('Enter'); pg.wait_for_timeout(1500)
        if pg.locator('input').count() >= 2: hit('Sign in'); pg.wait_for_timeout(2500)
        print('AFTER-LOGIN', [x['label'] for x in items() if x['label']][:30], flush=True)
    if '--dump' in sys.argv:
        for h in pg.evaluate("[...(document.querySelector('flt-semantics-host')||document).querySelectorAll('*')].slice(0,140).map(e=>{const c=e.cloneNode(false);const r=e.getBoundingClientRect();return c.outerHTML.replace(/style=\"[^\"]*\"/,'').slice(0,170)+' :: '+(e.childElementCount?'':e.textContent.slice(0,40))+' @'+[r.x,r.y,r.width,r.height].map(Math.round)})"): print('DUMP', h.replace('\n', ' '))
        b.close(); sys.exit()
    queue = collections.deque([()]); known = set()
    while queue and time.time() - T0 < BUDGET:
        path = queue.popleft(); trail[:] = [l for l, _ in path] or ['home']
        if not replay(path): stats['unreachable'] += 1; continue
        base = settle(); found, texts = survey(); key = zlib.crc32(json.dumps(sorted(set(texts))[:25]).encode())
        if key in known: continue
        known.add(key); screens[' > '.join(trail)] = len(found)
        if re.search(r'did not load|could not|went wrong|try again', ' '.join(texts), re.I): note('says-error', next(t for t in texts if re.search(r'did not load|could not|went wrong|try again', t, re.I)))
        if not path: found = [f for f in found if zlib.crc32(f[0].encode()) % SHARDS == SHARD]
        print('SCREEN', len(found), ' > '.join(trail), flush=True)
        replay(path)
        for label, sc, dis in found:
            if time.time() - T0 > BUDGET: break
            if SKIP.search(label): stats['skipped'] += 1; continue
            if dis: stats['disabled'] += 1; continue
            trail[:] = [l for l, _ in path] + [label]; nlinks = len(links)
            net = []; h = lambda r: net.append(r.url); pg.on('request', h)
            if sc: 
                for _ in range(sc): wheel(SIZE['height'] * .6)
            pre = sig()
            ok = hit(label) or goto_item(label, 0)
            if not ok: stats['missed'] += 1; pg.remove_listener('request', h); replay(path); continue
            post = settle(3.5); stats['pressed'] += 1; pg.remove_listener('request', h)
            if post == pre and len(links) == nlinks and not net: note('no-effect', label)
            if post != pre and len(path) < 4:
                t = [i['label'] for i in items() if i['label']]
                k2 = zlib.crc32(json.dumps(sorted(set(t))[:25]).encode())
                if k2 not in known: queue.append(path + ((label, sc),))
            if post != pre or sc:
                try: pg.go_back(timeout=3000)
                except Exception: pass
                pg.wait_for_timeout(500)
                if sig() != base: 
                    if not replay(path): break
    print('LEFT', len(queue)); print('STATS', dict(stats), 'screens', len(screens))
    for u, w in links.items(): print('LINK', u, '|', w)
    b.close()
