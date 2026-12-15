"""Render the existing FLUX vector mark at native launcher sizes."""
from pathlib import Path
from playwright.sync_api import sync_playwright

root = Path(__file__).resolve().parent
web = root / 'www'
with sync_playwright() as pw:
    browser = pw.chromium.launch(headless=True)
    page = browser.new_page(viewport={"width":512,"height":512})
    source = (web/'flux.svg').read_text('utf-8')
    for name,size,margin,corner in [
        ("apple-touch-icon.png",180,20,False),("icon-192.png",192,19,True),
        ("icon-512.png",512,50,True),("icon-maskable.png",512,96,False)]:
        bg = 'transparent' if corner else '#101321'
        page.set_content(f'<body style="margin:0;background:{bg}"><style>svg{{display:block;width:{size}px;height:{size}px}}path{{transform:translate(5px,-1px) scale({(size-2*margin)/size});transform-origin:64px 64px}}</style>'+source)
        page.screenshot(path=str(web/name),clip={"x":0,"y":0,"width":size,"height":size},omit_background=corner)
    browser.close()
