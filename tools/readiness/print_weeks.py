"""Optional local print renderer for an aggregated study plan.

The core reader and the game never import ReportLab. Reuse an existing local
installation when available. Put all transient render files in a private staging
directory. Published pages contain only the curated tasks and evidence labels.
"""
from datetime import date, timedelta
from pathlib import Path
import importlib.util
import json
import os
import subprocess
import sys
import tempfile

from . import weekly as w
from tools.coverage.registry import project


def existing_runtime():
    if importlib.util.find_spec("reportlab") is not None:
        return Path(sys.executable)
    if os.name!="nt" or not os.environ.get("ProgramFiles"):
        return None
    # This workstation ships the PDF libraries in a signed Windows app package.
    # A user-writable path is never executed from the selection file.
    selection=Path.home()/".cache/codex-runtimes/codex-primary-runtime/selected-framework"
    apps=(Path(os.environ["ProgramFiles"])/"WindowsApps").resolve()
    try:
        framework=Path(selection.read_text("utf-8-sig").strip()).resolve()
        target=(framework/"dependencies/python/python.exe").resolve()
        if (framework.parent==apps and framework.name.startswith("OpenAI.CodexPrimaryRuntime.")
                and target.is_relative_to(framework) and target.is_file()):
            return target
    except (OSError,ValueError,UnicodeError):
        return None
    return None


def refresh(snapshot,folder):
    runtime=existing_runtime()
    if not runtime:return False
    if runtime==Path(sys.executable):
        render(snapshot,folder)
    else:
        child=subprocess.run([runtime,"-B","-X","utf8","-m","tools.readiness.print_weeks",str(Path(folder).resolve())],
                             cwd=project().parent,input=json.dumps(snapshot).encode("utf-8"),
                             timeout=90,check=False)
        if child.returncode:return False
    return True


