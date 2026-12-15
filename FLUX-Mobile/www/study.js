/* Shared rules for the two phone packages. Day numbers track local calendar dates. */
(function () {
  'use strict';
  const data = window.FLUX_DATA;
  const byId = Object.create(null);
  const areas = ['ma', 'de', 'en', 'bw', 'gr', 'lv'];
  const offsets = [7, 30, 90];
  const cards = Object.keys(data.cards);
  const dict = o => !!o && typeof o === 'object' && !Array.isArray(o);
  const own = (o,k) => Object.prototype.hasOwnProperty.call(o,k);
  const day = (t = new Date()) => Date.UTC(t.getFullYear(),t.getMonth(),t.getDate()) / 86400000;
  const clean = s => String(s).normalize('NFC').trim().replace(/\s+/g,' ');
  const fold = s => clean(s).toLowerCase().replace(/ß/g,'ss').normalize('NFD')
    .replace(/[\u0300-\u036f]/g,'').replace(/[·_/(),.:–—?]/g,' ').replace(/\s+/g,' ').trim();
  const names = {ma:['Mathematik','Maths'],de:['Deutsch','German'],en:['Englisch','English'],
    bw:['BWRW','Business'],gr:['Grammatik','Grammar'],lv:['Latviešu','Latvian']};
  const book = data.lessons;
  book.forEach((r, i) => {
    byId[r.id]=r; r.next=[]; r.index=i;
    r.prev.forEach(k => byId[k].next.push(r.id));
    const sections=r.lesson?[r.lesson]:[r.de,r.en];
    r.head=fold([r.topic||'',r.topicEn||''].concat(sections.map(s=>s[0])).join(' '));
    r.tags=fold([r.id,r.aliases,r.area,names[r.area].join(' ')].join(' '));
    r.words=fold(sections.map(s=>s.join(' ')).join(' '));
  });
  const numeric = s => /^[+\-]?(?:\d+(?:[.,]\d+)?|[.,]\d+)$/.test(s);
  function number(s) { return Number(s.replace(',','.')); }
  function matches(id,key,typed) {
    const t=clean(typed).replace(/−/g,'-');
    if (!t) return false;
    return String(key).split('~').some(k=>{
      if (numeric(k)) return numeric(t) && Math.abs(number(k)-number(t))<=1e-8;
      if(k.includes('/') && t.replace(/ /g,'')===k) return true;
      return id==='55' ? t===k : t.toLowerCase()===k.toLowerCase();
    });
  }
  function editForm(s) {
    return clean(s).replace(/[«»„“”]/g,'"').replace(/[‘’]/g,"'").replace(/\s+([,.;!?])/g,'$1');
  }
  function search(query,area,profile,dayNo=day()) {
    const q=fold(query), tokens=q.split(' ');
    const rows=[];
    for (const r of book) {
      const o=profile.items[r.id]||{};
      if (area==='saved' && !o.pin) continue;
      if (area==='due' && !job(o,dayNo)) continue;
      if (areas.includes(area) && r.area!==area) continue;
      const score=tokens.map(t=>r.head.includes(t)?6:r.tags.includes(t)?4:r.words.includes(t)?1:-1);
      if (score.some(x=>x<0)) continue;
      const rank=q ? score.reduce((a,b)=>a+b,0)+(r.head.includes(q)?20:0)+(r.tags.includes(q)?10:0)
        +((q===r.id||[r.lesson,r.de,r.en].some(x=>x&&fold(x[0])===q))?50:0) : 0;
      rows.push({id:r.id,index:r.index,rank});
    }
    return rows.sort((a,b)=>b.rank-a.rank || a.index-b.index).map(x=>x.id);
  }
  function fresh(lang) {
    return {schema:1,lang:lang==='de'?'de':'en',items:{},skill:{},drafts:{},stats:{},last:null,
      quiz:null,rush:null,record:0,rounds:0,mathLevel:1,auto:true,quiet:false};
  }
  // An expired review window never causes a catch-up run of near-identical questions.
  function job(o,t=day()) {
    if (!o) return null;
    if (o.open) return o.open;
    if (o.lastCheck>=t) return null;
    if (o.repair!=null) return o.repair<=t?{slot:1,day:o.repair,offset:0}:null;
    if (o.solo==null || o.read>=t) return null;
    let due=null;
    offsets.forEach((n,j)=>{
      if (n>(o.offset||0) && o.solo+n<=t) due={slot:j+2,day:o.solo+n,offset:n};
    });
    return due;
  }
  function nextDay(o,t=day()) {
    if (!o) return null;
    if (o.open) return o.open.day;
    if (o.repair!=null) return o.repair;
    if (o.solo==null) return null;
    const d=offsets.find(n=>n>(o.offset||0));
    return d ? Math.max(o.solo+d, (o.lastCheck||0)+1, (o.read||0)+1) : null;
  }
  function queue(p,t=day()) {
    const due=Object.keys(p.items).filter(k=>job(p.items[k],t));
    return due.sort((a,b)=>job(p.items[a],t).day-job(p.items[b],t).day);
  }
  function studyLang(id,p) {
    const a=byId[id].area;
    return a==='ma'?p.lang:a==='lv'?'lv':a==='en'?'en':'de';
  }
  function openJob(o,lang,t=day()) {
    const j=job(o,t);
    if (!j) return null;
    if (!o.open) o.open=Object.assign(j,{shown:t,lang,draft:'',hint:false});
    return o.open;
  }
  function grade(o,slot,ok,help,lang,check,t=day()) {
    const a={slot,ok,help,lang,day:t,credit:false};
    if (check) {
      const j=o.open;
      if (!j || j.slot!==slot) return null;
      a.help=Boolean(help||j.hint||o.read>=t||j.lang!==lang||j.shown!==t);
      a.offset=j.offset;
      a.credit=ok&&!a.help;
      if (slot>=2) {
        (o.checks||(o.checks=[])).push(a);
        o.offset=j.offset;
      }
      o.lastCheck=t;
      delete o.open;
      delete o.repair;
      if (!a.credit) o.repair=t+1;
    } else if (slot===1) {
      a.credit=ok&&!help;
      if (!o.first) o.first=a;
      if (!ok || (help && o.solo==null)) o.repair=t+1;
    } else o.guided=ok;
    if (slot===1 && a.credit && o.solo==null) o.solo=t;
    if (ok) o.step=slot===0?4:5;
    o.latest=a;
    o.read=t;
    o.tries=(o.tries||0)+1;
    return a;
  }
  function shuffle(xs) {
    const copy=xs.slice();
    for(let i=copy.length-1;i>0;i--) {
      const j=Math.floor(Math.random()*(i+1));
      [copy[i],copy[j]]=[copy[j],copy[i]];
    }
    return copy;
  }
  function dailyStat(p,t=day()) {
    if (!p.stats[t]) p.stats[t]={n:0,hits:0,steps:0};
    for (const k in p.stats) if (+k<t-92) delete p.stats[k];
    return p.stats[t];
  }
  function recordCard(p,k,ok,t=day()) {
    const o=p.skill[k]||(p.skill[k]={tries:0,hits:0,streak:0});
    o.tries++;
    if(ok) o.hits++;
    o.streak=ok?Math.min(5,o.streak+1):0;
    o.last=t;
    o.due=t+[1,2,4,9,18,35][o.streak];
    const a=dailyStat(p,t);
    a.n++;
    if(ok) a.hits++;
    const id=data.cards[k].id;
    (p.items[id]||(p.items[id]={})).read=t;
  }
  function checkChange(p,q,t=day()) {
    const k=q.keys[q.i], c=data.cards[k];
    if(!q.feedback||!q.showChange||q.showReason||!own(c,'result')||!(q.changeInput||'').trim())return null;
    const ok=matches(c.id,String(c.result),q.changeInput);
    if(!q.follow)q.follow=[];
    q.follow.push({k,ok});
    // A changed case is part of the same attempt. Don't promote the interval twice.
    const skill=p.skill[k];
    if(!ok&&skill) {
      skill.streak=0;skill.last=t;skill.due=t+1;
    }
    (p.items[c.id]||(p.items[c.id]={})).read=t;
    q.showReason=true;
    return ok;
  }
  function five(p,area,exclude=[],t=day()) {
    const mixed=area==='mix';
    const available=cards.filter(k=>{
      const c=data.cards[k];
      const a=byId[c.id].area;
      if(!mixed && a!==area) return false;
      if(mixed && c.type==='edit') return false;
      return !job(p.items[c.id],t);
    });
    // If everything is due, point to reviews first. Never spend the protected prompts.
    function rank(k){
      const x=p.skill[k];
      // A missed card in yesterday's final round can already be due today.
      if(x&&x.due<=t) return x.streak===0?-1:0;
      if(exclude.includes(k)) return 8;
      if(!x) return 1;
      return x.last===t?4:2;
    }
    const items=shuffle(available).sort((a,b)=>rank(a)-rank(b));
    const used=new Set(), out=[];
    for(const k of items) {
      const c=data.cards[k],tag=mixed?byId[c.id].area:c.id;
      if(used.has(tag)) continue;
      used.add(tag); out.push(k);
      if(out.length>=5) return out;
    }
    for (const k of items) {
      if(!out.includes(k)) out.push(k);
      if(out.length>=5) break;
    }
    return out;
  }
  function cardInput(p,k) {
    const c=data.cards[k];
    return c[p.lang]||c.native;
  }
  function cardHit(card,chosen,text) {
    if (card.type==='choice') return chosen===0;
    if (card.type==='number') return matches(card.id,String(card.value),text);
    if (card.type==='edit') return card.native.answers.some(a=>editForm(a)===editForm(text));
    return card.native.answers.some(a=>clean(a)===clean(text));
  }
  window.Study={book,byId,areas,own,dict,names,day,clean,fold,numeric,matches,search,fresh,
    job,nextDay,queue,openJob,grade,studyLang,shuffle,dailyStat,recordCard,checkChange,five,cardInput,cardHit};
})();
