"""Headless tests on the release code. Use fresh browser profiles for every run."""
from datetime import datetime, timedelta, timezone
import json
import os
from pathlib import Path
import re

from playwright.sync_api import sync_playwright

TESTS = Path(__file__).resolve().parent
ROOT = TESTS.parent
OUT = Path(os.environ.get("FLUX_BUILD", ROOT / "build"))
APP = "FLUX-Mobile-2.7.0"
SITE = (ROOT / "www/index.html").as_uri()
PORTABLE = (OUT / (APP+".html")).resolve().as_uri()
READ = "()=>Store.safe(localStorage.getItem('flux.mobile.study.1'))"


def hit(page, action):
    page.locator('[data-do="'+action+'"]').first.tap()


def load(br, width, height, lang, url):
    page=br.new_page(viewport={"width":width,"height":height}, has_touch=True, is_mobile=True, locale=lang)
    page.set_default_timeout(6000)
    errors=[]
    page.on("pageerror", lambda e:errors.append(str(e)))
    page.on("console", lambda m:errors.append(m.text[:256]) if m.type=="error" else None)
    page.on("request", lambda r:errors.append(r.url[:100]) if r.url.startswith("http") else None)
    page.goto(url)
    page.evaluate("document.fonts.ready")
    return page,errors


def arithmetic(page):
    # Re-evaluate the generated expressions independently using a strict grammar.
    # Percentages are fractions of 100. Product/division have precedence.
    rows=page.evaluate("""() => {
      const out=[];
      for(let level=0;level<6;level++)for(let n=0;n<1000;n++){
        const r=Rush.generate(level);
        out.push([r.expr,r.v]);
      }
      return out;
    }""")
    def term(s):
        if s.endswith("%"):
            return float(s[:-1].replace("½",".5"))/100
        return float(s)

    for expr,answer in rows:
        tok=expr.split()
        assert len(tok) in (3,5) and re.fullmatch(r"[0-9 ×÷−+%½]+",expr)
        def apply(a,op,b):
            return {"+":lambda:a+b, "−":lambda:a-b, "×":lambda:a*b, "÷":lambda:a/b}[op]()
        right=term(tok[2])
        if len(tok)==5:
            right=apply(right,tok[3],term(tok[4]))
        expected=apply(term(tok[0]),tok[1],right)
        assert abs(expected-answer)<1e-8, (expr,answer,expected)
    return len(rows)


def attempt(page,k,text):
    if k=="search":
        page.fill("#search",text)
        page.press("#search","Enter")
    else:
        page.fill("#answer",text)
        hit(page,k)


