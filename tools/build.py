#!/usr/bin/env python3
"""Baut die statische GitHub-Pages-Demo aus den Design-Vorlagen in design/ nach docs/."""
import re, pathlib, html, json

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / 'design', ROOT / 'docs'

PAGES = {  # Ausgabedatei: (Titel, Komponente hell, Komponente dunkel oder None = Prop "dark")
    'index.html':       ('Speer-Yachts · Die modernsten Yachten im selben Maßstab', 'S1-Massstab-Logo', 'S1-Massstab-Logo-Dark'),
    'katalog.html':     ('Katalog · Speer-Yachts', 'W-Katalog', None),
    'yacht.html':       ('Breakthrough · Speer-Yachts', 'W-Yacht', None),
    'werft.html':       ('Feadship · Speer-Yachts', 'W-Werft', None),
    'vergleich.html':   ('Vergleich · Speer-Yachts', 'W-Vergleich', None),
    'methode.html':     ('Methode · Speer-Yachts', 'W-Methode', None),
    'kontakt.html':     ('Kontakt · Speer-Yachts', 'W-Kontakt', None),
    'impressum.html':   ('Impressum · Speer-Yachts', 'W-Impressum', None),
    'datenschutz.html': ('Datenschutz · Speer-Yachts', 'W-Datenschutz', None),
}
LINKS = {'S1-Massstab-Logo': 'index.html', 'S1-Massstab-Logo-Dark': 'index.html'}
for out, (_, comp, _d) in PAGES.items():
    LINKS[comp] = out
BLOBS = {
    '/_blob/55d4ad09fc8b00d08dbbaa82bdea6024': 'assets/speer-logo-metall-600.png',
    '/_blob/4029466ce92bab1d0891e68b23da1ff0': 'assets/speer-logo-metall.png',
}

def load(name):
    s = (SRC / f'{name}.dc.html').read_text()
    body = re.search(r'<x-dc>(.*)</x-dc>', s, re.S).group(1)
    helmet = re.search(r'<helmet>(.*?)</helmet>', body, re.S)
    styles = re.findall(r'<style>(.*?)</style>', helmet.group(1), re.S) if helmet else []
    tpl = re.sub(r'<helmet>.*?</helmet>', '', body, flags=re.S)
    tpl = re.sub(r'<sc-for\s+list="([^"]+)"\s+as="([^"]+)"[^>]*>', r'<template data-for="\1" data-as="\2">', tpl)
    tpl = re.sub(r'<sc-if\s+value="([^"]+)"[^>]*>', r'<template data-if="\1">', tpl)
    tpl = tpl.replace('</sc-for>', '</template>').replace('</sc-if>', '</template>')
    tpl = re.sub(r'([\w-]+)\.dc\.html', lambda m: LINKS.get(m.group(1), m.group(0)), tpl)
    for k, v in BLOBS.items():
        tpl = tpl.replace(k, v)
    script = re.search(r'<script type="text/x-dc"[^>]*>(.*?)</script>', s, re.S).group(1)
    deps = re.findall(r'<dc-import\s+name="([^"]+)"', tpl)
    return tpl.strip(), script, styles, deps

PAGE_CSS = '''
html,body{margin:0;background:var(--page-bg,#F4F2ED)}
body.dark{--page-bg:#121417}
.stage{overflow-x:auto}
.stage.fixed>#app{width:1280px;margin:0 auto}
#theme{position:fixed;right:16px;bottom:16px;z-index:50;min-height:44px;padding:0 16px;font:600 14px Archivo,system-ui,sans-serif;
  border:1px solid currentColor;background:#F4F2ED;color:#1B1E22;cursor:pointer}
body.dark #theme{background:#121417;color:#ECEAE4}
.demo-note{font:13px Archivo,system-ui,sans-serif;text-align:center;padding:8px 16px;background:#1B1E22;color:#F4F2ED}
.demo-note a{color:#F4F2ED}
'''

def build():
    rt = (ROOT / 'tools/runtime.js').read_text()
    (OUT / 'runtime.js').write_text(rt)
    for out, (title, light, dark) in PAGES.items():
        need, order = [light] + ([dark] if dark else []), []
        while need:
            n = need.pop(0)
            if n in order: continue
            order.append(n)
            need += load(n)[3]
        tpls, scripts, css = [], [], set()
        for n in order:
            tpl, script, styles, _ = load(n)
            tpls.append(f'<template id="tpl-{n}">\n{tpl}\n</template>')
            scripts.append(f'DC.define({n!r}, function () {{\n{script}\nreturn Component;\n}});')
            pre = 'body.dark ' if n == dark else ('body:not(.dark) ' if dark and n == light else '')
            css.update(re.sub(r'(^|\})\s*(a(?::hover)?)\{', lambda m: m.group(1) + pre + m.group(2) + '{', s.strip(), flags=re.M) for s in styles)
        fixed = ' fixed' if out == 'index.html' else ''
        boot = f'''
const LIGHT = {json.dumps(light)}, DARK = {json.dumps(dark)};
function apply(isDark) {{
  document.body.classList.toggle('dark', isDark);
  document.getElementById('theme').textContent = isDark ? 'Helle Version' : 'Dunkle Version';
  if (DARK) DC.reset(isDark ? DARK : LIGHT, {{}}); else DC.reset(LIGHT, {{ dark: isDark }});
}}
let isDark = localStorage.getItem('speer-dark') === '1';
document.getElementById('theme').addEventListener('click', () => {{ isDark = !isDark; localStorage.setItem('speer-dark', isDark ? '1' : '0'); apply(isDark); }});
apply(isDark);
'''
        doc = f'''<!doctype html>
<html lang="de">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(title)}</title>
<link rel="icon" href="assets/speer-logo-metall-600.png">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@62..125,400..800&display=swap" rel="stylesheet">
<style>{PAGE_CSS}{chr(10).join(sorted(css))}</style>
</head>
<body>
<div class="demo-note">Design-Demo · Inhalte und Rechtstexte sind Platzhalter</div>
<div class="stage{fixed}"><div id="app"></div></div>
<button type="button" id="theme">Dunkle Version</button>
{chr(10).join(tpls)}
<script src="runtime.js"></script>
<script>
{chr(10).join(scripts)}
{boot}
</script>
</body>
</html>
'''
        (OUT / out).write_text(doc)
        print(out, len(doc))

if __name__ == '__main__':
    build()
