"""Takes the README's screenshots and GIFs from the real app, running on a private test server."""
import json, os, pathlib, shutil, subprocess, time, traceback, urllib.request
from playwright.sync_api import sync_playwright
OUT = pathlib.Path('docs/media'); OUT.mkdir(parents=True, exist_ok=True)
WEB, API = 'http://127.0.0.1:8098', 'http://127.0.0.1:8099/api/v1'
JS = '''() => [...document.querySelectorAll('flt-semantics,input')].map(e=>{const r=e.getBoundingClientRect();
 return {tag:e.tagName.toLowerCase(),tap:e.hasAttribute('flt-tappable')||['button','tab'].includes(e.getAttribute('role')),label:(e.getAttribute('aria-label')||e.innerText||'').trim().replace(/\\s+/g,' ').slice(0,90),x:r.x+r.width/2,y:r.y+r.height/2,a:r.width*r.height}})'''
def gif(name, frames, fps, width, colors=128):
    d = frames[0].parent
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-framerate', str(fps), '-i', str(d / '%04d.png'), '-vf',
        f'scale={width}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors={colors}:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle', str(OUT / f'{name}.gif')], check=True)
    print('GIF', name, len(frames), 'frames', round((OUT / f'{name}.gif').stat().st_size / 1e6, 2), 'MB', flush=True)
class Reel:
    def __init__(s, pg, name): s.pg, s.d, s.n = pg, pathlib.Path('/tmp/reel') / name, 0; shutil.rmtree(s.d, ignore_errors=True); s.d.mkdir(parents=True)
    def snap(s, hold=1):
        f = s.d / f'{s.n:04d}.png'; s.pg.screenshot(path=str(f), timeout=120000); s.n += 1
        for _ in range(hold - 1): shutil.copy(f, s.d / f'{s.n:04d}.png'); s.n += 1
    @property
    def frames(s): return sorted(s.d.glob('*.png'))
def jpg(pg, name, **k): pg.screenshot(path=str(OUT / f'{name}.jpg'), type='jpeg', quality=86, timeout=120000, **k); print('JPG', name, flush=True)
def part(name):
    def deco(f):
        if os.environ.get('PARTS') and name not in os.environ['PARTS'].split(','): return
        try: t = time.time(); f(); print('PART', name, round(time.time() - t), 's', flush=True)
        except Exception: print('FAILED', name); traceback.print_exc()
    return deco
