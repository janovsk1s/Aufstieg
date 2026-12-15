() => {
  const d=FLUX_DATA, s=Study, issues=[];
  let screens=0,controls=0;
  const hit=key=>{
    const b=document.querySelector('[data-do="'+key+'"]');
    if(!b)throw Error(key+' missing in '+document.body.innerText.slice(0,250));
    b.click();
  };
  function field(id,text){
    const e=document.getElementById(id);
    e.value=text;e.dispatchEvent(new Event('input',{bubbles:true}));
  }
  function check(label){
    screens++;
    const problem=(what,o)=>{if(issues.length<12)issues.push([label,what,o?o.innerText.slice(0,80):'']);};
    if(document.documentElement.scrollWidth>innerWidth+1)problem('page scrolls sideways');
    const base=document.getElementById('overlay').hidden?document.getElementById('shell'):document.getElementById('overlay');
    for(const n of base.querySelectorAll('button,input,textarea,.panel,.lead,.info,.cap,.readout,h1,h2,h3,p')){
      const r=n.getBoundingClientRect();
      if(!r.width||!r.height)continue;
      if(r.left< -2||r.right>innerWidth+2)problem('outside screen',n);
      if(!/INPUT|TEXTAREA/.test(n.tagName)&&n.scrollWidth>n.clientWidth+3)problem('clipped content',n);
      if(n.tagName==='BUTTON'){
        controls++;
        if(r.height<43||r.width<43)problem('touch area '+r.width+'x'+r.height,n);
      }
    }
  }
  const pause=()=>Store.safe(localStorage.getItem('flux.mobile.study.1'));
  check('today');
  hit('tab:academy');check('academy');
  for(const a of s.areas){hit('area:'+a);check(a);hit('area:');}
  for(const id of s.book.map(r=>r.id)){
    field('search',id);
    hit('lesson:'+id);check(id+'/learn');
    hit('alt');check(id+'/explain');
    hit('path');check(id+'/path');hit('close');
    hit('step:1');check(id+'/lab');
    if(d.graphs[id]){
      for(let i=0;i<d.graphs[id].states.length;i++){
        field('slider',String(i));
        if(document.querySelector('#graph').innerHTML.includes('NaN'))throw Error('invalid plot '+id);
        check(id+'/graph/'+i);
      }
    }else{
      for(let i=0;i<3;i++){hit('contrast:'+i);check(id+'/compare/'+i);}
    }
    hit('step:2');for(let i=0;i<3;i++)hit('reveal');check(id+'/worked');
    const series=d.quiz[id].native||d.quiz[id][document.documentElement.lang];
    for(let i=0;i<2;i++){
      hit('step:'+(3+i));check(id+'/task/'+i);
      field('answer',series[i][1].split('~')[0]);hit('grade');
      if(!document.querySelector('.feedback.win'))throw Error('solution not accepted '+id);
      check(id+'/feedback/'+i);
    }
    hit('step:5');check(id+'/apply');
    field('notes', 'A <test> & </textarea> «ā»');
    const keys=Object.keys(d.cards).filter(k=>d.cards[k].id===id);
    if(keys.length){
      hit('one:'+keys[0]);check(id+'/case');hit('skipCard');check(id+'/case-feedback');
      if(document.querySelector('[data-do="showChange"]')){
        hit('showChange');check(id+'/changed-draft');
        const c=d.cards[keys[0]];
        if(Object.prototype.hasOwnProperty.call(c,'result')){
          const correct=Number(id)%2===0;
          field('changeValue',String(c.result+(correct?0:1)).replace('.',','));
          hit('checkChange');
          if(!document.querySelector('#changeResult.'+(correct?'win':'miss')))throw Error('wrong changed result '+id);
        }else hit('showReason');
        check(id+'/changed');
      }
      hit('nextCard');check(id+'/score');hit('back');
    }
    if(!document.querySelector('#notes')||document.getElementById('notes').value.indexOf('«ā»')<0)
      throw Error('notes lost '+id);
    hit('tab:academy');
  }
  hit('tab:practice');check('practice');
  for(const [a,rows] of Object.entries(d.sets)){
    hit('picker:'+a);check(a+'/workshops');
    for(let n=0;n<rows.length;n++){
      hit('work:'+a+':'+n);check(a+'/'+n);
      if(a==='en'){for(let i=0;i<3;i++)hit('follow');}
      else{hit('compare');if(a==='bw')hit('workReason');}
      check(a+'/'+n+'/worked');hit('back');
    }
    hit('back');
  }
  hit('startRush');check('rushConfig');hit('level:5');hit('run:free');check('rush');
  hit('pause');check('paused');hit('finishRush');check('end');
  hit('back');hit('settings');check('settings');
  document.querySelector('#textBackup > summary').click();check('text options');
  for(const key of ['copy:academy','copy:phone','paste']){
    hit(key);check(key);hit('close');
  }
  const profile=pause();
  if(Object.keys(profile.drafts).length!==73||Object.keys(profile.items).length!==147)throw Error('incomplete run');
  return {screens,controls,issues};
}