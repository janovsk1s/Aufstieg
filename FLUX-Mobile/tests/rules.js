() => {
  const d=FLUX_DATA,s=Study,p=s.fresh('en');
  let n=0;
  function expect(ok,label){
    n++;
    if(!ok)throw new Error(label);
  }
  expect(s.book.length===147,'lesson count');
  expect(Object.keys(d.cards).length===237,'practice cards');
  expect(Object.values(d.sets).reduce((a,r)=>a+r.length,0)===73,'workshops');
  const reserve=new Set();
  for(const rec of s.book){
    const id=rec.id;
    for(const parent of rec.prev)expect(s.byId[parent].index<rec.index&&s.byId[parent].next.includes(id),'link '+id);
    for(const series of Object.values(d.quiz[id])){
      expect(series.length===5,'questions '+id);
      for (const [k,triple] of series.entries()){
        const [prompt,key,why]=triple;
        if(k>1)reserve.add(prompt);
        expect(prompt && why && !s.matches(id,key,''),'text '+id);
        for(const candidate of key.split('~'))expect(s.matches(id,key,candidate.normalize('NFD')),'answer '+id);
      }
    }
    const graph=d.graphs[id];
    if(graph)graph.states.forEach((v,i)=>{
      const svg=Visual.plot(graph,i,true,'<graph>');
      expect(!/NaN|undefined|Infinity|<graph>/.test(svg),'safe SVG '+id);
    });
  }
  expect(s.search('slope','all',p)[0]==='19','search English');
  expect(s.search('STEIGUNG','all',p)[0]==='19','search German');
  expect(s.search('A 3.2','ma',p).includes('19'),'catalogue');
  expect(s.search('manuprat','lv',p).includes('l3'),'search Latvian');
  expect(!s.matches('55','Sie','sie')&&s.matches('55','Sie','Sie'),'formal upper case');
  expect(!s.matches('l3','manuprāt','manuprat'),'accents count for spelling');
  expect(s.matches('19','-0.5','−0,50'),'negative comma');
  for(const wrong of ['','-','00x','1','-0.1','0,3','3','1/2','0,','3e0'])expect(!s.matches('12','0',wrong),'reject '+wrong);
  expect(!s.matches('12','3','35'),'prefix');
  const first=s.five(p,'mix',[],100);
  expect(first.length===5,'five questions');
  expect(new Set(first.map(k=>s.byId[d.cards[k].id].area)).size===5,'distinct fields');
  for(const a of s.areas){
    const selected=s.five(p,a,[],100);
    expect(selected.length===5 && selected.every(k=>s.byId[d.cards[k].id].area===a),'subject '+a);
  }
  for(const [k,c] of Object.entries(d.cards)){
    expect(!reserve.has(c.native.prompt),'delayed question leaked '+k);
    const target=c.type==='choice'?'':c.type==='number'?String(c.value):c.native.answers[0];
    expect(s.cardHit(c,0,target),'correct card '+k);
    expect(!s.cardHit(c,1,'xyz~123'),'bad answer '+k);
    s.recordCard(p,k,true,100);
    expect(p.skill[k].due===102,'correct review '+k);
    s.recordCard(p,k,false,102);
    expect(p.skill[k].due===103,'error review '+k);
  }
  const alternate=Object.entries(d.cards).filter(([,c])=>s.own(c,'result'));
  expect(alternate.length===46,'46 checkable follow-ups');
  for(const [k,c] of alternate){
    const l=s.fresh('de'),q={keys:[k],i:0,showChange:true,feedback:{ok:true},changeInput:''};
    s.recordCard(l,k,true,20);
    expect(s.checkChange(l,q,20)===null&&!q.showReason,'blank follow-up '+k);
    q.changeInput=String(c.result).replace('.',',').replace('-','−');
    expect(s.checkChange(l,q,20)&&l.skill[k].due===22,'no double promotion '+k);
    expect(s.checkChange(l,q,20)===null&&q.follow.length===1,'no duplicate check '+k);
    q.showReason=false;q.follow=[];q.changeInput=String(c.result+1);
    expect(!s.checkChange(l,q,20)&&l.skill[k].due===21,'repair tomorrow '+k);
    expect(!s.five(l,s.byId[c.id].area,[k],20).includes(k),'not immediately repeated '+k);
    expect(s.five(l,s.byId[c.id].area,[k],21)[0]===k,'due before new even after last round '+k);
  }
  const o={};
  s.grade(o,1,true,false,'en',false,100);
  expect(o.step===5&&s.nextDay(o,100)===107&&!s.job(o,106),'first solo');
  o.read=107;expect(!s.job(o,107)&&s.nextDay(o,107)===108,'read today');
  s.openJob(o,'en',108).draft='1';
  expect(s.openJob(o,'en',109).draft==='1','resume unchanged');
  expect(!s.grade(o,2,true,false,'en',true,109).credit,'cross-day');
  expect(!s.grade(o,2,true,false,'en',true,109),'no double score');
  expect(s.openJob(o,'en',110).slot===1,'repair after help');
  s.grade(o,1,true,false,'en',true,110);
  expect(s.nextDay(o,110)===130,'repair keeps schedule');
  s.openJob(o,'en',130);
  expect(!s.grade(o,3,true,false,'de',true,130).credit,'language change');
  s.openJob(o,'de',131);s.grade(o,1,true,false,'de',true,131);
  expect(s.openJob(o,'de',190).slot===4,'new day 90 task');
  expect(s.grade(o,4,true,false,'de',true,190).credit,'unaided');
  expect(o.checks.length===3&&s.nextDay(o,190)==null,'windows finished');
  const late={solo:2};
  expect(s.openJob(late,'en',192).slot===4,'no backlog');
  const ordinary={};
  s.grade(ordinary,1,true,true,'en',false,100);
  expect(ordinary.solo===undefined && ordinary.repair===101,'taught solo');
  expect(s.openJob(ordinary,'en',101).slot===1,'repeat familiar');
  s.grade(ordinary,1,true,false,'en',true,101);
  expect(s.nextDay(ordinary,101)===108,'independent repair');
  const q=Rush.create(0,true);
  for(let i=0;i<4;i++){q.input=String(q.q.v);q.ms+=1200;Rush.score(q);}
  expect(q.level===1&&q.best===4,'fast and accurate');
  const failed=q.q.expr;
  q.input='999999';Rush.score(q);Rush.next(q);
  for(let i=0;i<2;i++){q.input=String(q.q.v);q.ms+=1200;Rush.score(q);}
  expect(q.q.expr===failed,'delayed arithmetic repair');
  p.rush=q;
  expect(Store.safe(Store.portable(p)).rush.q.expr===failed,'backup round trip');
  for(const text of ['false','[]','{}','{"__proto__":{}}',JSON.stringify({...p,schema:0}),JSON.stringify({...p,rush:{...q,input:'invalid'}}),JSON.stringify({...p,items:{'19':{checks:[{day:12,offset:7}]}}}),JSON.stringify({...p,items:{'../x':{}}}),JSON.stringify({...p,quiz:{keys:['missing']}})]){
    let rejected=false;try{Store.safe(text);}catch(e){rejected=true;}
    expect(rejected,'invalid restore');
  }
  return n;
}