def simulate(page):
    hit(page,"tab:academy")
    attempt(page,"search","slope")
    hit(page,"pin")
    hit(page,"path")
    hit(page,"lesson:18")
    hit(page,"back")
    hit(page,"step:1")
    assert page.inner_text("#formula").endswith("= −1")
    for _ in range(3):hit(page,"shift:1")
    assert page.inner_text("#formula").endswith("= 0")
    hit(page,"step:2")
    for _ in range(3):hit(page,"reveal")
    hit(page,"step:3")
    attempt(page,"grade","−2")
    hit(page,"step:4")
    page.fill("#answer","1")
    page.reload()
    hit(page,"resume")
    assert page.input_value("#answer")=="1"
    attempt(page,"grade","11")
    hit(page,"step:5")
    page.fill("#notes","Keep ā, & ß. <b>literal</b>")
    hit(page,"one:p19")
    attempt(page,"submitCard","-3")
    hit(page,"showChange")
    page.fill("#changed","55 - 3t")
    page.fill("#changeValue","5")
    page.reload()
    hit(page,"continueQuiz")
    assert page.input_value("#changed")=="55 - 3t" and page.input_value("#changeValue")=="5"
    assert not page.locator("#changeResult").count()
    page.fill("#changeValue","55")
    hit(page,"checkChange")
    assert page.locator("#changeResult.win").count()==1
    assert page.evaluate(READ)["quiz"]["follow"]==[{"k":"p19","ok":True}]
    hit(page,"nextCard")
    assert page.evaluate(READ)["quiz"]["hits"]==1
    page.reload()
    hit(page,"tab:academy")
    attempt(page,"search","l10")
    hit(page,"stages")
    hit(page,"step:3")
    hit(page,"insert:ā")
    assert page.input_value("#answer")=="ā"
    page.fill("#answer","kurai")
    hit(page,"grade")
    assert page.locator(".feedback.win").count()==1
    page.reload()
    hit(page,"tab:practice")
    for a in ["lv","de","en","bw"]:
        hit(page,"picker:"+a)
        hit(page,"work:"+a+":0")
        page.fill("#draft","Vēstule & Bericht")
        if a=="en":
            hit(page,"minutes:120")
            hit(page,"talkClock")
            page.wait_for_timeout(340)
            hit(page,"talkClock")
            assert 0<page.evaluate(READ)["drafts"]["en-0"]["ms"]<120000
            hit(page,"follow")
        else:
            hit(page,"compare")
            page.fill("#revision","Jā, für mich.")
        hit(page,"back")
        hit(page,"back")
    hit(page,"startRush");hit(page,"level:0");hit(page,"run:free")
    first=page.evaluate(READ)["rush"]["q"]["v"]
    for c in str(first):hit(page,"digit:"+c)
    assert page.evaluate(READ)["rush"]["correct"]==1
    hit(page,"pause");hit(page,"tab:home");page.reload()
    hit(page,"continueRush")
    assert page.evaluate(READ)["rush"]["correct"]==1
    hit(page,"unpause")
    for _ in range(4):hit(page,"digit:9")
    hit(page,"rushAnswer")
    assert page.locator(".feedback.miss").count()==1
    hit(page,"advanceRush");hit(page,"pause");hit(page,"finishRush");hit(page,"back")
    hit(page,"settings")
    hit(page,"lang:de")
    raw=page.evaluate("()=>Store.portable(Store.load())")
    assert "Vēstule" in raw and 'Keep ā' in raw
    hit(page,"lang:en")
    page.locator("#restore").set_input_files({"name":"test.json","mimeType":"application/json","buffer":raw.encode()})
    hit(page,"confirmImport")
    assert page.locator("html").get_attribute("lang")=="de"
    hit(page,"settings");hit(page,"lang:en");hit(page,"back")
    # Advance the local calendar without changing any saved answers.
    page.clock.set_fixed_time(datetime.now(timezone.utc)+timedelta(days=7))
    page.reload()
    hit(page,"lesson:19")
    page.fill("#answer","-")
    page.reload()
    hit(page,"lesson:19")
    assert page.input_value("#answer")=="-"
    attempt(page,"grade","-3")
    item=page.evaluate(READ)["items"]["19"]
    assert item["checks"][0]["credit"] and item["pin"] and item["notes"].endswith("<b>literal</b>")
    assert item["offset"]==7
    # Some phone viewers suppress file pickers or downloads. Exercise manual text backup.
    page.reload()
    hit(page,"settings")
    page.locator("#textBackup > summary").tap()
    hit(page,"copy:academy")
    hit(page,"selectText")
    doc=page.input_value("#packet")
    assert page.evaluate("()=>document.getElementById('packet').selectionEnd===document.getElementById('packet').value.length")
    assert json.loads(doc)["items"]["19"]["notes"].endswith("<b>literal</b>") and "drafts" not in doc
    hit(page,"close")
    hit(page,"paste")
    page.fill("#packet","broken")
    hit(page,"readText")
    assert page.input_value("#packet")=="broken"
    page.fill("#packet",doc)
    hit(page,"readText");hit(page,"take:replace")
    hit(page,"settings")
    page.locator("#textBackup > summary").tap()
    hit(page,"copy:phone")
    backup=page.input_value("#packet")
    assert json.loads(backup)["drafts"]["lv-0"]["body"]=="Vēstule & Bericht"
    hit(page,"close");hit(page,"paste")
    page.fill("#packet",backup)
    hit(page,"readText");hit(page,"confirmImport")
    assert page.evaluate(READ)["items"]["19"]["offset"]==7
    return True


def run():
    with sync_playwright() as pw:
        for engine,w,h,lang in [("chromium",320,568,"de-AT"),("webkit",375,667,"en-GB")]:
            br=getattr(pw,engine).launch(headless=True)
            page,errors=load(br,w,h,lang,SITE)
            count=page.evaluate((TESTS/"rules.js").read_text("utf-8"))
            total=arithmetic(page)
            print(engine,count,"rule checks and",total,"independently evaluated calculations",flush=True)
            matrix=page.evaluate((TESTS/"screens.js").read_text("utf-8"))
            print(engine,matrix,flush=True)
            assert not errors and not matrix["issues"],errors
            page.close()
            page,errors=load(br,390,844,"en-GB",PORTABLE)
            simulate(page)
            assert not errors,errors
            print(engine,"portable end-to-end sessions, drafts, clock, import, review and resume passed",flush=True)
            br.close()


if __name__=="__main__":
    run()
