"""Produce a local installable site and a single offline HTML portable edition."""
from base64 import b64encode
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import zipfile

from prepare import ROOT, WEB, main as prepare_lessons

OUT = Path(os.environ.get("FLUX_BUILD", ROOT / "build")).resolve()
NAME = "FLUX-Mobile-2.7.0"
REQUIRED = {
    "app.js", "handoff.js", "app.webmanifest", "apple-touch-icon.png", "Barlow-Bold.ttf", "Barlow-Medium.ttf",
    "barlow-OFL.txt", "BarlowCondensed-BlackItalic.ttf", "BarlowCondensed-Bold.ttf",
    "barlowcondensed-OFL.txt", "flux.svg", "icon-192.png", "icon-512.png", "icon-maskable.png",
    "index.html", "lessons.js", "phone.css", "rush.js", "sessions.css", "storage.js", "study.js",
    "visual.js", "winter.png"
}


def plain(name):
    return (WEB / name).read_text("utf-8")


def as_uri(name):
    mime = {".ttf": "font/ttf", ".svg": "image/svg+xml", ".png": "image/png"}[Path(name).suffix]
    return "data:" + mime + ";base64," + b64encode((WEB / name).read_bytes()).decode()


def inline(html):
    hashes = []

    def stylesheet(match):
        css = re.sub(r"url\(([\w.-]+)\)", lambda m:"url("+as_uri(m[1])+")", plain(match[1]))
        return "<style>"+css+"</style>"

    def script(match):
        code = plain(match[1]).replace('"flux.svg"', '"'+as_uri("flux.svg")+'"')
        if match[1] == "app.js":
            code = code.replace("if(!native&&'serviceWorker' in navigator", "if(false&&'serviceWorker' in navigator")
        code = code.replace("</script", r"<\/script")
        hashes.append("'sha256-"+b64encode(sha256(code.encode()).digest()).decode()+"'")
        return "<script>"+code+"</script>"

    html = re.sub(r'<link rel="(manifest|apple-touch-icon)"[^>]+>', "", html)
    html = re.sub(r'<link rel="stylesheet" href="([\w.-]+)">', stylesheet, html)
    html = re.sub(r'<script src="([\w.-]+)"></script>', script, html)
    html = html.replace("script-src 'self'", "script-src "+" ".join(hashes))
    html = html.replace("connect-src 'self'", "connect-src 'none'").replace("font-src 'self'", "font-src data:")
    html = html.replace('"flux.svg"', '"'+as_uri("flux.svg")+'"')
    licenses = "\n\n".join(plain(k) for k in ["barlow-OFL.txt","barlowcondensed-OFL.txt"])
    html = html.replace("</body>", "\n<!--\n"+licenses.replace("--","—")+"\n-->\n</body>")
    assert "<script src=" not in html and "url(winter.png)" not in html
    return html


def build():
    prepare_lessons()
    OUT.mkdir(exist_ok=True, parents=True)
    names = {p.name for p in WEB.iterdir()} - {"sw.js"}
    assert REQUIRED == names, names ^ REQUIRED
    digest = sha256()
    for name in sorted(names):
        digest.update(name.encode())
        digest.update((WEB/name).read_bytes())
    worker = (ROOT / "worker.js").read_text("utf-8")
    digest.update(worker.encode())
    build_id = digest.hexdigest()[:20]
    worker = worker.replace("__FILES__",json.dumps(sorted(names))).replace("__HASH__",build_id)
    (WEB / "sw.js").write_text(worker,"utf-8",newline="\n")
    package = OUT / (NAME + "-Web.zip")
    with zipfile.ZipFile(package, "w", zipfile.ZIP_DEFLATED, compresslevel=8) as z:
        for name in sorted(names | {"sw.js"}):
            z.write(WEB/name, name)
    portable = OUT/(NAME+".html")
    portable.write_text(inline(plain("index.html")), "utf-8", newline="\n")
    print("Web cache", build_id, len(names), "local resources.")
    for path in [package, portable]:
        print(path.name, path.stat().st_size, "bytes")


if __name__ == "__main__":
    build()
