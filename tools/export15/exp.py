# Exporte le monde de la version 1.5 (navigateur sans écran) : géométrie fixe, villes, maisons, PNJ, quêtes, relief.
from playwright.sync_api import sync_playwright
import sys, json, time, base64, os
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
PRE = r"""(()=>{window.__D=[];const _up=upload;upload=function(g){let c=null;try{if(g&&g.d&&g.d.length)c=Float32Array.from(g.d)}catch(e){}const m=_up(g);if(m&&c)m.__d=c;return m};return typeof upload})()"""
with sync_playwright() as p:
    b = p.chromium.launch(args=["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"])
    pg = b.new_page(viewport={"width": 960, "height": 540}); errs = []
    pg.on("pageerror", lambda e: errs.append("PE:" + str(e)[:300]))
    pg.route("**/js/config-compte.js", lambda r: r.fulfill(body='window.DRK_SUPA={url:"",key:"",site:""};', content_type="application/javascript"))
    pg.goto("http://127.0.0.1:9098/?m=1"); pg.wait_for_selector("#bNew"); pg.wait_for_timeout(800)
    print("pre", pg.evaluate(PRE))
    pg.click("#bNew"); pg.wait_for_timeout(1500)
    pg.evaluate("try{closeSty(false)}catch(e){};0"); pg.wait_for_timeout(8000)
    for name in sys.argv[2:]:
        js = open(name).read()
        t = time.time()
        r = pg.evaluate(js)
        out = os.path.join(OUT, os.path.basename(name).replace(".js", ".json"))
        open(out, "w").write(r if isinstance(r, str) else json.dumps(r))
        print(name, "->", out, len(r) if isinstance(r, str) else "", round(time.time() - t, 1), "s")
    print("\n".join(errs[:10])); b.close()
