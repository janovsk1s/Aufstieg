"""Exchange a Windows-exported test lesson with either phone engine."""
from datetime import datetime, timezone
import json

from playwright.sync_api import sync_playwright

from verify import load, hit, PORTABLE, OUT, ROOT, READ

# The Godot --academy-test command writes this fixture under work, using isolated data.
WORK = ROOT.parent.parent / "work"
def verify_roundtrip(browser, lang):
    en=lang=="en"
    packet=WORK/(("en-" if en else "")+"probe-academy-FLUX-Academy-probe.json")
    doc=json.loads(packet.read_text("utf8"))
    day=doc["items"]["19"]["open"]["shown"]
    page,errors=load(browser,390,844,lang,PORTABLE)
    page.clock.set_fixed_time(datetime.fromtimestamp(day*86400+43200,timezone.utc))
    hit(page,"settings")
    page.locator("#restore").set_input_files(packet)
    hit(page,"take:new")
    incoming=page.evaluate(READ)
    item=incoming["items"]["19"]
    assert item["pin"] and item["notes"].endswith("−3")
    assert item["open"]["draft"]=="−0," and item["offset"]==30
    page.reload()
    hit(page,"due")
    hit(page,"lesson:19")
    assert page.input_value("#answer")=="−0,"
    page.fill("#answer","−0,5")
    hit(page,"grade")
    assert page.locator(".feedback.win").count()==1
    page.reload()
    hit(page,"settings")
    hit(page,"sendLessons")
    with page.expect_download() as downloading:
        hit(page,"doExport")
    path=OUT/("phone-"+lang+".json")
    downloading.value.save_as(path)
    out=json.loads(path.read_text("utf8"))
    item=out["items"]["19"]
    assert item["checks"][-1]["credit"] and "open" not in item and item["offset"]==90
    assert set(out)=={"items","format","last"} and set(out["items"])==set(doc["items"])
    # A bad file must never change existing notes. A selected import can be reversed.
    page.locator("#restore").set_input_files({"name":"bad.json","mimeType":"application/json","buffer":b'{"format":"flux.academy.1","items":{"999":{}},"last":""}'})
    page.wait_for_timeout(150)
    assert page.locator("#overlay").is_hidden()
    page.locator("#restore").set_input_files(packet)
    hit(page,"take:replace")
    assert page.evaluate(READ)["items"]["19"]["open"]["draft"]=="−0,"
    hit(page,"settings")
    hit(page,"undoLessons")
    hit(page,"take:undo")
    assert page.evaluate(READ)["items"]["19"]["offset"]==90
    assert not errors,errors
    print(lang,"Windows → phone, day 90, file export, rejection, replacement and undo passed")
    page.close()


if __name__=="__main__":
    with sync_playwright() as pw:
        for engine,lang in [("chromium","de"),("webkit","en")]:
            browser=getattr(pw,engine).launch(headless=True)
            verify_roundtrip(browser, lang)
            browser.close()