urllib.request.urlopen(urllib.request.Request(API + '/auth/register', data=json.dumps(dict(username='visitor', full_name='Visitor', password='Testing-only-1234', locality='Nagercoil')).encode(), headers={'Content-Type': 'application/json'}))
with sync_playwright() as p:
    b = p.chromium.launch(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'])
    def app(w, h, scale=2):
        ctx = b.new_context(viewport={'width': w, 'height': h}, device_scale_factor=scale, service_workers='block'); pg = ctx.new_page()
        pg.goto(WEB + '/?x=code')
        for _ in range(100):
            pg.wait_for_timeout(500)
            if pg.evaluate("!!document.querySelector('flt-semantics-placeholder')"): break
        pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()"); pg.wait_for_timeout(5000)
        def items(): return pg.evaluate(JS)
        def tap(label, whole=True):
            c = [i for i in items() if i['tap'] and (i['label'] == label if whole else label in i['label']) and 0 < i['y'] < h and 0 < i['x'] < w]
            if not c: print('NOT SEEN', label, [i['label'] for i in items() if i['tap']][:30], flush=True); return False
            i = min(c, key=lambda i: i['a']); pg.mouse.click(i['x'], i['y']); pg.wait_for_timeout(2500); return True
        pg.items, pg.tap = items, tap
        for _ in range(3):
            if pg.locator('input').count() >= 2: break
            tap('I have an account') or tap('Sign in')
        f = [i for i in items() if i['tag'] == 'input']
        for i, v in zip(f[-2:], ('visitor', 'Testing-only-1234')):
            pg.mouse.click(i['x'], i['y']); pg.wait_for_timeout(500); pg.keyboard.type(v)
        pg.keyboard.press('Enter'); pg.wait_for_timeout(6000)
        return pg
    def scroll(pg, dy, w, h): pg.mouse.move(w / 2, h * .6); pg.mouse.wheel(0, dy)

    @part('phone')
    def _():
        W, H = 390, 844; pg = app(W, H); pg.wait_for_timeout(8000)
        for i in range(40): scroll(pg, 300, W, H); pg.wait_for_timeout(700)   # load every part first
        for i in range(60): scroll(pg, -400, W, H); pg.wait_for_timeout(60)
        pg.wait_for_timeout(2500); r = Reel(pg, 'home'); r.snap(8)
        for i in range(96): scroll(pg, 300, W, H); pg.wait_for_timeout(140); r.snap()
        gif('home', r.frames, 9, 280, 80)
        for i in range(60): scroll(pg, -400, W, H); pg.wait_for_timeout(60)
        for tab in ('Map', 'Profile'):
            if pg.tap(tab, False):
                pg.wait_for_timeout(5000)
                if tab == 'Map': jpg(pg, 'map')
        r = Reel(pg, 'themes')
        if pg.tap('Themes', False):
            pg.wait_for_timeout(1000); r.snap(6)
            for name in ('GitHub dark', 'Navy, cream', 'Deep teal', 'Blush', 'Pistachio', 'Glacier', 'Cream', 'Midnight', 'Classic'):
                if pg.tap(name, False): r.snap(8)
                elif pg.tap('Themes', False) and pg.tap(name, False): r.snap(8)
            if r.n: gif('themes', r.frames, 8, 300, 128)
        pg.context.close()

    @part('screens')
    def _():
        W, H = 390, 844
        pg = app(W, H)
        for label, name, deeper in (('Schools & colleges', 'schools', 'Colleges'), ('Events', 'events', ''), ('Food & shops', 'shops', ''), ('Government services', 'gov', ''), ('Hospitals', 'hospitals', ''), ('Travel & stay', 'travel', 'Open the matrix')):
            pg.goto(WEB + '/?x=code')
            for _ in range(60):
                pg.wait_for_timeout(500)
                if pg.evaluate("!!document.querySelector('flt-semantics-placeholder')"): break
            pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()"); pg.wait_for_timeout(4000)
            for _ in range(8):
                if any(i['tap'] and i['label'] == label and 90 < i['y'] < H - 210 for i in pg.items()): break
                scroll(pg, 180, W, H); pg.wait_for_timeout(1500)
            if pg.tap(label):
                pg.wait_for_timeout(2500)
                if deeper: pg.tap(deeper, False)
                pg.wait_for_timeout(5000); jpg(pg, name)
        pg.context.close()

    @part('desktop')
    def _():
        pg = app(1280, 800, 1.5); pg.wait_for_timeout(8000); jpg(pg, 'desktop'); pg.context.close()

    def open_home(pg):
        pg.goto(WEB + '/?x=code')
        for _ in range(60):
            pg.wait_for_timeout(500)
            if pg.evaluate("!!document.querySelector('flt-semantics-placeholder')"): break
        pg.evaluate("document.querySelector('flt-semantics-placeholder')?.click()"); pg.wait_for_timeout(4000)
    def find(pg, label, W, H):
        for _ in range(45):
            if any(i['tap'] and label in i['label'] and 90 < i['y'] < H - 210 for i in pg.items()): break
            scroll(pg, 260, W, H); pg.wait_for_timeout(900)
        return pg.tap(label, False)

    @part('new')
    def _():
        W, H = 390, 844; pg = app(W, H)
        for label, name in (('Ask Kumari', 'ask'), ('Dam water levels', 'dams'), ('Farm, sea and volunteering', 'farm'), ('Resume and careers', 'resume')):
            try:
                open_home(pg)
                if pg.tap('Hub', False) and find(pg, label, W, H):
                    pg.wait_for_timeout(5000)
                    if name == 'ask':
                        pg.tap('bus', False); pg.wait_for_timeout(3000)
                    jpg(pg, name)
            except Exception: print('FAILED', name); traceback.print_exc()
        open_home(pg)
        if pg.tap('Profile', False):
            pg.wait_for_timeout(3000)
            if find(pg, 'Tour mode', W, H): pg.wait_for_timeout(5000); jpg(pg, 'tour')
        open_home(pg)
        if find(pg, 'Events', W, H) or pg.tap('See all events', False):
            pg.wait_for_timeout(2000)
            if pg.tap('Switch to Tamil', False): pg.wait_for_timeout(4000); jpg(pg, 'tamil'); pg.tap('Switch to English', False)
        pg.context.close()

    @part('video')
    def _():
        # A short tour made from the screenshots above: each one slides into the next.
        names = [n for n in ('tamil', 'events', 'shops', 'map', 'ask', 'dams', 'tour', 'gov', 'schools', 'farm', 'resume') if (OUT / f'{n}.jpg').exists()]
        hold, fade = 2.2, .5
        cmd = ['ffmpeg', '-y', '-loglevel', 'error']
        for n in names: cmd += ['-loop', '1', '-t', str(hold + fade), '-i', str(OUT / f'{n}.jpg')]
        graph = ';'.join(f'[{i}:v]scale=390:844:force_original_aspect_ratio=increase,crop=390:844,fps=25,setsar=1,format=yuv420p[s{i}]' for i in range(len(names)))
        last = 's0'
        for i in range(1, len(names)):
            graph += f';[{last}][s{i}]xfade=transition=slideleft:duration={fade}:offset={round(i * hold, 2)}[x{i}]'; last = f'x{i}'
        subprocess.run(cmd + ['-filter_complex', graph, '-map', f'[{last}]', '-c:v', 'libx264', '-crf', '24', '-movflags', '+faststart', str(OUT / 'tour.mp4')], check=True)
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(OUT / 'tour.mp4'), '-vf', 'fps=10,scale=280:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle', str(OUT / 'tour.gif')], check=True)
        print('VIDEO', len(names), 'screens', flush=True)

    def world(w, h): return b.new_context(viewport={'width': w, 'height': h}, service_workers='block').new_page()
    @part('statue')
    def _():
        pg = world(720, 405); pg.goto(WEB + '/statue/index.html'); pg.wait_for_timeout(9000)
        pg.evaluate("""async()=>{const m=await import('./scene.js');const n=document.createElement('canvas');n.style.cssText='position:fixed;inset:0;z-index:9999;width:100vw;height:100vh';document.body.append(n);window.s=m.start(n,{quality:'fast',spin:false,view:'aerial',time:'sunrise'})}"""); pg.wait_for_timeout(5000)
        r = Reel(pg, 'statue')
        for view, tm in (('aerial', 'sunrise'), ('statue', 'sunrise'), ('rocks', 'day'), ('beach', 'sunset')):
            pg.evaluate(f"window.s.setTime('{tm}');window.s.goTo('{view}')")
            for i in range(18): pg.wait_for_timeout(110); r.snap()
        gif('statue', r.frames, 9, 600, 128); pg.context.close()
    @part('walk')
    def _():
        pg = world(720, 405); pg.goto(WEB + '/walk/index.html')
        for _ in range(120):
            pg.wait_for_timeout(1000)
            if pg.evaluate("!document.getElementById('hud').hidden"): break
        pg.wait_for_timeout(6000); pg.add_style_tag(content='#note,#prompt,#quests,#invite,#toast{display:none!important}'); r = Reel(pg, 'walk')
        pg.mouse.move(360, 150); pg.mouse.down(); pg.mouse.move(360, 235, steps=3); x = 360   # look down a little, then all the way round
        for i in range(50):
            x += 21; pg.mouse.move(x, 235); pg.wait_for_timeout(120); r.snap()
        pg.mouse.up(); gif('walk', r.frames, 9, 600, 128); pg.context.close()
    @part('pixel')
    def _():
        pg = world(720, 405); pg.goto(WEB + '/pixel/index.html', timeout=90000, wait_until='domcontentloaded'); pg.wait_for_timeout(15000); r = Reel(pg, 'pixel'); r.snap(5)
        for i in range(5):
            pg.click('#turnr')
            for _ in range(8): pg.wait_for_timeout(120); r.snap()
        gif('pixel', r.frames, 9, 600, 64); pg.context.close()
    b.close()
