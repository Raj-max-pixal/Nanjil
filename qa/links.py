"""Opens every web address written in the app once and lists the ones that do not answer."""
import concurrent.futures as cf, glob, re, ssl, sys, time, urllib.error, urllib.parse, urllib.request
found = {}
for f in glob.glob('mobile/lib/**/*.dart', recursive=True) + glob.glob('backend/app/*.py'):
    s = open(f, encoding='utf8').read()
    for m in re.finditer(r'''https?://[^\s'"\\)<>]+''', s):
        u = m[0].rstrip('.,;')
        if '$' in u or '{' in u or '…' in u or '127.0.0.1' in u or '10.0.2.2' in u or u.endswith(('=', '//')): continue
        found.setdefault(u, f)
for m in re.finditer(r"Photo\('([^']+)', (\d+)", open('mobile/lib/photo_data.dart', encoding='utf8').read()):
    n = m[1].split('/')[-1]
    if int(m[2]) > 960 and '/' in m[1]: found.setdefault(f'https://thumb.wikimedia.org/wikipedia/commons/thumb/{m[1]}/960px-{n}', 'photo_data')
def one(u):
    host = urllib.parse.urlparse(u).netloc
    for k in range(3):
        try:
            r = urllib.request.Request(u, headers={'User-Agent': 'NaanjilLinkCheck/1.0 (https://github.com/Raj-max-pixal/Nanjil)', 'Accept': '*/*'})
            with urllib.request.urlopen(r, timeout=25) as x: return u, x.status, x.geturl()
        except urllib.error.HTTPError as e:
            if e.code == 429 and k < 2: time.sleep(8 * (k + 1)); continue
            return u, e.code, ''
        except Exception as e:
            if k < 1: time.sleep(2); continue
            return u, 0, f'{type(e).__name__} {str(e)[:90]}'
with cf.ThreadPoolExecutor(4) as ex:
    rows = list(ex.map(one, found))
print('TOTAL', len(rows), 'OK', sum(200 <= r[1] < 400 for r in rows))
for u, c, x in rows:
    if not 200 <= c < 400: print('BAD', c, u, '|', x, '|', found[u])
    elif urllib.parse.urlparse(u).netloc.replace('www.', '') != urllib.parse.urlparse(x).netloc.replace('www.', ''): print('MOVED', u, '->', x[:120])
