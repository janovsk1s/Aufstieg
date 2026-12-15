"""Exercise the Rush pad across phone rotation, cutouts, and tablet displays."""
from playwright.sync_api import sync_playwright
from verify import hit, load, SITE, READ

SIZES = [(320,568,0,0), (360,640,20,24), (390,844,47,34),
         (430,932,59,34), (768,1024,24,20), (1024,768,24,20),
         (932,430,0,21), (844,390,0,21), (640,360,0,0), (568,320,0,0)]

def check(engine, br):
    page,errors=load(br,390,844,"de-AT",SITE)
    hit(page,"startRush");hit(page,"level:5");hit(page,"run:free")
    first=page.evaluate(READ)["rush"]["q"]["expr"]
    issues=[]
    for w,h,top,bottom in SIZES:
        page.set_viewport_size({"width":w,"height":h})
        box=page.evaluate("""([w,h,t,b])=>{
            const root=document.documentElement;
            root.style.setProperty('--top', t+'px');
            root.style.setProperty('--bottom', b+'px');
            document.getElementById('shell').style.paddingInline=(w>h&&b===21)?'48px':'';
            const expr=document.getElementById('expr'),typed=document.getElementById('typed');
            expr.textContent='290 − 80% × 290';typed.textContent='−1234';
            const pad=document.querySelector('.pad').getBoundingClientRect();
            const sum=document.querySelector('.sum').getBoundingClientRect();
            return [root.scrollWidth,Math.round(pad.bottom+b),Math.round(typed.getBoundingClientRect().bottom-sum.bottom),Math.round(expr.getBoundingClientRect().top-sum.top)];
        }""",[w,h,top,bottom])
        if box[0]>w+1 or box[1]>h+1 or box[2]>1 or box[3]<-1:issues.append((w,h,box))
        assert first==page.evaluate(READ)["rush"]["q"]["expr"]
    print(engine,len(SIZES),"sizes, layout issues",issues,flush=True)
    assert not errors,errors
    br.close()
    return issues

if __name__=="__main__":
    with sync_playwright() as pw:
        issues=[]
        for k in ("chromium","webkit"):issues.extend(check(k,getattr(pw,k).launch(headless=True)))
        assert not issues,issues
