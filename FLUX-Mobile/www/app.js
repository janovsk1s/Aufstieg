/* FLUX Academy for phones. Plain HTML controls and one local profile. */
(function(){
  'use strict';
  const D=window.FLUX_DATA, S=Study, {icon,esc,plot}=Visual;
  const $=id=>document.getElementById(id);
  const el=$('screen'), nav=$('nav'), overlay=$('overlay');
  const native=location.host==='appassets.androidplatform.net' && location.pathname==='/assets/index.html';
  const installed=window.matchMedia('(display-mode: standalone)').matches||!!navigator.standalone;
  const views={home:homeView,academy:academyView,practice:practiceView,settings:settingsView,
    lesson:lessonView,quiz:quizView,rush:rushView,picker:pickerView,work:workView};
  let p=Store.load(), route={page:'home'},trail=[],toastTimer=0;
  let backup=null,transfer=null,dialogFocus=null,lastTick=0,onClock=false,stable=true,swReady=false;
  const en=()=>p.lang==='en';
  const t=(de,english)=>en()?english:de;
  const name=a=>a==='mix'?t('Gemischt','Mixed'):S.names[a][+en()];
  const lesson=id=>S.byId[id].lesson||S.byId[id][p.lang];
  const title=id=>lesson(id)[0];
  const sample=id=>S.byId[id].ex||S.byId[id]['ex_'+p.lang];
  const question=(id,n)=>(D.quiz[id].native||D.quiz[id][p.lang])[n];
  const item=id=>p.items[id]||(p.items[id]={});
  const dates=n=>{
    const d=new Date(86400000*n);
    return d.toLocaleDateString(en()?'en-GB':'de-AT',{day:'numeric', month:'short',timeZone:'UTC'});
  };
  const nfmt=x=>String(x).replace('-','−').replace('.',en()?'.':',');
  const duration=ms=>Math.floor(Math.ceil(ms/1000)/60)+':'+String(Math.ceil(ms/1000)%60).padStart(2,'0');
  const percent=(hits,n)=>n?Math.round(hits/n*100)+'%':'—';
  const words=s=>s.trim()?s.trim().split(/\s+/).length:0;
  const btn=(action,body,cls='',attrs='')=>'<button type="button" class="'+cls+'" data-do="'+esc(action)+'" '+attrs+'>'+body+'</button>';
  const ib=(action,k,desc,cls='',fill=false)=>btn(action,icon(k,fill),'square '+cls,'aria-label="'+esc(desc)+'" title="'+esc(desc)+'"');
  const primary=(action,txt,k='right',cls='')=>btn(action,esc(txt)+(k?icon(k):''),'action '+cls);
  const secondary=(action,txt,k='')=>btn(action,(k?icon(k):'')+esc(txt),'secondary');
  const cap=txt=>'<div class="cap">'+esc(txt)+'</div>';
  const h=(txt,level=1)=>'<h'+level+'>'+esc(txt)+'</h'+level+'>';
  const copy=(txt,cls='')=>'<p class="'+cls+'">'+esc(txt)+'</p>';
  const empty=(what,why)=>'<div class="empty">'+icon('book')+h(what,3)+copy(why,'dim')+'</div>';
  const info=(title,body,cls='')=>'<section class="info '+cls+'">'+cap(title)+copy(body)+'</section>';
  const row=(action,k,label,sub='',color='',extra='')=>btn(action,
    '<span class="badge '+color+'">'+icon(k)+'</span><span class="rowtext"><b>'+esc(label)+'</b>'+
    (sub?'<small>'+esc(sub)+'</small>':'')+'</span>'+extra+icon('chev'),'row');
  const brand=()=>'<div class="brand"><img src="flux.svg" width="38" height="38" alt="">FLUX</div>';
  const back=()=>ib('back','back',t('Zurück','Back'));
  const top=(label,more='',iconBack=true)=>'<header class="top">'+(iconBack?back():'')+
    '<div class="toplabel">'+esc(label)+'</div>'+more+'</header>';
  const group=(txt,aside='')=>'<div class="group">'+h(txt,2)+aside+'</div>';
  const bar=(n,max,cls='')=>'<div class="bar '+cls+'" aria-hidden="true"><i style="width:'+Math.min(100,n/Math.max(1,max)*100)+'%"></i></div>';
  const spaced=(body)=>'<div class="spaced">'+body+'</div>';
  const section=(body,cl='')=>'<section class="panel '+cl+'">'+body+'</section>';
  const fieldLabel=(id,s)=>'<label class="fieldlabel" for="'+id+'">'+esc(s)+'</label>';
  function persist(){
    const ok=Store.save(p);
    if(!ok&&stable) tell(t('Gerätespeicher nicht verfügbar. Bitte Backup sichern.','Local storage unavailable. Export a backup.'));
    stable=ok;
    document.body.classList.toggle('unsaved',!ok);
    return ok;
  }
  function tell(message){
    clearTimeout(toastTimer);
    $('toast').textContent=message;
    $('toast').classList.add('visible');
    toastTimer=setTimeout(()=>$('toast').classList.remove('visible'),2700);
  }
  function dialog(title,body){
    dialogFocus=document.activeElement;
    overlay.innerHTML='<section role="dialog" aria-modal="true" aria-labelledby="modalHeading" class="modal">'+
      '<div class="group"><h2 id="modalHeading">'+esc(title)+'</h2>'+ib('close','hide',t('Schließen','Close'))+'</div>'+body+'</section>';
    overlay.hidden=false;
    document.body.classList.add('locked');
    $('shell').setAttribute('inert','');
    overlay.querySelector('button').focus({preventScroll:true});
  }
  function dismiss(){
    overlay.hidden=true;overlay.innerHTML='';document.body.classList.remove('locked');
    $('shell').removeAttribute('inert');
    if(dialogFocus&&dialogFocus.isConnected)dialogFocus.focus({preventScroll:true});
    dialogFocus=null;
  }
  function tabs(){
    const show=['home','academy','practice'].includes(route.page);
    nav.hidden=!show;
    nav.innerHTML=show?['home','academy','practice'].map((k,i)=>btn('tab:'+k,icon(['home','book','practice'][i])+
      '<span>'+[t('Heute','Today'),'Academy',t('Üben','Practice')][i]+'</span>',route.page===k?'active':'',
      route.page===k?'aria-current="page"':'')).join(''):'';
    el.classList.toggle('withnav',show);
  }
  function draw(keep=false){
    const y=keep?window.scrollY:0;
    document.documentElement.lang=p.lang;
    document.body.classList.toggle('still',p.quiet);
    document.body.dataset.view=route.page;
    // Returning from a prerequisite or a linked lesson also updates the resume target.
    if(route.page==='lesson')p.last={kind:'lesson',id:route.id};
    if(route.page==='work')p.last={kind:'work',area:route.area,n:route.n};
    el.innerHTML=views[route.page]();
    tabs();
    window.scrollTo(0,y);
    if($('graph')) updatePlot();
    if($('results')) refreshList();
    persist();
  }
  function go(r,replace=false){
    pauseTime();
    if(!overlay.hidden)dismiss();
    if(!replace){
      route.y=window.scrollY;
      trail.push(route);
      if(trail.length>35)trail.shift();
    }
    route=r;draw();
  }
  function tab(k){
    pauseTime();
    if(!overlay.hidden)dismiss();
    trail=[];route={page:k};
    draw();
  }
  function goBack(){
    if(!overlay.hidden){dismiss();return true;}
    if(route.page==='rush'&&onClock){pauseTime();draw();return true;}
    if(route.page==='academy'&&(route.area||route.query)){
      route.area='';route.query='';draw();return true;
    }
    if(trail.length) {
      pauseTime();route=trail.pop();
      if(route.page==='lesson' && route.check && !item(route.id).open && !route.feedback) {
        route.check=false;route.step=item(route.id).step||0;
      }
      draw();
      window.scrollTo(0,route.y||0);return true;
    }
    if(route.page!=='home'){tab('home');return true;}
    return false;
  }
  window.fluxBack=goBack;

  function resumeName(){
    if(p.last&&p.last.kind==='lesson') return title(p.last.id);
    if(p.last&&p.last.kind==='work')return D.sets[p.last.area][p.last.n].title;
    return '';
  }
  function resume(){
    if(!p.last)return tab('academy');
    if(p.last.kind==='work') openWork(p.last.area,p.last.n);
    else openLesson(p.last.id);
  }
  function homeView(){
    const due=S.queue(p),a=S.dailyStat(p);
    const q=p.quiz,doing=q&&q.i<q.keys.length;
    const pending=due.length>0;
    const label=doing?name(q.area)+'  /  '+(q.i+1)+' '+t('von','of')+' '+q.keys.length
      :pending?t('Ohne Hilfe erinnern','Try from memory'):t('Kurze Runde','Quick session');
    const headline=doing?t('Weitermachen','Pick up here'):pending?t('Wiederholen','Review time'):t('Fünf am Tag','Daily five');
    const message=doing?t('Deine angefangene Runde ist gespeichert.','Your current round is saved.')
      :pending?(due.length===1?t('Eine Lektion ist heute fällig.', 'One lesson is due today.'):due.length+t(' Lektionen sind fällig.',' lessons are due.'))
      :t('Fünf kurze Aufgaben im Mix.','Five quick questions across subjects.');
    const start=doing?'continueQuiz':pending?'lesson:'+due[0]:'quiz:mix';
    const action=doing?t('Fortsetzen','Resume'):pending?t('Jetzt abrufen','Start review'):t('Runde starten','Start round');
    const last=resumeName();
    const extra=p.rush&&!p.rush.done;
    const intro=!last&&!doing&&!pending&&!a.n&&!a.steps;
    return '<header class="top homebrand">'+brand()+ib('settings','settings',t('Einstellungen','Settings'))+'</header>'+
      '<section class="hero'+(intro?' intro':'')+'">'+
      '<div class="heroText">'+cap(label)+h(headline)+copy(message)+'</div>'+primary(start,action)+'</section>'+
      (last&&!pending?group(t('Weiterlernen','Continue'))+section(row('resume',p.last.kind==='work'?'edit':'book',last,
        p.last.kind==='work'?t('Entwurf','Your draft'):name(S.byId[p.last.id].area),'ice'),'rows'):'')+
      group(t('Schnellstart','Quick start'))+
      section((pending?row('due','clock',t('Alle Wiederholungen','All reviews'),due.length+t(' fällig',' due'),'mint'):
        row('tab:academy','book',t('Thema finden','Find a lesson'),t('147 Lektionen in 6 Bereichen','147 lessons in 6 subjects'),'ice'))+
        row(extra?'continueRush':'startRush','practice','Math Rush',extra?t('Pausierte Runde','Paused round'):t('Kopfrechnen · 60 Sek. oder frei','Mental maths · 60s or untimed'),'sun')+
        (pending&&!doing?row('quiz:mix','mix',t('Fünf am Tag','Daily five'),t('Kurze Aufgaben im Mix','A short mix of subjects'),'violet'):''),
        'rows')+
      (a.n||a.steps?'<section class="daily">'+cap(t('Heute','Today'))+
        (a.n?'<strong>'+a.hits+' / '+a.n+' '+t('richtig','correct')+'</strong>':'')+
        (a.steps?'<span>'+a.steps+' '+(a.steps===1?t('Lernaufgabe','lesson attempt'):t('Lernaufgaben','lesson attempts'))+'</span>':'')+'</section>':'');
  }
  function academyView(){
    const due=S.queue(p).length;
    return '<header class="top">'+h('Academy')+ib('settings','settings',t('Einstellungen','Settings'))+'</header>'+
      '<div class="find">'+icon('search')+'<input autocomplete="off" type="search" autocorrect="off" spellcheck="false" id="search" maxlength="80" aria-label="'+
      t('Lektion suchen','Find a lesson')+'" placeholder="'+t('Thema suchen, z. B. Steigung','Search topics, e.g. slope')+'" value="'+esc(route.query||'')+'"></div>'+
      '<div class="chips" id="filters">'+['saved','due'].map((k,i)=>btn('area:'+k,icon(i?'clock':'pin')+
       (i?t('Fällig','Due')+' · '+due:t('Gemerkt','Saved')),'chip'+(route.area===k?' selected':''),'aria-pressed="'+(route.area===k)+'"')).join('')+
      (route.area?btn('area:',t('Alle','All')+icon('hide'),'chip'):'')+'</div><div id="results"></div>';
  }
  function lessonRow(id,descr=''){
    const a=S.byId[id].area,o=p.items[id]||{},d=S.job(o);
    const status=descr||(d?t('Heute fällig','Due today'):o.solo!=null?t('Allein gelöst','Solved solo'):
      o.visit?t('Angefangen','In progress'):o.pin?t('Gemerkt','Saved'):id.match(/^[mdevb]/)?t('Grundlage','Foundation'):name(a));
    return row('lesson:'+id,a,title(id),status,'s-'+a,o.pin?icon('pin',true):'');
  }
  function refreshList(){
    const area=route.area||'',query=route.query||'',matches=S.search(query,area,p);
    route.matches=matches;
    if(!query.trim()&&!area){
      $('results').innerHTML=group(t('Bereiche','Subjects'),'<small>147 '+t('Lektionen','lessons')+'</small>')+
        section(S.areas.map(a=>row('area:'+a,a,a==='gr'?t('Deutsch C1–C2','German C1–C2'):a==='lv'?'Latviešu C1':name(a),
          S.book.filter(r=>r.area===a).length+' '+t('Lektionen','lessons'),'s-'+a)).join(''),'rows');
      return;
    }
    const label=S.areas.includes(area)?name(area):area==='due'?t('Fällig','Due'):area==='saved'?t('Gemerkt','Saved'):t('Ergebnisse','Results');
    $('results').innerHTML=group(label,'<small>'+matches.length+' '+t('Treffer',matches.length===1?'match':'matches')+'</small>')+
      (matches.length?section(matches.map(k=>lessonRow(k)).join(''),'rows'):
        empty(area==='due'?t('Alles erledigt','All caught up'):area==='saved'?t('Keine passenden Lesezeichen','No matching bookmarks'):t('Kein Ergebnis','No matches'),
          area==='saved'?t('Merke dir in einer Lektion ein Thema.','Use the bookmark button in a lesson.'):
          area==='due'?t('Deine nächsten Wiederholungen stehen hier.','Reviews will appear here when they are due.'):
          t('Versuche einen Begriff wie „Skonto“.','Try “slope”, “Konjunktiv” or “galotne”.')));
  }

  // A lesson opens its due question before any answer-bearing material.
  function stages(){
    return en()?['Learn','Explore','Example','Guided','Solo','Apply']:['Verstehen','Entdecken','Beispiel','Mit Hilfe','Allein','Anwenden'];
  }
  function openLesson(id,replace=false,step=null){
    if(!S.own(S.byId,id))return;
    const o=item(id);
    const check=S.openJob(o,S.studyLang(id,p));
    o.visit=S.day();
    const next=step==null?(o.step||0):step;
    const r={page:'lesson',id,step:check?4:next,check:!!check};
    if(!check) prepareStep(r,next);
    go(r,replace);
  }
  function prepareStep(r,n){
    const o=item(r.id);
    o.step=n;r.step=n;r.feedback=null;r.retry=false;r.alt=false;r.check=false;r.worked=o.worked||0;
    if(n<=2) o.read=S.day();
    if(n===3||n===4){
      const k='a'+(n-3);
      if(!o[k])o[k]={day:S.day(),draft:'',hint:n===3};
      if(o[k].day!==S.day()) {
        o[k]={day:S.day(),draft:o[k].draft||'',hint:n===3,seen:!!o[k].draft};
      }
    }
  }
  function step(n){
    if(!overlay.hidden)dismiss();
    const o=item(route.id);
    if(route.check&&o.open){
      S.grade(o,o.open.slot,false,true,S.studyLang(route.id,p),true);
      tell(t('Als Übung gespeichert. Morgen erneut versuchen.','Saved as practice. Try again tomorrow.'));
    }
    prepareStep(route,n);draw();
  }
  function lessonView(){
    const id=route.id,r=S.byId[id],o=item(id),x=lesson(id),n=route.step;
    const header=top(name(r.area),
      (route.check?'':ib('path','path',t('Lernpfad','Learning path')))+
      ib('pin','pin',o.pin?t('Lesezeichen entfernen','Unsave lesson'):t('Merken','Save lesson'),o.pin?'pinned':'',!!o.pin));
    const label=route.check?t('Wiederholung','Review'):stages()[n];
    const sw=route.check?'<div class="overline">'+icon('clock')+label+'</div>':
      btn('stages','<span>'+String(n+1).padStart(2,'0')+' / 06</span><b>'+label+'</b>'+icon('down'),'stageHead')+
      '<div class="stepbar" aria-hidden="true">'+stages().map((t,i)=>'<i class="'+(i===n?'current':i<n?'past':'')+'"></i>').join('')+'</div>';
    let body;
    if(n===0){
      body=copy(x[1],'lead')+copy(route.alt?x[4]:x[2],'concept')+
        secondary('alt',route.alt?t('Erste Erklärung','First explanation'):t('Anders erklären','Explain another way'),'refresh')+
        info(t('Merksatz','Remember'),x[3],'rule')+info(t('Stolperstelle','Watch out'),x[5],'trap')+
        (r.prev.length?secondary('path',t('Was brauche ich dafür?','What comes first?'),'path'):'')+
        primary('step:1',t('Ausprobieren','Explore it'));
    }else if(n===1) body=explore(r,o);
    else if(n===2){
      const ex=sample(id),shown=o.worked||0;
      body=copy(ex[0],'lead')+ex.slice(1,shown+1).map((text,i)=>'<div class="worked"><span>'+(i+1)+'</span>'+copy(text)+'</div>').join('')+
        (shown<3?copy(t('Was wäre dein nächster Schritt?','What would you do next?'),'dim')+
        primary('reveal',t('Schritt zeigen','Reveal step')+' '+(shown+1)+' / 3'):
        primary('step:3',t('Mit Hilfe üben','Try with a hint')))+
        (shown?secondary('rewind',t('Schritte ausblenden','Hide steps'),'refresh'):'');
    }else if(n===3||n===4) body=exerciseView();
    else {
      const next=r.next.find(k=>S.byId[k].area===r.area&&itemView(k).solo==null)||
        (S.book.find(b=>b.index>r.index&&b.area===r.area&&itemView(b.id).solo==null)||{}).id;
      const direct=Object.keys(D.cards).find(k=>D.cards[k].id===id);
      const when=S.nextDay(o);
      const count=(o.checks||[]).filter(a=>a.credit).length;
      body=copy(sample(id)[4],'lead')+
        fieldLabel('notes',t('Deine Lösung','Your working'))+textarea('notes',o.notes||'',t('Erkläre deinen Weg …','Explain your reasoning…'))+
        languageKeys(id,'notes')+copy(t('Automatisch auf diesem Gerät gespeichert. Prüfe deinen Lösungsweg selbst.','Saved on this device. Review your own reasoning.'),'dim small')+
        (o.solo!=null||when!=null?section(cap(t('Ohne Hilfe erinnert','Independent recall'))+
        h(count+' / 3',2)+(when!=null?copy(t('Nächster Versuch am ','Next check on ')+dates(when),'dim'):copy(t('Alle drei Zeitfenster sind vorbei.','All three review windows have passed.'),'dim')),'progressCard'):'')+
        (direct?primary('one:'+direct,t('Praxisfall lösen','Try a practice case')):primary('startArea:'+r.area,t('Fach üben','Practise this subject')))+
        (next?secondary('nextlesson:'+next,t('Weiter mit ','Next up · ')+title(next),'right'):'')+
        secondary('tab:academy',t('Zur Academy','Back to Academy'),'book');
    }
    const topic=r.area==='ma'&&en()?r.topicEn:r.topic;
    return header+sw+'<article class="lesson s-'+r.area+'">'+
      (n===0&&topic?cap(topic):'')+h(x[0],n===3||n===4?2:1)+body+'</article>';
  }
  function itemView(id){return p.items[id]||{};}
  function pathView(){
    const r=S.byId[route.id];
    dialog(t('Lernpfad','Learning path'),
      copy(title(r.id),'lead')+group(t('Zuerst verstehen','Before this'))+
      (r.prev.length?section(r.prev.map(k=>lessonRow(k)).join(''),'rows'):copy(t('Hier kannst du einsteigen.','You can start here.'),'dim'))+
      group(t('Darauf aufbauen','After this'))+
      (r.next.length?section(r.next.map(k=>lessonRow(k)).join(''),'rows'):copy(t('Nutze die Anwendung für einen eigenen Fall.','Use Apply for a real situation.'),'dim'))+
      secondary('close',t('Zurück zur Lektion','Back to lesson')));
  }
  function explore(r,o){
    if(r.lab){
      const j=o.lab,choices=[0,1,2].map(i=>btn('contrast:'+i,'<b>'+String.fromCharCode(i+65)+'</b><span>'+
        esc(r.lab[1+i*2])+'</span>','choice'+(j===i?' picked':''),'aria-pressed="'+(j===i)+'"'));
      return copy(r.lab[0],'lead')+spaced(choices.join(''))+
        (j!=null?info(t('Wirkung','What changes'),r.lab[2+j*2],'rule'):
          copy(t('Wähle eine Variante und vergleiche die Wirkung.','Choose a version and compare the effect.'),'dim'))+
        primary('step:2',t('Beispiel ansehen','Worked example'));
    }
    const spec=D.graphs[r.id],pos=o.lab==null?spec.start:o.lab;
    return section('<div id="graph"></div>'+
      '<div class="parameter"><label for="slider">'+esc(spec.label[+en()])+'</label><output id="value" for="slider"></output></div>'+
      '<div class="slider">'+ib('shift:-1','minus',t('Weniger','Decrease'))+
      '<input id="slider" type="range" min="0" max="'+(spec.states.length-1)+'" step="1" value="'+pos+'">'+
      ib('shift:1','plus',t('Mehr','Increase'))+'</div>','plot')+
      '<div class="readout"><b id="formula"></b><p id="observe"></p></div>'+
      primary('step:2',t('Beispiel ansehen','Worked example'))+secondary('resetGraph',t('Zurücksetzen','Reset graph'),'refresh');
  }
  function updatePlot(){
    const id=route.id,spec=D.graphs[id],i=+$('slider').value,l=+en(),a=spec.states[i];
    $('graph').innerHTML=plot(spec,i,en(),title(id)+' · '+a[3+l]);
    $('value').textContent=en()?a[0]:String(a[0]).replace('.',',');
    $('slider').setAttribute('aria-valuetext',$('value').textContent);
    $('formula').textContent=a[1+l];$('observe').textContent=a[3+l];
    el.querySelector('[data-do="shift:-1"]').disabled=i===0;
    el.querySelector('[data-do="shift:1"]').disabled=i===spec.states.length-1;
  }
  function responseData(){
    const o=item(route.id);
    if(route.retry) return route.retry;
    return route.check?o.open:o['a'+(route.step-3)];
  }
  function attemptSlot(){
    return route.check?(route.slot||item(route.id).open.slot):route.step-3;
  }
  function textarea(id,value,placeholder,max=12000,cls=''){
    return '<textarea id="'+id+'" class="'+cls+'" rows="5" spellcheck="false" autocorrect="off" autocomplete="off" maxlength="'+max+'" placeholder="'+
      esc(placeholder)+'">'+esc(value)+'</textarea>';
  }
  function languageKeys(id,target){
    const lang=id==='lv'||id==='de'?id:S.studyLang(id,p);
    const letters=lang==='lv'?'āčēģīķļņšūž':lang==='de'?'äöüß„“':'';
    if(!letters)return '';
    return '<div class="letters" data-for="'+target+'">'+
      (lang==='lv'?btn('upper','⇧','letter','aria-label="'+t('Großbuchstaben','Uppercase')+'" aria-pressed="false"'):'')+
      letters.split('').map(c=>btn('insert:'+c,c,'letter')).join('')+'</div>';
  }
  function answerField(id,typed,numeric=false,isEdit=false,key='answer',label=''){
    const prompt=label||(numeric?t('Deine Zahl','Your number'):t('Deine Antwort','Your answer'));
    const a=fieldLabel(key,prompt)+(isEdit?textarea('answer',typed,prompt,250,'short'):
      '<input type="text" id="'+key+'" autocomplete="off" spellcheck="false" autocapitalize="off" autocorrect="off" enterkeyhint="done" maxlength="250" inputmode="'+
      (numeric?'decimal':'text')+'" value="'+esc(typed)+'" placeholder="'+(numeric?'0':t('Antwort eingeben','Type your answer'))+'">');
    return a+(numeric?'<div class="letters nums" data-for="'+key+'">'+
      btn('sign','±','letter','aria-label="'+t('Vorzeichen wechseln','Change sign')+'"')+
      btn('decimal',en()?'.':',','letter','aria-label="'+t('Komma','Decimal point')+'"')+'</div>':languageKeys(id,'answer'));
  }
  function correction(ok,right,why,mine,extra='',aided=false){
    const label=ok?(aided?t('Mit Hilfe gelöst','Solved with help'):t('Richtig','Correct')):t('Schau noch einmal hin','Take another look');
    return '<section id="response" tabindex="-1" class="feedback '+(ok?'win':'miss')+'">'+
      '<div class="result">'+icon(ok?'ok':'refresh')+esc(label)+'</div>'+
      (mine&&!ok?copy(t('Deine Antwort · ','Your answer · ')+mine,'dim small'):'')+
      h(right,3)+copy(why)+extra+'</section>';
  }
  function exerciseView(){
    const id=route.id,n=attemptSlot(),q=question(id,n),f=route.feedback;
    const label=n===1&&route.check?t('Noch einmal ohne Hilfe','One more try without help'):n>=2?t('Tag ','Day ')+[7,30,90][n-2]:null;
    let body=(label?cap(label):'')+copy(q[0],'lead');
    if(!f){
      const a=responseData();
      return body+(a.hint?info(t('Hinweis','Hint'),lesson(id)[3],'rule'):'')+
        answerField(id,a.draft,S.numeric(q[1]))+
        primary('grade',t('Prüfen','Check answer'),'ok')+
        '<div class="pair">'+(!a.hint?secondary('hint',t('Hinweis','Hint'),'help'):'')+
        secondary('solution',t('Lösung zeigen','Reveal answer'))+'</div>'+
        (route.check?secondary('step:0',t('Mit Erklärung üben','Study with help'),'book'):'');
    }
    const right=q[1].split('~')[0],when=S.nextDay(item(id));
    const extra=f.practice?copy(t('Dieser Versuch zählt als Übung.','Recorded as practice.'),'small dim'):'';
    body+=correction(f.ok,S.numeric(right)?nfmt(right):right,q[2],f.mine,extra,f.aided);
    if(when!=null&&route.step===4) body+=copy(t('Wiederholen am ','Next review on ')+dates(when),'dim small');
    if(!f.ok)body+=primary('retry',t('Noch einmal','Retry'),'refresh');
    else if(route.check)body+=primary('nextDue',S.queue(p).length?t('Nächste Wiederholung','Next review'):t('Fertig','Done'));
    else body+=primary('step:'+(route.step+1),n===0?t('Allein versuchen','Try solo'):t('Anwenden','Apply it'));
    return body+secondary('step:0',t('Lektion lesen','Read lesson'),'book');
  }
  function submitLesson(reveal){
    if(route.feedback)return;
    const id=route.id,n=attemptSlot(),a=responseData(),mine=a.draft.trim();
    if(!mine&&!reveal){tell(t('Gib deine Antwort ein.','Enter an answer first.'));$('answer').focus();return;}
    const ok=!reveal&&S.matches(id,question(id,n)[1],mine);
    let aided=Boolean(a.hint||a.seen||route.retry||reveal||(a.day&&a.day!==S.day()));
    if(!route.retry){
      const o=item(id);
      const grade=S.grade(o,n,ok,aided,S.studyLang(id,p),route.check);
      if(!grade)return;
      aided=grade.help;
      if(!route.check)o['a'+n]={day:S.day(),draft:'',hint:n===0,seen:true};
      S.dailyStat(p).steps++;
    }
    route.slot=n;route.feedback={ok,mine,aided,practice:!!aided&&n!==0};
    draw();focusFeedback();
  }
  function focusFeedback(){
    const response=$('response');
    if(!response)return;
    response.focus({preventScroll:true});
    if(response.getBoundingClientRect().bottom>window.innerHeight-110)response.scrollIntoView({block:'start'});
  }

  // Short sessions use different material from the delayed Academy checks.
  function practiceView(){
    const q=p.quiz,doing=q&&q.i<q.keys.length;
    return top(t('Üben','Practice'),ib('settings','settings',t('Einstellungen','Settings')),false)+
      (doing?section(row('continueQuiz','play',t('Runde fortsetzen','Resume round'),name(q.area)+' · '+(q.i+1)+' / '+q.keys.length,'sun'),'rows'):'')+
      group(t('Kurze Runde','Quick session'))+section(
        row('quiz:mix','mix',t('Fünf am Tag','Daily five'),t('Fächer mischen','Mix subjects'),'ice')+
        row('subjectChoice','book',t('Ein Fach üben','Focus on a subject'),t('Bis zu fünf Aufgaben','Up to five questions'),'mint')+
        row(p.rush&&!p.rush.done?'continueRush':'startRush','practice','Math Rush',p.rush&&!p.rush.done?t('Fortsetzen','Resume'):t('60 Sek. oder ohne Uhr','60s or untimed'),'sun'),'rows')+
      group(t('Vertiefen','Go deeper'))+section(
        row('picker:de','edit',t('Deutsch schreiben','German writing'),t('8 Schreibaufträge · C1–C2','8 writing tasks · C1–C2'),'s-gr')+
        row('picker:lv','lv','Latviešu valoda','10 rakstīšanas uzdevumi · C1','s-lv')+
        row('picker:en','audio',t('Englisch sprechen','English speaking'),t('10 Kurzvorträge · B2','10 short talks · B2'),'s-en')+
        row('picker:bw','bw',t('BWRW-Fälle','Business cases'),t('45 Fälle mit Änderungen','45 cases with a twist'),'s-bw'),'rows')+
      copy(t('In der Academy findest du die Grundlagen zu jedem Fach.','Find the foundations for every subject in Academy.'),'small dim');
  }
  function subjectChoice(){
    dialog(t('Fach wählen','Choose a subject'),section(S.areas.map(a=>row('quiz:'+a,a,a==='gr'?t('Grammatik C1–C2','Grammar C1–C2'):name(a),
      a==='gr'||a==='lv'?t('Selbst formulieren','Type a correction'):t('Mit verändertem Fall','With a changed case'),'s-'+a)).join(''),'rows'));
  }
  function beginQuiz(area,key='',agreed=false){
    if(!agreed&&p.quiz&&p.quiz.i<p.quiz.keys.length){
      if(!overlay.hidden)dismiss();
      dialog(t('Runde wechseln?','Switch rounds?'),copy(t('Deine bisherigen Ergebnisse bleiben. Die offene Frage wird ersetzt.',
        'Your recorded answers will stay. The unfinished question will be replaced.'))+
        primary('continueQuiz',t('Alte Runde fortsetzen','Resume round'))+
        secondary('replace:'+area+':'+key,t('Neue Runde starten','Start new round')));
      return;
    }
    const keys=key?[key]:S.five(p,area,p.quiz?p.quiz.keys:[]);
    if(!keys.length) {
      if(!overlay.hidden)dismiss();
      dialog(t('Erst wiederholen','Review first'),copy(t('Diese Themen sind heute fällig. Probiere sie zuerst ohne Hilfe.',
        'These topics are due today. Try them from memory first.'))+primary('due',t('Zur Wiederholung','Open reviews')));
      return;
    }
    p.quiz={keys,area,i:0,hits:0,wrong:[]};newCard();
    go({page:'quiz'},route.page==='quiz');
  }
  function newCard(){
    const q=p.quiz,k=q.keys[q.i];
    q.order=S.shuffle([0,1,2]);q.change='';q.changeInput='';q.showChange=false;q.showReason=false;q.feedback=null;
    q.input=k&&D.cards[k].type==='edit'?D.cards[k].native.text:'';
  }
  function quizView(){
    const q=p.quiz;
    if(!q)return backFor('practice');
    const k=q.keys[q.i];
    if(!k) return quizSummary(q);
    const card=D.cards[k],c=S.cardInput(p,k),o=q.feedback,id=card.id,a=S.byId[id].area;
    let s=top(name(a),'<b class="position">'+(q.i+1)+' / '+q.keys.length+'</b>')+
      bar(q.i+(o?1:0),q.keys.length)+'<section class="question s-'+a+'">'+
      cap(card.type==='number'?t('Nur die Zahl','Number only'):card.type==='choice'?t('Eine Antwort','Choose one'):
        card.type==='word'?t('Passende Form','Complete the gap'):t('Text überarbeiten','Edit the text'))+
      h(c.prompt,2)+(c.text?copy(c.text,'quoted'):'');
    if(!o){
      if(card.type==='choice') s+=spaced(q.order.map((v,n)=>btn('pick:'+v,'<b>'+String.fromCharCode(65+n)+'</b><span>'+esc(c.options[v])+'</span>','choice')).join(''));
      else s+=answerField(id,q.input,card.type==='number',card.type==='edit')+primary('submitCard',t('Prüfen','Check answer'),'ok');
      s+=secondary('skipCard',t('Lösung zeigen','Reveal answer'),'help');
    }else{
      const answer=c.options?c.options[0]:c.answers[0];
      const mine=o.pick>=0?c.options[o.pick]:q.input;
      const why=c.options?c.why[0]:c.why;
      const detail=o.pick>0?copy(c.why[o.pick],'small dim'):'';
      s+=correction(o.ok,answer,why,mine,detail);
      if(card.type==='edit'&&!o.ok) s+=copy(t('Verglichen wird die vorgegebene Umformung. Andere Formulierungen können sinnvoll sein.',
        'This checks the requested wording. Other phrasings may also be meaningful.'),'small dim');
      if(!q.showChange) s+=primary('nextCard',q.i+1===q.keys.length?t('Ergebnis','See results'):t('Nächste Aufgabe','Next question'));
      s+=secondary('lesson:'+id,t('Lektion lesen','Learn the method'),'book');
      if(c.change) s+=q.showChange?changedCase(q,k,c,card):
        secondary('showChange',t('Veränderten Fall versuchen','Try a changed case'),'refresh');
    }
    return s+'</section>';
  }
  function changedCase(q,k,c,card){
    const number=S.own(card,'result'),attempt=(q.follow||[]).find(x=>x.k===k);
    const labels={
      p15:t('Nummer der Messung','Reading number'),p16:t('Anzahl der Lösungen','Number of solutions'),
      p19:t('Anfangsmenge in Litern','Starting volume in litres'),p29:t('Momentane Änderung in m/s','Instantaneous change in m/s'),
      p37:t('Spannweite in Minuten','Range in minutes'),p41:t('σ in Minuten','σ in minutes'),
      p49:t('Prognose für x = 4','Forecast for x = 4')
    };
    let html=info(t('Was ändert sich?','What changes?'),c.change,'rule')+
      fieldLabel('changed',t('Dein Ansatz','Your reasoning'))+
      textarea('changed',q.change,t('Schreibe oder erkläre es laut.','Write it or explain it aloud.'),3000,'short');
    if(q.showReason){
      if(attempt){
        const result=attempt.ok?t('Zahl stimmt','Correct number'):t('Zahl noch einmal prüfen','Check the number');
        html+='<div id="changeResult" tabindex="-1" class="feedback '+(attempt.ok?'win':'miss')+'">'+
          '<div class="result">'+icon(attempt.ok?'ok':'refresh')+esc(result)+'</div>'+
          (attempt.ok?'':copy(t('Deine Zahl · ','Your number · ')+q.changeInput,'dim'))+h(nfmt(card.result),3)+
          copy(attempt.ok?t('Vergleiche auch deinen Rechenweg.','Compare your method too.'):
            t('Diese Aufgabe wird ab morgen bevorzugt.','This question gets priority from tomorrow.'),'small dim')+'</div>';
      }
      html+='<div id="model" tabindex="-1">'+info(t('Zum Selbstvergleich','Compare your method'),c.reason)+'</div>';
    }else{
      if(number)html+=answerField(card.id,q.changeInput||'',true,false,'changeValue',labels[k]||t('Dein Ergebnis als Zahl','Your numerical result'))+
        primary('checkChange',t('Zahl prüfen','Check number'),'ok');
      html+=secondary('showReason',number?t('Nur Lösung zeigen','Reveal solution'):t('Mit Lösung vergleichen','Compare with solution'),number?'help':'ok');
    }
    return html+primary('nextCard',q.i+1===q.keys.length?t('Ergebnis','See results'):t('Nächste Aufgabe','Next question'));
  }
  function revealChange(check){
    const q=p.quiz;
    if(check&&S.checkChange(p,q)===null){
      tell(t('Gib deine Zahl ein.','Enter your number first.'));$('changeValue').focus();return;
    }
    q.showReason=true;draw(true);
    const target=$('changeResult')||$('model');
    target.focus({preventScroll:true});target.scrollIntoView({block:'center'});
  }
  function submitCard(pick=-1,show=false){
    const q=p.quiz;
    if(q.feedback)return;
    const k=q.keys[q.i],c=D.cards[k];
    if(!show&&pick<0&&!q.input.trim()){tell(t('Antworte zuerst.','Enter an answer first.'));return;}
    const ok=!show&&S.cardHit(c,pick,q.input);
    q.feedback={ok,pick};
    if(ok)q.hits++;else q.wrong.push(k);
    S.recordCard(p,k,ok);
    draw();focusFeedback();
  }
  function quizSummary(q){
    const all=q.keys.length,follow=q.follow||[];
    const revisit=new Set(q.wrong.concat(follow.filter(x=>!x.ok).map(x=>x.k)).map(k=>D.cards[k].id));
    return top(t('Deine Runde','Your round'))+
      section(cap(t('Im ersten Versuch','On the first try'))+h(q.hits+' / '+all)+
        bar(q.hits,all)+(follow.length?copy(t('Zahlen im veränderten Fall · ','Changed case numbers · ')+follow.filter(x=>x.ok).length+' / '+follow.length):'')+
        copy(!revisit.size?t('Geschafft. Erkläre eine Lösung aus dem Gedächtnis.','Nice work. Explain one answer from memory.'):
          t('Schau dir den Lösungsweg an. Schwierige Aufgaben kommen öfter dran.','Review the method. Harder questions return more often.')),'score')+
      (revisit.size?group(t('Zum Nachlesen','Worth revisiting'))+
        section(Array.from(revisit).map(k=>lessonRow(k)).join(''),'rows'):'')+
      primary('quiz:'+q.area,t('Neue Runde','Another round'),'refresh')+secondary('back',t('Fertig','Done'));
  }
  function backFor(where){
    return top('FLUX')+primary('tab:'+where,t('Weiter','Continue'));
  }
  function pickerView(){
    const a=route.area,labels={de:t('Deutsch schreiben','German writing'),lv:'Latviešu valoda',en:t('Englisch sprechen','English speaking'),bw:'BWRW'};
    return top(labels[a])+copy(t('Eigene Entwürfe bleiben auf diesem Gerät. Vergleiche deine Arbeit mit dem Beispiel oder bitte jemanden um Rückmeldung.',
      'Drafts stay on this device. Compare your work with the example or ask someone for feedback.'),'dim')+
      section(D.sets[a].map((r,n)=>{
        const draft=p.drafts[a+'-'+n],started=draft&&(draft.body||draft.changed||draft.ms);
        return row('work:'+a+':'+n,a,r.title,started?t('Entwurf fortsetzen','Continue draft'):r.topic||(a==='lv'?r.min+' vārdi':String(n+1).padStart(2,'0')),'s-'+a);
      }).join(''),'rows');
  }
  function openWork(a,n){
    const k=a+'-'+n;
    if(!p.drafts[k])p.drafts[k]={body:'',changed:'',ms:0,duration:240,follow:0};
    go({page:'work',area:a,n},route.page==='work');
  }
  function currentDraft(){return p.drafts[route.area+'-'+route.n];}
  function workView(){
    const a=route.area,n=route.n,set=D.sets[a],r=set[n],s=currentDraft();
    const label=a==='lv'?'Latviešu C1':a==='en'?'English B2':a==='de'?'Deutsch C1–C2':'BWRW';
    let html=top(label,'<b class="position">'+(n+1)+' / '+set.length+'</b>')+
      '<article class="workshop s-'+a+'">'+cap(t('Fiktiver Übungsfall','Fictional practice case'))+h(r.title);
    if(a==='en'){
      const max=Math.max(...r.values);
      html+=copy(r.article,'concept')+section(cap(r.chart)+r.values.map((v,i)=>'<div class="chartitem"><div>'+
        esc(r.labels[i])+'<b>'+esc(v)+'</b></div>'+bar(v,max)+'</div>').join(''),'chart')+
        info('Your task',r.task,'rule')+copy(r.terms,'dim')+
        fieldLabel('draft',t('Stichwörter','Speaking notes'))+textarea('draft',s.body,'Key points…')+
        '<section class="timer">'+cap('Speak aloud · No recording')+
        '<div class="chips">'+[240,180,120].map(v=>btn('minutes:'+v,v/60+' min','chip'+(s.duration===v?' selected':''))).join('')+'</div>'+
        '<div id="clock">'+duration(s.duration*1000-s.ms)+'</div>'+
        '<div class="inline">'+primary('talkClock',onClock?'Pause':s.ms>=s.duration*1000?'Try again':s.ms?'Continue':'Begin',onClock?'pause':'play')+
        ib('resetTalk','refresh','Reset timer')+'</div></section>'+
        copy('Repeat the same idea in less time. Keep your evidence and conclusion. Ask a partner to challenge you, then try these follow-ups.','dim small')+
        r.questions.slice(0,s.follow).map((text,i)=>info('Question '+(i+1),text)).join('')+
        (s.follow<r.questions.length?secondary('follow','Next question','right'):'');
    }else{
      const bw=a==='bw',lv=a==='lv';
      html+=(r.source?copy(r.source,'quoted'):'')+copy(r.brief||r.task,'lead')+
        fieldLabel('draft',bw?t('Dein Lösungsweg','Your working'):lv?'Tavs teksts':'Dein Text')+
        textarea('draft',s.body,t('Entwurf …','Draft…'))+languageKeys(lv?'lv':'de','draft')+
        '<div class="wordcount"><span id="wc">'+words(s.body)+'</span> '+(lv?'vārdi · mērķis '+r.min:t('Wörter','words'))+'</div>'+
        (s.look?((lv?info('Pirms',r.before):'')+
          info(lv?'Pēc':t('Lösungsbeispiel','Worked example'),r.after||r.example||r.solution,'rule')+
          (lv||!bw?copy(r.focus||r.look,'dim'):'')+
          (r.change?info(t('Änderung','Change of plan'),r.change,'trap'):'')+
          fieldLabel('revision',lv?'Pārstrādātais teksts':t('Deine Überarbeitung','Your revision'))+
          textarea('revision',s.changed,t('Dein zweiter Versuch …','Second attempt…'))+languageKeys(lv?'lv':'de','revision')+
          (bw?(s.reason?info(t('Selbstvergleich','Compare'),r.reason):secondary('workReason',t('Lösung ansehen','Show reasoning'),'ok')):'')):
          secondary('compare',lv?'Salīdzināt':t('Mit Beispiel vergleichen','Compare with example'),'ok'));
    }
    return html+copy(t('Lokal gespeichert. Kein automatisches Urteil über deine Leistung.','Saved here. Open answers and speaking are self-reviewed.'),'dim small')+
      primary('back',t('Für später speichern','Save for later'),'ok')+
      (n<set.length-1?secondary('work:'+a+':'+(n+1),t('Nächster Fall','Next task'),'right'):'')+'</article>';
  }

  // Both timers count foreground practice time. There is no background countdown.
  function pauseTime(){
    if(!onClock)return;
    tick();onClock=false;persist();
  }
  function startTime(){
    onClock=true;lastTick=performance.now();
  }
  function tick(){
    if(!onClock)return;
    const now=performance.now(),delta=Math.max(0,now-lastTick);
    lastTick=now;
    if(document.hidden)return;
    if(route.page==='work'){
      const d=currentDraft();
      d.ms=Math.min(d.duration*1000,d.ms+delta);
      if($('clock'))$('clock').textContent=duration(d.duration*1000-d.ms);
      if(d.ms>=d.duration*1000){onClock=false;draw(true);tell('Time. Keep the main point for your next attempt.');}
    }else if(route.page==='rush'&&p.rush){
      const r=p.rush;
      if(r.done||r.over){onClock=false;return;}
      r.ms+=delta;
      if($('clock'))$('clock').textContent=duration(r.timed?Math.max(0,r.budget-r.ms):r.ms);
      if(r.timed&&r.ms>=r.budget){r.ms=r.budget;finishRush();}
    }
  }
  function configureRush(){
    dialog('Math Rush',copy(t('Löse ganze Zahlen. Nach vier schnellen Treffern steigt die Stufe. Fehler erklären wir ohne Zeitdruck.',
      'Give whole numbers. Four quick hits raise the level. The clock stops while you review a miss.'))+
      cap(t('Startstufe','Starting level'))+
      '<div class="levels">'+[0,1,2,3,4,5].map(i=>btn('level:'+i,String(i+1),'choice'+(p.mathLevel===i?' picked':''),'aria-pressed="'+(p.mathLevel===i)+'"')).join('')+'</div>'+
      copy([t('Kleine Plus- und Minusaufgaben','Small sums and differences'),t('Plus, minus, kleines Einmaleins','Sums, differences and times tables'),
      t('Alle vier Rechenarten','All four operations'),t('Negative Zahlen und Prozente','Signed numbers and percentages'),
      t('Zwei Schritte und Prozente','Two steps and percentages'),t('Große Produkte und Preisnachlässe','Large products and discounts')][p.mathLevel],'dim small')+
      btn('auto',icon(p.auto?'ok':'pause')+t('Richtiges sofort übernehmen','Auto-accept correct answers')+
        '<b>'+t(p.auto?'Ein':'Aus',p.auto?'On':'Off')+'</b>','setting')+
      primary('run:timed',t('60 Sekunden','60 seconds'),'clock')+
      secondary('run:free',t('Ohne Zeitlimit','No time limit'),'practice'));
  }
  function finishRush(){
    const r=p.rush;
    onClock=false;
    if(!r.done) {
      p.rounds++;
      if(r.timed&&r.ms>=r.budget)p.record=Math.max(p.record,r.correct);
    }
    r.done=true;draw();
  }
  function rushView(){
    const r=p.rush;
    if(!r)return backFor('practice');
    if(r.done){
      const time=r.ms/1000;
      return top('Math Rush')+
        section(cap(t('Richtige Antworten','Correct answers'))+h(r.correct+' / '+r.n)+
        '<div class="metrics"><div><b>'+percent(r.correct,r.n)+'</b>'+t('Genauigkeit','Accuracy')+'</div>'+
        '<div><b>'+duration(r.ms)+'</b>'+t('Aktiv','Active')+'</div><div><b>'+(r.n?nfmt((time/r.n).toFixed(1))+' s':'—')+'</b>'+t('Pro Versuch','Per try')+'</div></div>'+
        copy(t('Beste Serie · ','Best streak · ')+r.best+(r.timed?t('   /   60-Sek.-Rekord · ','   /   60s best · ')+p.record:''),'dim'),'score')+
        primary('startRush',t('Nochmal','New round'),'refresh')+secondary('back',t('Fertig','Done'))+
        (r.wrong.length?group(t('Fehler verstehen','Review mistakes'))+r.wrong.map((w,i)=>
          '<details class="panel"><summary>'+esc(w.q.expr)+' = '+nfmt(w.q.v)+'</summary>'+copy(w.q.why)+
          secondary('lesson:'+w.q.lesson,t('Lektion lesen','Open lesson'),'book')+'</details>').join(''):'');
    }
    const header=top('Math Rush',!r.over&&onClock?ib('pause','pause',t('Pause','Pause')):'');
    if(r.over)return header+cap(t('Die Uhr steht','Clock paused'))+
      correction(false,r.q.expr+' = '+nfmt(r.q.v),r.q.why,nfmt(r.input))+
      primary('advanceRush',t('Weiter','Continue'),'play')+
      secondary('lesson:'+r.q.lesson,t('Lektion lesen','Read lesson'),'book')+
      secondary('finishRush',t('Runde beenden','Finish round'));
    if(!onClock)return header+section(cap(t('Pausiert','Paused'))+h(duration(r.timed?r.budget-r.ms:r.ms))+
      copy(r.correct+' / '+r.n+' '+t('richtig','correct')),'score')+primary('unpause',t('Fortsetzen','Resume'),'play')+
      secondary('finishRush',t('Runde beenden','Finish round'))+secondary('tab:home',t('Für später speichern','Save for later'),'home');
    const keys=['7','8','9','4','5','6','1','2','3','-','0','erase'];
    return header+'<div class="rush"><div class="raceStats"><b id="clock">'+duration(r.timed?r.budget-r.ms:r.ms)+'</b>'+
      '<span id="level">'+t('Stufe ','Level ')+(r.level+1)+'</span><b id="hits">'+r.correct+' / '+r.n+'</b></div>'+
      '<section class="sum"><div id="expr" aria-live="polite">'+esc(r.q.expr)+'</div><output id="typed">'+(r.input?esc(nfmt(r.input)):'…')+'</output></section>'+
      '<div class="pad">'+keys.map(k=>btn('digit:'+k,k==='erase'?icon('delete'):k==='-'?'±':k,'padkey',
        k==='erase'?'aria-label="'+t('Löschen','Delete')+'"':k==='-'?'aria-label="'+t('Vorzeichen wechseln','Change sign')+'"':'')).join('')+
      primary('rushAnswer',t('Antwort prüfen','Check answer'),'ok')+
      '</div></div>';
  }
  function digit(k){
    const r=p.rush;
    if(!onClock||r.done||r.over)return;
    if(k==='erase')r.input=r.input.slice(0,-1);
    else if(k==='-')r.input=r.input.startsWith('-')?r.input.slice(1):'-'+r.input;
    else if(r.input.length<7&&/^[0-9]$/.test(k)) r.input=r.input.replace(/^(-?)0$/,'$1')+k;
    $('typed').textContent=r.input?nfmt(r.input):'…';
    if(p.auto && r.input===String(r.q.v)){rushAnswer();return;}
    persist();
  }
  function rushAnswer(){
    tick();
    const r=p.rush;
    if(!onClock||r.done||r.over||!r.input||r.input==='-')return;
    if(!Rush.score(r)){onClock=false;draw();return;}
    $('expr').textContent=r.q.expr;$('typed').textContent='…';
    $('hits').textContent=r.correct+' / '+r.n;
    $('level').textContent=t('Stufe ','Level ')+(r.level+1);
    if(!p.quiet&&!matchMedia('(prefers-reduced-motion: reduce)').matches&&$('hits').animate) $('hits').animate([{color:'#d7ff32',transform:'scale(1.2)'},{color:'#fff',transform:'scale(1)'}],{duration:280});
    persist();
  }

  function settingsView(){
    const count=Object.values(p.items).filter(o=>o.solo!=null).length;
    const independent=Object.values(p.items).reduce((n,o)=>n+(o.checks||[]).filter(c=>c.credit).length,0);
    const status=!stable?t('Speichern nicht möglich','Storage unavailable'):native?t('Offline auf diesem Gerät','Offline on this device'):
      swReady?t('Offline verfügbar','Available offline'):location.protocol==='file:'?t('Lokale Datei','Local file'):t('Webversion','Web edition');
    return top(t('Einstellungen','Settings'))+
      group(t('Sprache','Language'))+'<div class="pair">'+
      ['de','en'].map(l=>btn('lang:'+l,l==='de'?'Deutsch':'English',l===p.lang?'action':'secondary','aria-pressed="'+(p.lang===l)+'"')).join('')+'</div>'+
      copy(t('Menüs und Mathematik wechseln die Sprache. Die anderen Fächer bleiben in der Übungssprache.','Menus and maths switch languages. Other subjects keep their study language.'),'small dim')+
      btn('quiet',icon('settings')+t('Weniger Bewegung','Reduce motion')+'<b>'+t(p.quiet?'Ein':'Aus',p.quiet?'On':'Off')+'</b>','setting')+
      group(t('Lernstand','Your learning'))+
      section(cap(status)+h(count+' / 147',2)+copy(t('Lektionen allein gelöst','Lessons solved solo'),'dim')+
        bar(count,147)+copy(independent+(independent===1?t(' späterer Treffer ohne Hilfe',' later check solved unaided'):t(' spätere Treffer ohne Hilfe',' later checks solved unaided'))),'progressCard')+
      copy(t('Deine Daten bleiben hier. Sichere ein Backup vor dem Löschen der App oder der Websitedaten. Ein Backup enthält auch deine Texte.',
        'Your data stays here. Back up before removing the app or clearing site data. A backup includes your writing.'),'dim small')+
      section(row('sendLessons','book',t('Lektionen exportieren','Export lessons'),t('Am PC unter Academy → F6 öffnen','On Windows, open Academy → F6'),'ice')+
        row('import','import',t('Datei importieren','Import a file'),t('Academy oder Handy-Backup','Academy or phone backup'),'mint')+
        row('export','export',t('Handy sichern','Back up phone'),t('Inklusive Texten und Runden','Includes writing and rounds'),'violet')+
        (Handoff.canUndo()?row('undoLessons','refresh',t('Import rückgängig machen','Undo lesson import'),t('Stand vor dem letzten Import','Lessons before last import'),'s-gr'):''),'rows')+
      (native?'':'<details class="panel" id="textBackup"><summary>'+t('Daten als Text übertragen','Transfer as text')+'</summary>'+
        copy(t('Falls deine App keine Dateien öffnet oder speichert, kannst du den Inhalt hier von Hand kopieren. Der Text enthält private Lerndaten.',
          'If your viewer blocks files, copy or paste the contents here. Keep this text private.'),'small dim')+
        secondary('copy:academy',t('Lektionen als Text','Show lesson export'))+
        secondary('copy:phone',t('Handy-Backup als Text','Show phone backup'))+
        secondary('paste',t('Daten einfügen','Paste data'))+'</details>')+
      '<details class="panel"><summary>'+t('So funktioniert das Lernen','How learning works')+'</summary>'+
        copy(t('Finde eine Erklärung, verändere ein Beispiel und sag den nächsten Schritt voraus. Versuch es dann ohne Hinweis. Übertrage das Gelernte auf einen neuen Fall.',
          'Read the explanation, change an example and predict the next step. Try on your own, then apply it to a new case.'))+
        copy(t('Nach einer eigenen richtigen Lösung folgen andere Aufgaben nach 7, 30 und 90 Tagen. Fehler und Hilfe bringen eine Übung am nächsten Tag. Verpasste Zeitfenster werden übersprungen.',
          'After a solo answer, new prompts are due after 7, 30 and 90 days. Errors and hints lead to practice tomorrow. Missed windows are skipped.'))+
        copy(t('Trainiere zusätzlich mit Prüfungsaufgaben und Rückmeldung von anderen. FLUX misst keine Prüfungsreife.','Use full exam tasks and external feedback too. FLUX does not establish exam readiness.'))+'</details>'+
      '<details class="panel"><summary>'+t('Über FLUX','About FLUX')+'</summary>'+
        copy('FLUX Academy 2.7.0 · Mobile')+copy('Barlow & Barlow Condensed · Jeremy Tribby · SIL Open Font License 1.1')+
        copy(t('Lernziele nach den verknüpften BRP-Katalogen der Windows-Ausgabe. Grammatikreferenzen bei grammis.ids-mannheim.de und valodasrokasgramata.lv.',
          'Based on the BRP catalogues linked in the Windows edition. Language references at grammis.ids-mannheim.de and valodasrokasgramata.lv.'))+
        copy(t('Kein Konto, keine Analyse- oder KI-Dienste. Keine automatische Synchronisierung mit Windows.',
          'No account, analytics or AI services. Windows progress is separate.'))+'</details>'+
      (swReady&&!installed?copy(t('Im Browser über „Zum Home-Bildschirm“ installieren.','Use Add to Home Screen in your browser to install.'),'small dim'):'');
  }
  function selectText(){
    const area=$('packet');
    area.focus({preventScroll:true});area.select();area.setSelectionRange(0,area.value.length);
  }
  function exportFile(lessonsOnly=false,asText=false){
    let raw;
    try{raw=lessonsOnly?Handoff.exportFile(p):Store.portable(p);}catch(e){tell(t('Backup konnte nicht erstellt werden.','Unable to prepare backup.'));return;}
    if(!raw){tell(t('Öffne zuerst eine Lektion.','Open a lesson first.'));return;}
    if(asText){
      dialog(lessonsOnly?t('Lektionen','Lessons'):t('Handy-Backup','Phone backup'),
        copy(t('Wähle den gesamten Text und kopiere ihn. Bewahre ihn privat auf. Auf dem PC kannst du ihn als UTF-8-Datei mit der Endung .json speichern.',
          'Select all and copy. Keep the text private. On a PC you can save it as a UTF-8 file ending in .json.'),'small dim')+
        fieldLabel('packet',t('Deine Daten','Your data'))+
        '<textarea readonly id="packet" rows="5" spellcheck="false"></textarea>'+
        primary('selectText',t('Alles auswählen','Select all'),'ok')+secondary('close',t('Fertig','Done')));
      $('packet').value=raw;
      return;
    }
    if(native){
      const result=window.prompt(lessonsOnly?'FLUX_ACADEMY_EXPORT_1':'FLUX_MOBILE_BACKUP_1',raw);
      if(result!=='accepted')tell(t('Speichern nicht verfügbar.','Save unavailable.'));
      return;
    }
    const now=new Date().toISOString().slice(0,10);
    const blob=new Blob([raw],{type:'application/json'});
    const a=document.createElement('a');
    a.href=URL.createObjectURL(blob);a.download=(lessonsOnly?'FLUX-Academy-':'FLUX-Mobile-')+now+'.json';document.body.appendChild(a);a.click();a.remove();
    setTimeout(()=>URL.revokeObjectURL(a.href),30000);
  }
  window.fluxSaved=ok=>tell(ok?t('Datei gespeichert.','File saved.'):t('Speichern fehlgeschlagen.','Unable to save file.'));
  $('restore').addEventListener('change',()=>{
    const file=$('restore').files[0];
    if(!file)return;
    $('restore').value='';
    if(file.size>Store.max*3){invalidFile();return;}
    const rd=new FileReader();
    rd.onload=()=>previewData(rd.result);
    rd.onerror=invalidFile;rd.readAsText(file);
  });
  const invalidFile=()=>tell(t('Keine gültige FLUX-Datei.','Not a valid FLUX file.'));
  function previewData(raw){
    if(typeof raw!=='string'||raw.length>Store.max){invalidFile();return;}
    backup=null;transfer=null;
    try{
      const data=JSON.parse(raw);
      if(data&&data.format===Handoff.format){
        transfer=Handoff.read(data,p);
        dialog(t('Lektionen übernehmen?','Import lessons?'),
          h(t('Neu · ','New · ')+transfer.added+t('   /   Gemeinsam · ','   /   Matching · ')+transfer.common,3)+
          copy(t('„Nur neue“ lässt vorhandene Lektionen unverändert. „Auch ersetzen“ übernimmt für gemeinsame Themen die Datei samt Notizen und Terminen. Du kannst den letzten Import rückgängig machen.',
            'Add new keeps your existing lessons intact. Replace matches also uses the file’s notes, drafts and review dates for overlapping lessons. You can undo the last import.'))+
          (transfer.added?primary('take:new',t('Nur neue','Add new only'),'import'):'')+
          (transfer.common?secondary('take:replace',t('Auch ersetzen','Replace matches too'),'refresh'):'')+
          secondary('close',t('Abbrechen','Cancel')));
        return;
      }
      backup=Store.safe(raw);
    }catch(e){backup=null;transfer=null;invalidFile();return;}
    dialog(t('Lernstand ersetzen?','Replace your progress?'),
      copy(t('Das ausgewählte Backup ersetzt die bisherigen lokalen Daten einschließlich der Entwürfe.','The selected backup will replace your local progress and drafts.'))+
      copy(t('Lektionen · ','Lessons · ')+Object.keys(backup.items).length,'dim')+
      primary('confirmImport',t('Backup übernehmen','Restore backup'),'import')+secondary('close',t('Abbrechen','Cancel')));
  }

  function insertKey(button,action,key){
    const keys=button.closest('.letters');
    const field=$(keys.dataset.for);
    if(action==='upper'){
      const now=button.getAttribute('aria-pressed')!=='true';
      button.setAttribute('aria-pressed',String(now));
      for(const b of keys.querySelectorAll('button[data-do^="insert:"]'))b.textContent=now?b.textContent.toUpperCase():b.textContent.toLowerCase();
      return;
    }
    const a=field.selectionStart==null?field.value.length:field.selectionStart,end=field.selectionEnd==null?a:field.selectionEnd;
    if(action==='sign'){
      const neg=/^[-−]/.test(field.value),d=neg?-1:1;
      if(!neg&&field.value.length>=field.maxLength)return;
      field.value=neg?field.value.slice(1):'−'+field.value;
      field.setSelectionRange(Math.max(0,a+d),Math.max(0,end+d));
    }else{
      const v=action==='decimal'?(en()?'.':','):button.textContent;
      if(field.value.length-(end-a)+v.length>field.maxLength)return;
      field.setRangeText(v,a,end,'end');
      const upper=keys.querySelector('[aria-pressed="true"]');
      if(upper)insertKey(upper,'upper');
    }
    field.focus({preventScroll:true});field.dispatchEvent(new Event('input',{bubbles:true}));
  }
  function handle(button){
    const [act,k,v]=button.dataset.do.split(':');
    switch(act){
      case 'tab':tab(k);break;
      case 'back':goBack();break;
      case 'close':dismiss();break;
      case 'settings':go({page:'settings'});break;
      case 'lang':p.lang=k;draw(true);break;
      case 'quiet':p.quiet=!p.quiet;draw(true);break;
      case 'export':exportFile();break;
      case 'copy':exportFile(k==='academy',true);break;
      case 'selectText':selectText();break;
      case 'paste':
        dialog(t('Daten einfügen','Paste data'),
          fieldLabel('packet',t('Lektionen oder Handy-Backup','Lesson export or phone backup'))+
          '<textarea id="packet" rows="6" autocomplete="off" autocapitalize="off" spellcheck="false" autocorrect="off" maxlength="'+Store.max+'"></textarea>'+
          primary('readText',t('Vorschau','Preview'),'import')+secondary('close',t('Abbrechen','Cancel')));
        break;
      case 'readText':previewData($('packet').value.trim());break;
      case 'sendLessons':
        dialog(t('Lektionen exportieren','Export lessons'),
          copy(t('Enthält Lernstand, Notizen und Wiederholungen der Academy. Alle anderen Bereiche bleiben hier. Kopiere die Datei privat und öffne sie auf dem PC mit L und F6.',
            'Includes Academy progress, lesson notes and review dates. Other modes stay here. Copy the file privately. On Windows press L, then F6.'))+
          primary('doExport',t('Datei speichern','Save file'),'export')+secondary('close',t('Abbrechen','Cancel')));break;
      case 'doExport':dismiss();exportFile(true);break;
      case 'undoLessons':
        dialog(t('Letzten Import rückgängig machen?','Undo the last lesson import?'),
          copy(t('Du stellst den Stand vor dem Import wieder her. Auch spätere Änderungen an den Lektionen und Notizen gehen verloren.',
            'This restores lessons from before the last import. Changes to lessons and notes since then will be lost.'))+
          primary('take:undo',t('Wiederherstellen','Restore lessons'),'refresh')+secondary('close',t('Abbrechen','Cancel')));break;
      case 'take':
        try{
          const next=k==='undo'?Handoff.undo(p):Handoff.merge(p,transfer,k==='replace');
          if(!Store.save(next))throw Error('Storage unavailable');
          p=next;transfer=null;if(k==='undo')Handoff.clear();
          tab('home');tell(k==='undo'?t('Wiederhergestellt.','Previous lessons restored.'):t('Lektionen übernommen.','Lessons imported.'));
        }catch(e){tell(t('Import fehlgeschlagen. Prüfe den Speicherplatz.','Could not import. Check your storage.'));}
        break;
      case 'import':$('restore').click();break;
      case 'confirmImport':
        if(backup&&Store.save(backup)){
          p=backup;backup=null;Handoff.clear();tab('home');tell(t('Backup geladen.','Backup restored.'));
        }else tell(t('Gerätespeicher nicht verfügbar.','Device storage unavailable.'));
        break;
      case 'resume':resume();break;
      case 'area':route.area=route.area===k?'':k;route.query='';draw();break;
      case 'due':go({page:'academy',area:'due'});break;
      case 'lesson':openLesson(k);break;
      case 'nextlesson':openLesson(k,true,0);break;
      case 'pin':{
        const o=item(route.id);o.pin=!o.pin;draw(true);
        tell(o.pin?t('Gemerkt','Saved'):t('Lesezeichen entfernt','Bookmark removed'));break;
      }
      case 'path':pathView();break;
      case 'stages':
        dialog(t('Lektionsschritt','Lesson step'),
          section(stages().map((n,i)=>row('step:'+i,i===route.step?'ok':'right',String(i+1)+' · '+n,'',i===route.step?'sun':'')).join(''),'rows'));break;
      case 'step':step(+k);break;
      case 'alt':route.alt=!route.alt;draw(true);break;
      case 'contrast':item(route.id).lab=+k;draw(true);break;
      case 'shift':
      case 'resetGraph':{
        const spec=D.graphs[route.id],h=$('slider');
        h.value=String(act==='shift'?+h.value+Number(k):spec.start);
        h.dispatchEvent(new Event('input',{bubbles:true}));break;
      }
      case 'reveal':{
        const o=item(route.id);o.worked=Math.min((o.worked||0)+1,3);draw(true);
        const steps=el.querySelectorAll('.worked');
        steps[steps.length-1].scrollIntoView({block:'nearest'});break;
      }
      case 'rewind':item(route.id).worked=0;draw();break;
      case 'grade':submitLesson(false);break;
      case 'hint':responseData().hint=true;draw(true);break;
      case 'solution':submitLesson(true);break;
      case 'retry':route.retry={draft:'',hint:false,seen:true};route.feedback=null;draw();break;
      case 'nextDue':{
        const next=S.queue(p)[0];
        if(next)openLesson(next,true);else tab('home');break;
      }
      case 'insert':case 'upper':case 'sign':case 'decimal':insertKey(button,act,k);break;
      case 'quiz':case 'startArea':beginQuiz(k);break;
      case 'one':beginQuiz(S.byId[D.cards[k].id].area,k);break;
      case 'replace':beginQuiz(k,v,true);break;
      case 'continueQuiz':go({page:'quiz'},route.page==='quiz');break;
      case 'subjectChoice':subjectChoice();break;
      case 'pick':submitCard(+k);break;
      case 'submitCard':submitCard();break;
      case 'skipCard':submitCard(-1,true);break;
      case 'nextCard':p.quiz.i++;newCard();draw();break;
      case 'showChange':p.quiz.showChange=true;draw(true);$('changed').scrollIntoView({block:'center'});break;
      case 'checkChange':revealChange(true);break;
      case 'showReason':revealChange(false);break;
      case 'picker':go({page:'picker',area:k});break;
      case 'work':openWork(k,+v);break;
      case 'compare':currentDraft().look=true;draw(true);el.querySelector('.workshop .info').scrollIntoView({block:'center'});break;
      case 'workReason':currentDraft().reason=true;draw(true);el.querySelector('.workshop .info:last-of-type').scrollIntoView({block:'center'});break;
      case 'minutes':pauseTime();currentDraft().ms=0;currentDraft().duration=+k;draw(true);break;
      case 'talkClock':
        if(onClock)pauseTime();
        else{
          const d=currentDraft();
          if(d.ms>=d.duration*1000)d.ms=0;
          startTime();
        }
        draw(true);break;
      case 'resetTalk':pauseTime();currentDraft().ms=0;draw(true);break;
      case 'follow':currentDraft().follow=Math.min(3,currentDraft().follow+1);draw(true);
        el.querySelector('.workshop .info:last-of-type').scrollIntoView({block:'center'});break;
      case 'startRush':configureRush();break;
      case 'auto':p.auto=!p.auto;persist();configureRush();break;
      case 'level':p.mathLevel=+k;persist();configureRush();break;
      case 'run':p.rush=Rush.create(p.mathLevel,k==='timed');
        go({page:'rush'},route.page==='rush');startTime();draw();break;
      case 'continueRush':go({page:'rush'},route.page==='rush');break;
      case 'pause':pauseTime();draw();break;
      case 'unpause':startTime();draw();break;
      case 'advanceRush':Rush.next(p.rush);startTime();draw();break;
      case 'finishRush':finishRush();break;
      case 'digit':digit(k);break;
      case 'rushAnswer':rushAnswer();break;
    }
  }
  function guard(){
    if(!native&&route.page!=='home'&&(!history.state||!history.state.flux)){
      try{history.pushState({flux:true},'');}catch(e){}
    }
  }
  window.addEventListener('popstate',()=>{if(goBack())guard();});
  document.addEventListener('click',e=>{
    if(e.target===overlay){dismiss();return;}
    const b=e.target.closest('button[data-do]');
    if(!b||b.disabled||!b.isConnected)return;
    handle(b);guard();
  });
  document.addEventListener('pointerdown',e=>{
    if(e.target.closest('.letter'))e.preventDefault();
  });
  document.addEventListener('input',e=>{
    const f=e.target,v=f.value;
    switch(f.id){
      case 'search':route.query=v;refreshList();return;
      case 'slider':item(route.id).lab=+v;updatePlot();break;
      case 'answer':
        if(route.page==='quiz')p.quiz.input=v;
        else responseData().draft=v;
        break;
      case 'notes':item(route.id).notes=v;break;
      case 'changed':p.quiz.change=v;break;
      case 'changeValue':p.quiz.changeInput=v;break;
      case 'draft':currentDraft().body=v;if($('wc'))$('wc').textContent=words(v);break;
      case 'revision':currentDraft().changed=v;break;
      default:return;
    }
    persist();
  });
  document.addEventListener('keydown',e=>{
    if(e.isComposing||e.altKey||e.ctrlKey||e.metaKey)return;
    if(e.key==='Escape'){if(goBack())e.preventDefault();return;}
    if(!overlay.hidden)return;
    if(e.key==='Enter'&&e.target.id==='search'&&route.matches.length){
      e.preventDefault();openLesson(route.matches[0]);guard();return;
    }
    if(e.key==='Enter'&&e.target.id==='changeValue'){e.preventDefault();revealChange(true);return;}
    if(e.key==='Enter'&&e.target.id==='answer'&&e.target.tagName==='INPUT'){
      e.preventDefault();if(route.page==='quiz')submitCard();else submitLesson(false);return;
    }
    if(route.page==='rush'&&onClock&&!e.repeat){
      if(/^[0-9-]$/.test(e.key)){e.preventDefault();digit(e.key);}
      else if(e.key==='Backspace'){e.preventDefault();digit('erase');}
      else if(e.key==='Enter'){e.preventDefault();rushAnswer();}
    }
  });
  function background(){
    const running=onClock;pauseTime();persist();
    if(running)draw(true);
  }
  document.addEventListener('visibilitychange',()=>{
    if(document.hidden)background();
    else if(route.page==='home'||route.page==='academy')draw(true);
  });
  window.addEventListener('pagehide',background);
  window.fluxPause=background;
  window.fluxSaveFailed=()=>tell(t('Schnellspeicherung fehlgeschlagen. Bitte Backup sichern.','Local save failed. Export a backup.'));
  setInterval(tick,160);
  setInterval(()=>{if(onClock)persist();},2500);
  if(!native&&'serviceWorker' in navigator&&['https:','http:'].includes(location.protocol)){
    const manifest=document.createElement('link');
    manifest.rel='manifest';manifest.href='./app.webmanifest';document.head.appendChild(manifest);
    navigator.serviceWorker.register('./sw.js').then(()=>navigator.serviceWorker.ready).then(()=>{
      swReady=true;if(route.page==='settings')draw(true);
    }).catch(()=>tell(t('Offline-Installation nicht verfügbar.','Offline install unavailable.')));
  }
  draw();
  if(Store.warning())tell(t('Profil nicht lesbar. Bitte Backup prüfen.','Could not open profile. Check your backup.'));
})();