def render(snapshot,folder):
    from reportlab.pdfgen import canvas
    from reportlab.lib.pagesizes import A4
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    from reportlab.lib.colors import HexColor

    folder=Path(folder)
    folder.mkdir(exist_ok=True,parents=True)
    for name,file in (("Main","Medium"),("Strong","Bold"),("Tight","Tight")):
        font="BarlowCondensed-Bold" if file=="Tight" else "Barlow-"+file
        pdfmetrics.registerFont(TTFont(name,str(project()/"art/fonts"/(font+".ttf"))))
    W,H=A4
    ink="#112A34"
    muted="#3F5B62"
    teal="#00665F"
    orange="#A23A1C"
    light="#EAF3F2"
    rule="#B8CBCC"
    white="#FFFFFF"
    def page(c,i):
        def rect(x,y,width,height,color):
            c.setFillColor(HexColor(color))
            c.rect(x,H-y-height,width,height,fill=1,stroke=0)
        def line(x,y,end,color=rule):
            c.setStrokeColor(HexColor(color))
            c.setLineWidth(.6)
            c.line(x,H-y,end,H-y)
        def label(x,y,s,size=10,font="Main",color=ink,limit=None,align="left",minimum=8.5):
            if limit:
                while size>minimum and pdfmetrics.stringWidth(s,font,size)>limit:
                    size=round(size-.15,2)
                if pdfmetrics.stringWidth(s,font,size)>limit+.01:raise ValueError((s,limit))
            c.setFont(font,size)
            c.setFillColor(HexColor(color))
            (c.drawRightString if align=="right" else c.drawString)(x,H-y,s)
        def paragraph(s,y,maxwidth):
            rows=[]
            for word in s.split():
                if rows and pdfmetrics.stringWidth(rows[-1]+" "+word,"Main",11)<=maxwidth:
                    rows[-1]+=" "+word
                else:
                    rows.append(word)
            if len(rows)>2:raise ValueError("two lines required")
            for n,row in enumerate(rows):label(43,y+15*n,row,11)
        entry=w.DATA["calendar"][i]
        picks=w.picks(i,snapshot["practice"],snapshot["papers"])
        monday=date.fromisoformat(entry['monday'])
        sunday=monday+timedelta(days=6)
        asof=date.fromisoformat(snapshot["as_of"]).strftime("%d.%m.%Y")
        label(31,35,"FLUX   /   BRP     +     WOCHENFOKUS",12,"Tight",teal)
        label(W-31,35,"PLANSTAND   "+asof,10,"Strong",muted,align="right")
        label(30,73,monday.strftime("%d.%m.")+" - "+sunday.strftime("%d.%m.%Y"),34,"Tight")
        label(W-31,70,f"KW {monday.isocalendar().week:02d}    /    BLATT {i+1:02d}",14,"Tight",muted,align="right")
        rect(30,89,W-60,40,ink)
        label(43,115,entry['event'][0].replace('–','-'),16,"Strong",white,W-86)
        rect(30,129,W-60,54,light)
        paragraph(entry['action'][0].replace('–','-'),150,W-86)
        label(31,205,"Je Fach zuerst Zeile 1. Bei wenig Zeit reicht das. Offene Tests sind keine festgestellten Schwächen.",10.5,"Strong",ink,W-62)
        label(31,221,"Ein Haken heißt nur geübt. Entscheidend ist, ob der nächste neue Fall ohne Hilfe gelingt.",10,"Main",muted,W-62)
        for block,(area,name) in enumerate(zip(w.AREAS,w.NAMES)):
            y=242+block*111
            rect(31,y-7,4,14,teal)
            label(41,y+4,name,15,"Tight",teal)
            status=["Ansatz und Geräteeingabe festhalten","Beleg und Überarbeitung zeigen","Frei sprechen und auf Rückfragen eingehen",
                    "Einen echten Beleg erklären, Daten schützen"][block]
            if block==0 and i>=21:status="Nur bei Bedarf für die Kompensationsprüfung"
            if block==1 and i>=20:status="Ab 05.05. die eigene Klausur für das Gespräch sichern"
            label(W-31,y+4,status,9.5,"Strong",muted,W-184,"right")
            line(31,y+11,W-31)
            for index,(cat,reason) in enumerate(picks[area]):
                item=w.DATA['topics'][cat]
                y1=y+27+index*26
                c.setLineWidth(.8)
                c.setStrokeColor(HexColor(muted))
                c.rect(32,H-y1-3,9,9,fill=0)
                label(48,y1+1,item['label'][0],10.7,"Strong",ink,121)
                label(175,y1+1,item['task'],10.4,"Main",ink,311)
                col=orange if reason in ('lost','grid','review','first','probe') else muted
                label(W-32,y1-4,w.BASIS[reason][0],9,"Strong",col,71,"right")
                label(W-32,y1+6,item['skill'],8.5,"Main",muted,71,"right")
                line(31,y1+13,W-31,"#DBE3E4")
        label(31,691,"NACH DER WOCHE",13,"Tight",teal)
        label(31,711,"Größter Punktverlust oder offene Frage",10,"Strong",ink)
        label(308,711,"Nächster Versuch ohne Hilfe am",10,"Strong",ink)
        line(31,738,285,muted)
        line(308,738,W-31,muted)
        label(31,761,"Schichtplan geht vor. Höchstens eine volle Probe pro freiem Tag. Bei Dienst verschieben, nie zwei nachholen.",10.2,"Strong",ink,W-62)
        label(31,778,"Abgleich nur nach unabhängiger Korrektur. Allein sprechen und ein Projektentwurf zählen als Übung.",10,"Main",muted,W-62)
        label(31,794,"Termine sind Vorschläge. VBS-Buchung prüfen. Nach einer Korrektur FLUX-Readiness.cmd erneut starten.",10,"Main",muted,W-62)
        label(31,815,"VBS Hamerlingplatz   /   Sommer 2027      ·      Eigener Lernplan      ·      Keine Prognose einer Prüfungsnote",9,"Strong",teal,W-62)
        c.showPage()
    def document(target,indices):
        c=canvas.Canvas(str(target),pagesize=A4,pageCompression=1,invariant=1)
        c.setTitle("FLUX | Wochenfokus bis Mai 2027")
        c.setAuthor("FLUX")
        for i in indices:page(c,i)
        c.save()
    with tempfile.TemporaryDirectory(dir=folder) as td:
        stage=Path(td)
        for i,item in enumerate(w.DATA['calendar']):
            document(stage/("FLUX-"+item["monday"]+".pdf"),[i])
        document(stage/"FLUX-Wochenplan.pdf",range(len(w.DATA['calendar'])))
        for src in sorted(stage.glob("*.pdf")):
            os.replace(src,folder/src.name)


if __name__=="__main__":
    render(json.load(sys.stdin),Path(sys.argv[1]))
