/* Compact SVG diagrams keep labels crisp on a phone with any pixel ratio. */
(function(){
  'use strict';
  const colors=['#55dcff','#d5ff32','#f3f7ff','#72889d','#ff8d72','#c0a3ff'];
  const paths={
    home:'M3 11 12 3l9 8v9h-6v-6H9v6H3z',
    book:'M12 6C9 4 5 4 2 5v14c3-1 7-1 10 1 3-2 7-2 10-1V5c-3-1-7-1-10 1v14',
    practice:'M13.5 2 4 14h6l-.6 8L20 9h-7z',
    settings:'M3 7h3m5 0h10M3 17h10m5 0h3M11 7a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0M18 17a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0',
    back:'M20 12H4m7-7-7 7 7 7', right:'M5 12h14m-6-6 6 6-6 6',chev:'m9 6 6 6-6 6',down:'m6 9 6 6 6-6',
    plus:'M4 12h16M12 4v16',minus:'M4 12h16',hide:'m6 6 12 12M6 18 18 6',
    ok:'m4 13 5 5L20 6',pin:'M6 3h12v18l-6-4-6 4z',
    search:'M18 10A7.5 7.5 0 1 1 3 10a7.5 7.5 0 1 1 15 0Zm-2 5 5 6',
    path:'M8 5a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0ZM21 19a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0ZM8 5h9a3.5 3.5 0 1 1 0 7H7a3.5 3.5 0 1 0 0 7h9',
    clock:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 7v5l3 2',
    refresh:'M4 10a8 8 0 1 1 1 7M4 4v6h6',
    edit:'m4 16 13-13 4 4L8 20l-5 1zM14 6l4 4',
    ma:'M3 20V4m0 16h18M6 15l4-5 4 3 7-9',
    calc:'M3 7h7M6.5 3.5v7M14 7h7M4 14l6 6m0-6-6 6m11-5h6m-6 4h6',
    de:'M4 4h16v16H4zM8 8h8m-8 4h8m-8 4h4',
    en:'M3 4h18v13H10l-6 4v-4H3zM7 10h.5m4.5 0h.5m4.5 0h.5',
    bw:'M3 20V10h5v10M10 20V4h5v16m2 0v-7h4v7M2 20h20',
    gr:'M2 18 8 4l6 14M5 13h6m4 3 2 2 5-7',
    lv:'M5 4h14M5 20l7-12 7 12m-11-4h8',
    mix:'M2 6h4c5 0 7 12 12 12h3M18 15l3 3-3 3M2 18h4c2 0 3-1 4-3m4-6c1-2 2-3 4-3h3m-3-3 3 3-3 3',
    flag:'M5 21V4c6-4 9 4 15 0v10c-6 4-9-4-15 0',
    pause:'M8 4v16m8-16v16',play:'M6 4v16l14-8z',
    export:'M12 3v12m-5-5 5 5 5-5M4 15v5h16v-5',
    import:'M12 15V3m-5 5 5-5 5 5M4 15v5h16v-5',
    erase:'M3 6h18M9 6V3h6v3m-10 0 1 15h12l1-15m-9 4v7m4-7v7',
    delete:'M21 5H8l-6 7 6 7h13zM11 9l6 6m0-6-6 6',
    audio:'M8 11V6a4 4 0 1 1 8 0v5a4 4 0 1 1-8 0ZM5 11a7 7 0 1 0 14 0m-7 7v4',
    help:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM9 9a3 3 0 1 1 4 3q-1 .4-1 2m0 3v.1',
    list:'M4 5h1m4 0h11M4 12h1m4 0h11m-16 7h1m4 0h11'
  };
  function icon(key,fill=false) {
    return '<svg class="icon" aria-hidden="true" focusable="false" viewBox="0 0 24 24" fill="'+(fill?'currentColor':'none')+'" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"><path d="'+(paths[key]||paths.right)+'"/></svg>';
  }
  function escapeHTML(s) {
    return String(s==null?'':s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'})[c]);
  }
  function plot(spec,index,en,title) {
    const [x0,y0,x1,y1]=spec.bounds;
    const [xs,ys]=spec.ticks, grid=xs.length+ys.length>0;
    let left=grid?35:13,top=14,w=356-left-16,h=220-top-(grid?31:14);
    if(spec.equal){
      const ratio=(x1-x0)/(y1-y0);
      const width=Math.min(w,h*ratio);
      left+=(w-width)/2;top+=(h-width/ratio)/2;w=width;h=w/ratio;
    }
    const X=x=>left+(x-x0)*w/(x1-x0), Y=y=>top+(y1-y)*h/(y1-y0);
    const xy=(x,y)=>X(x).toFixed(2)+','+Y(y).toFixed(2);
    let s='<svg viewBox="0 0 356 220" role="img" aria-label="'+escapeHTML(title)+'" xmlns="http://www.w3.org/2000/svg" fill="none" stroke-linecap="round" stroke-linejoin="round">';
    const label=(x,y,txt,col='#a9bed1',px=13)=>{
      txt=String(txt).replace(/-/g,'−');
      if(!en) txt=txt.replace(/\./g,',');
      const pad=txt.length*px*.28+2;
      s+='<text x="'+Math.max(pad,Math.min(356-pad,x))+'" y="'+(Math.max(9,Math.min(210,y))+px*.32)+'" text-anchor="middle" font-size="'+px+'" fill="'+col+'">'+escapeHTML(txt)+'</text>';
    };
    const stroke=(pts,c,size=1,attr='')=>{s+='<polyline points="'+pts+'" stroke="'+c+'" stroke-width="'+size+'" '+attr+'/>';};
    for (const x of xs) {
      stroke(xy(x,y0)+' '+xy(x,y1),x===0?'#52657c':'#283a50');
      label(X(x),Y(y0)+17,x);
    }
    for (const y of ys) {
      stroke(xy(x0,y)+' '+xy(x1,y),y===0?'#52657c':'#283a50');
      label(X(x0)-19,Y(y),y);
    }
    for(const mark of spec.base.concat(spec.states[index][5])){
      const [type,i,x,y,a,b,start]=mark;
      const col=colors[i],cx=X(x),cy=Y(y);
      if (type==='tag') label(cx,cy,a,col,13);
      if (type==='ring'||type==='dot') {
        s+='<circle cx="'+cx+'" cy="'+cy+'" r="5.9" fill="#101d2c"/><circle cx="'+cx+'" cy="'+cy+'" r="4" fill="'+(type==='dot'?col:'none')+'" stroke="'+col+'" stroke-width="1.8"/>';
      }
      if(type==='arc' && b) {
        const points=[];
        for(let j=0;j<=96;j++){
          const theta=(start+b*j/96)*Math.PI/180;
          points.push(xy(x+a*Math.cos(theta),y+a*Math.sin(theta)));
        }
        stroke(points.join(' '),col,2.4);
      }
      if (type==='bar') {
        const bx=X(a),by=Y(b);
        s+='<rect x="'+Math.min(cx,bx)+'" y="'+Math.min(cy,by)+'" width="'+Math.abs(cx-bx)+'" height="'+Math.abs(cy-by)+'" stroke="'+col+'" fill="'+col+'" fill-opacity=".45" stroke-width="1.4"/>';
      }
      if (type==='path'||type==='dash'||type==='fill'){
        const points=[];
        for(let j=2;j<mark.length;j+=2) points.push(xy(mark[j],mark[j+1]));
        if(type==='fill') s+='<polygon points="'+points.join(' ')+'" fill="'+col+'" fill-opacity=".26"/>';
        else if(type==='dash') stroke(points.join(' '),col,1.5,'stroke-dasharray="4.5 4"');
        else stroke(points.join(' '),col,i===3?1.5:2.55);
      }
    }
    return s+'</svg>';
  }
  window.Visual={plot,icon,esc:escapeHTML};
})();
