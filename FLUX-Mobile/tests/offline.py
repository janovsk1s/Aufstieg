"""Verify installed files over a temporary loopback-only origin, then take it down.
No screen is served to users. Only the files packed in the web ZIP are readable.
"""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
from pathlib import Path
import threading
import mimetypes
import zipfile

from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parents[1]
dist = Path(os.environ.get("FLUX_BUILD", root / "build"))
with zipfile.ZipFile(dist / "FLUX-Mobile-2.7.0-Web.zip") as z:
    files = {f:z.read(f) for f in z.namelist()}

class OfflineFixture(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.partition("?")[0]
        if not path.startswith("/app/") or path[5:] not in files:
            self.send_error(404)
            return
        f = path[5:]
        typ = mimetypes.guess_type(f)[0] or "application/octet-stream"
        if f.endswith(".js"):
            typ = "text/javascript"
        if f.endswith(".webmanifest"):
            typ = "application/manifest+json"
        self.send_response(200)
        self.send_header("Content-Type", typ)
        self.send_header("Content-Length", str(len(files[f])))
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(files[f])
    def log_message(self, *args):
        pass


def check(pw, engine):
    server = ThreadingHTTPServer(("127.0.0.1",0), OfflineFixture)
    host = "http://127.0.0.1:%s/app/" % server.server_port
    th = threading.Thread(target=server.serve_forever,daemon=True)
    th.start()
    br = getattr(pw, engine).launch(headless=True)
    ctx = br.new_context(viewport={"width":390,"height":844},is_mobile=True,has_touch=True,locale="en-GB")
    page = ctx.new_page()
    errors,external = [],[]
    page.on("pageerror",lambda e: errors.append(str(e)))
    page.on("request",lambda r: external.append(r.url) if not r.url.startswith(host) else None)
    page.set_default_timeout(12000)
    try:
        page.goto(host+'index.html')
        assert page.evaluate("window.isSecureContext && !!navigator.serviceWorker")
        page.wait_for_function("() => !!navigator.serviceWorker.controller")
        number = page.evaluate("""async() => {
            const names=await caches.keys();
            const cached=await caches.open(names[0]);
            return (await cached.keys()).length;
        }""")
        assert number==len(files)-1,number
        page.locator('nav [data-do="tab:academy"]').tap()
        page.fill('#search','slope')
        page.press('#search','Enter')
        page.locator('[data-do=pin]').tap()
    finally:
        server.shutdown()
        server.server_close()
        th.join()
    # No HTTP listener remains. A second page can only start from the offline worker.
    ctx.set_offline(True)
    page.goto(host+'index.html?break=1')
    page.locator('[data-do=resume]').tap()
    assert page.locator('article h1').inner_text()=='Lines and their slope'
    page.locator('[data-do="step:1"]').tap()
    assert page.locator('#formula').inner_text().endswith('= −1')
    page.locator('[data-do=back]').tap()
    page.goto(host)
    page.locator('[data-do="quiz:mix"]').tap()
    page.locator('[data-do="skipCard"]').tap()
    page.reload()
    page.locator('[data-do="continueQuiz"]').tap()
    assert page.locator('#response').count()==1
    assert errors==[] and external==[],(errors,external)
    print(engine,number,'cached resources, cold navigation, saved lesson, graph and interrupted mixed session offline')
    br.close()


if __name__=="__main__":
    with sync_playwright() as pw:
        for engine in ["chromium","webkit"]:
            check(pw,engine)
