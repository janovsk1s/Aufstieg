/* Manual lesson handoff. Full phone backups stay separate. */
(function(){
  'use strict';
  const format='flux.academy.1',beforeKey='flux.mobile.academy-undo.1';
  const fields=['pin','notes','visit','read','solo','repair','offset','guided','step','worked','lab','lastCheck','tries'];
  const has=Study.own;
  function expect(valid){if(!valid)throw Error('Invalid Academy file');}
  const keys=(d,names)=>{
    const o={};
    for(const k of names) if(has(d,k))o[k]=d[k];
    return o;
  };
  function pick(o){
    expect(Study.dict(o));
    const a=keys(o,fields);
    for(const k of ['a0','a1']){
      if(has(o,k)){
        expect(Study.dict(o[k]));
        a[k]=keys(o[k],['day','draft','hint','seen']);
      }
    }
    if(has(o,'open')){
      expect(Study.dict(o.open));
      a.open=keys(o.open,['slot','offset','day','shown','lang','draft','hint']);
    }
    if(has(o,'checks')){
      expect(Array.isArray(o.checks));
      a.checks=o.checks.map(c=>keys(c,['slot','day','offset','ok','help','credit','lang']));
    }
    return a;
  }
  function exportFile(p){
    const file={format,last:'',items:{}};
    for(const [id,o] of Object.entries(p.items)){
      const a=pick(o);
      // A quick card by itself must not overwrite work on a full lesson.
      if(Object.keys(a).some(k=>k!=='read'))file.items[id]=a;
    }
    if(p.last&&p.last.kind==='lesson'&&has(file.items,p.last.id))file.last=p.last.id;
    if(!Object.keys(file.items).length)return null;
    return JSON.stringify(file);
  }
  function read(d,p){
    expect(Study.dict(d)&&d.format===format&&Study.dict(d.items)&&typeof d.last==='string');
    const ids=Object.keys(d.items);
    expect(ids.length>0&&ids.length<=Study.book.length&&(!d.last||ids.includes(d.last)));
    const copy=Study.fresh(p.lang);
    let common=0;
    for(const id of ids){
      expect(has(Study.byId,id));
      const o=pick(d.items[id]);
      expect(Object.keys(o).length>0);
      // Store.safe below checks the review dates, attempts and completion flags.
      if(has(p.items,id)&&Object.keys(p.items[id]).some(k=>k!=='read'))common++;
      copy.items[id]=o;
    }
    const items=Store.safe(JSON.stringify(copy)).items;
    return {items,last:d.last,added:ids.length-common,common};
  }
  function merge(p,transfer,replace){
    const next=Object.assign({},p,{items:Object.assign({},p.items)});
    for(const [id,o] of Object.entries(transfer.items)){
      if(!replace&&has(p.items,id)&&Object.keys(p.items[id]).some(k=>k!=='read'))continue;
      next.items[id]=Object.assign({},o);
      // Keep same-day hints from the local quick practice in force.
      if(p.items[id]&&p.items[id].read>=Study.day())next.items[id].read=Study.day();
      if(id===transfer.last)next.last={kind:'lesson',id};
    }
    const validated=Store.safe(JSON.stringify(next));
    const previous=Study.fresh(p.lang);
    previous.last=p.last;
    previous.items=p.items;
    localStorage.setItem(beforeKey,Store.portable(previous));
    return validated;
  }
  function canUndo(){
    try{return !!localStorage.getItem(beforeKey);}catch(e){return false;}
  }
  function undo(p){
    const prev=Store.safe(localStorage.getItem(beforeKey));
    return Object.assign({},p,{last:prev.last,items:prev.items});
  }
  function clear(){
    try{localStorage.removeItem(beforeKey);}catch(e){}
  }
  window.Handoff={format,exportFile,read,merge,canUndo,undo,clear};
})();
