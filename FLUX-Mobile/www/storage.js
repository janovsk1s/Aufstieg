/* One local profile per installation. Portable backups carry no scripts or secrets. */
(function(){
  'use strict';
  const KEY='flux.mobile.study.1', MAX=4*1024*1024;
  const {dict,own,byId,areas,fresh}=Study;
  const sets=FLUX_DATA.sets;
  const isInt=(v,min=0,max=100000000)=>Number.isInteger(v)&&v>=min&&v<=max;
  const text=(s,n=12000)=>typeof s==='string' && s.length<=n;
  const list=(a,n)=>Array.isArray(a)&&a.length<=n;
  function expect(ok) { if(!ok) throw Error('Invalid FLUX profile'); }
  function safe(raw) {
    expect(text(raw,MAX));
    let count=0;
    const p=JSON.parse(raw,(k,v)=>{
      expect(++count<=100000 && !['__proto__','prototype','constructor'].includes(k));
      if(typeof v==='number') expect(Number.isFinite(v));
      else if(typeof v==='string') expect(v.length<=12000);
      return v;
    });
    expect(dict(p)&&p.schema===1&&['de','en'].includes(p.lang));
    for (const k of Object.keys(p)) expect(own(fresh(p.lang),k));
    for (const k of ['items','stats','skill','drafts']) expect(dict(p[k]));
    expect(isInt(p.mathLevel,0,5)&&typeof p.auto==='boolean'&&typeof p.quiet==='boolean'&&isInt(p.record)&&isInt(p.rounds));
    for(const [id,o] of Object.entries(p.items)) {
      expect(own(byId,id)&&dict(o));
      for(const k of ['lastCheck','read','solo','repair','visit','tries']) if(own(o,k)) expect(isInt(o[k]));
      for(const k of ['pin','guided']) if(own(o,k)) expect(typeof o[k]==='boolean');
      if(own(o,'step')) expect(isInt(o.step,0,5));
      if(own(o,'worked')) expect(isInt(o.worked,0,3));
      if(own(o,'lab')) expect(isInt(o.lab,0,(FLUX_DATA.graphs[id]?FLUX_DATA.graphs[id].states.length:3)-1));
      if(own(o,'offset')) expect([7,30,90].includes(o.offset));
      if(own(o,'notes')) expect(text(o.notes));
      if(own(o,'checks')) {
        expect(list(o.checks,3)&&o.checks.length>0&&isInt(o.solo));
        let offset=0;
        for(const c of o.checks){
          expect(dict(c)&&isInt(c.day)&&isInt(c.slot,2,4)&&[7,30,90][c.slot-2]===c.offset&&c.offset>offset&&c.day>=o.solo+c.offset);
          expect(['en','lv','de'].includes(c.lang)&&['ok','credit','help'].every(k=>typeof c[k]==='boolean')&&(!c.credit||(c.ok&&!c.help)));
          offset=c.offset;
        }
        expect(o.offset===offset);
      }else expect(!own(o,'offset'));
      if(own(o,'open')){
        const j=o.open;
        expect(dict(j)&&isInt(j.slot,1,4)&&j.offset===[0,7,30,90][j.slot-1]&&isInt(j.day)&&isInt(j.shown)
          &&text(j.draft,250)&&['de','lv','en'].includes(j.lang)&&j.shown>=j.day&&(!own(j,'hint')||typeof j.hint==='boolean'));
        expect(j.offset===0?o.repair===j.day:(j.offset>(o.offset||0)&&j.day===o.solo+j.offset));
      }
      for(const k of ['a0','a1']) if(own(o,k)) {
        expect(dict(o[k])&&isInt(o[k].day)&&text(o[k].draft,250));
        for(const flag of ['hint','seen'])if(own(o[k],flag))expect(typeof o[k][flag]==='boolean');
      }
    }
    for(const [k,s] of Object.entries(p.stats)){
      expect(/^\d{1,6}$/.test(k)&&dict(s)&&isInt(s.n)&&isInt(s.hits,0,s.n)&&isInt(s.steps));
    }
    for(const [k,s] of Object.entries(p.skill)){
      expect(own(FLUX_DATA.cards,k)&&dict(s)&&isInt(s.tries)&&isInt(s.hits,0,s.tries)&&isInt(s.streak,0,5)
        &&isInt(s.last)&&isInt(s.due));
    }
    const validWorkshop=(a,i)=>own(sets,a)&&isInt(i,0,sets[a].length-1);
    for(const [k,s] of Object.entries(p.drafts)){
      const [a,i]=k.split('-');
      expect(k===a+'-'+Number(i)&&validWorkshop(a,Number(i))&&dict(s)&&text(s.body)&&text(s.changed));
      if(own(s,'duration')) expect([120,180,240].includes(s.duration));
      if(own(s,'ms')) expect(Number.isFinite(s.ms)&&s.ms>=0&&s.ms<=240001);
      if(own(s,'follow')) expect(isInt(s.follow,0,3));
    }
    if(p.last!=null) {
      expect(dict(p.last));
      if(p.last.kind==='work') expect(validWorkshop(p.last.area,p.last.n));
      else expect(p.last.kind==='lesson'&&own(byId,p.last.id));
    }
    if(p.quiz!=null){
      const q=p.quiz;
      expect(dict(q)&&['mix'].concat(areas).includes(q.area)&&list(q.keys,5)&&q.keys.length>0&&q.keys.every(k=>own(FLUX_DATA.cards,k)));
      expect(isInt(q.i,0,q.keys.length)&&isInt(q.hits,0,q.keys.length)&&text(q.input,250));
      expect(list(q.order,3)&&q.order.length===3&&q.order.slice().sort().join('')==='012'&&q.order.every(Number.isInteger));
      expect(list(q.wrong,5)&&q.wrong.every(k=>q.keys.includes(k))&&text(q.change,3000));
      if(own(q,'changeInput'))expect(text(q.changeInput,250));
      if(own(q,'follow')) {
        expect(list(q.follow,5)&&q.follow.every(x=>dict(x)&&q.keys.includes(x.k)&&own(FLUX_DATA.cards[x.k],'result')&&typeof x.ok==='boolean'));
        expect(new Set(q.follow.map(x=>x.k)).size===q.follow.length);
      }
      if(q.feedback){
        const c=FLUX_DATA.cards[q.keys[q.i]];
        expect(dict(q.feedback)&&q.i<q.keys.length&&typeof q.feedback.ok==='boolean'&&isInt(q.feedback.pick,-1,2));
        expect(q.feedback.pick<0||c.type==='choice');
      }
    }
    if(p.rush!=null){
      const r=p.rush;
      const isQ=q=>dict(q)&&text(q.expr,80)&&text(q.why,160)&&isInt(q.v,-10000,10000)&&own(byId,q.lesson);
      const digits=value=>text(value,12)&&/^-?\d{0,7}$/.test(value);
      expect(dict(r)&&isQ(r.q)&&digits(r.input)&&['timed','over','done'].every(k=>typeof r[k]==='boolean')&&isInt(r.level,0,5)&&r.budget===60000&&isInt(r.n)&&isInt(r.correct,0,r.n)
        &&isInt(r.streak)&&isInt(r.best)&&Number.isFinite(r.ms)&&r.ms>=0&&Number.isFinite(r.start)&&r.start<=r.ms);
      expect(list(r.recent,10)&&r.recent.every(k=>text(k,80))&&list(r.wrong,10)&&r.wrong.every(o=>dict(o)&&isQ(o.q)&&digits(o.input)));
      expect(list(r.fix,4)&&r.fix.every(o=>dict(o)&&isQ(o.q)&&isInt(o.at)));
    }
    return Object.assign(fresh(p.lang),p);
  }
  const android=location.href==='https://appassets.androidplatform.net/assets/index.html';
  let warned=false;
  function load() {
    try {
      const native=android?window.prompt('FLUX_MOBILE_READ_1',''):'';
      const raw=native||localStorage.getItem(KEY);
      if(raw) return safe(raw);
    } catch (e) {
      warned=true;
      try {
        const before=localStorage.getItem(KEY);
        if(before) localStorage.setItem(KEY+'.recovery',before);
      } catch(ignored){}
    }
    return fresh(navigator.language.toLowerCase().startsWith('de')?'de':'en');
  }
  function save(p) {
    try {
      const raw=JSON.stringify(p);
      if(raw.length>MAX) return false;
      if(android && window.prompt('FLUX_MOBILE_WRITE_1',raw)!=='queued')return false;
      localStorage.setItem(KEY,raw);
      return true;
    } catch (e) {return false;}
  }
  function portable(p) {
    const raw=JSON.stringify(p);
    safe(raw);
    return raw;
  }
  window.Store={load,save,safe,portable,warning:()=>warned,max:MAX};
})();
