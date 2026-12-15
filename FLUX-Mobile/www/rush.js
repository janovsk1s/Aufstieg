/* Mental arithmetic is its own speed game. It never advances an Academy review. */
(function(){
  'use strict';
  function integer(a,b) { return a+Math.floor(Math.random()*(b-a+1)); }
  function any(a) { return a[integer(0,a.length-1)]; }
  const decks=[['+','−'],['+','−','×'],['+','−','×','÷'],['×','÷','±','%'],['−','×','÷','±','%','pair'],['×','÷','±','%','pair','net']];
  function generate(level) {
    const op=any(decks[level]), t=level;
    let a,b,v,expr,why,lesson,other;
    switch(op){
      case '+': {
        a=integer(3,[15,45,130][t]); b=integer(2,[8,36,95][t]);
        const bridge=Math.ceil(a/10)*10-a;
        v=a+b; expr=a+' + '+b; lesson='m1';
        why=bridge>0 && b>bridge ? a+' + '+bridge+' = '+(a+bridge)+'\n'+(a+bridge)+' + '+(b-bridge)+' = '+v
          : v+' − '+b+' = '+a;
        break;
      }
      case '−':
        b=integer(2,[9,38,86,125,249][t]); v=integer(2,[10,32,89,116,272][t]);
        a=b+v; expr=a+' − '+b; why=b+' + '+v+' = '+a;lesson='m1';break;
      case '±':
        a=integer(5,35*t); b=integer(5,40*t);
        if(integer(0,1) && a>b) [a,b]=[b,a];
        v=a-b; expr=a+' − '+b;
        why=v<0?'−('+b+' − '+a+') = −'+(-v):b+' + '+v+' = '+a; lesson='m2';break;
      case '×':
        a=integer(2,[0,9,12,19,32,49][t]); b=integer(2,[0,5,11,12,16,21][t]);
        v=a*b; expr=a+' × '+b; lesson='m3';
        other=a>=11?Math.floor(a/10)*10:Math.floor(a/2);
        why=other+' × '+b+' + '+(a-other)+' × '+b+'\n= '+other*b+' + '+((a-other)*b)+' = '+v;break;
      case '÷':
        b=integer(3,[0,0,10,12,17,24][t]); v=integer(2,[0,0,12,19,29,39][t]);
        a=b*v;expr=a+' ÷ '+b;why=b+' × '+v+' = '+a;lesson='m3';break;
      case '%': {
        const [part,total]=any(t===3?[[1,2],[1,4],[1,5],[1,10]]:[[3,4],[3,20],[7,20],[3,5],[1,8],[9,20],[7,10]]);
        b=integer(2,t*10);a=b*total;v=part*b;
        const percent=100*part/total;
        expr=percent+'% × '+a;
        why=percent+'% = '+part+'/'+total+'\n'+a+' ÷ '+total+' × '+part+' = '+v;lesson='4';break;
      }
      case 'pair': {
        a=integer(25,160);b=integer(3,14);other=integer(3,12);v=a+b*other;
        expr=a+' + '+b+' × '+other; why=b+' × '+other+' = '+b*other+'\n'+a+' + '+b*other+' = '+v;lesson='m3';break;
      }
      case 'net':
        a=integer(7,29);b=integer(2,8);v=a*(10-b);
        expr=10*a+' − '+10*b+'% × '+10*a;
        why=10*b+'% × '+10*a+' = '+a*b+'\n'+10*a+' − '+a*b+' = '+v;lesson='4';break;
    }
    return {expr:expr.replace('12.5%','12½%'),v,why:why.replace('12.5%','12½%'),lesson};
  }
  function create(level,timed) {
    const r={level,timed,budget:60000,ms:0,correct:0,n:0,streak:0,best:0,recent:[],fix:[],wrong:[],input:'',done:false,over:false};
    next(r);return r;
  }
  function next(r) {
    const i=r.fix.findIndex(f=>f.at<=r.n);
    let q;
    if(i>=0) q=r.fix.splice(i,1)[0].q;
    else for(let j=0;j<20;j++){
      q=generate(r.level);
      if(!r.recent.includes(q.expr)) break;
    }
    r.q=q;r.recent.push(q.expr);r.recent=r.recent.slice(-10);
    r.input='';r.over=false;r.start=r.ms;
  }
  function score(r) {
    if(r.over||r.done) return false;
    const ok=r.input===String(r.q.v);
    r.n++;
    if(ok){
      r.correct++;r.streak++;
      r.best=Math.max(r.best,r.streak);
      if(r.streak%4===0 && r.ms-r.start<=5500) r.level=Math.min(5,r.level+1);
      next(r);
    }else{
      r.streak=0;r.over=true;
      r.wrong.push({q:r.q,input:r.input});r.wrong=r.wrong.slice(-10);
      r.fix.push({q:r.q,at:r.n+2});
      if(r.n>=2 && (r.n-r.correct)*4>r.n) r.level=Math.max(0,r.level-1);
    }
    return ok;
  }
  window.Rush={create,next,generate,score};
})();
