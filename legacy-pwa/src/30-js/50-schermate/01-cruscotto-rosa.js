function renderHome(){
  const m=nextMatch(),names=SV.mem[SV.sr];
  const mail=staffScoutMail(m);
  const trained=SV.prog&&SV.prog.on&&autoTrain();
  if(mail||trained)persist();
  renderShell();   // stemma, nome, crediti e posta stanno nel guscio (24-guscio-carriera.js)
  const europe=euBeforeNewSeason();
  let nx;
  if(m){
    const op=Math.round((m.roster?rosterPower(m.roster):m.power-PW_LV)+carDiff().plus),me=Math.round(squadPower()),idn=m.roster?teamIdentity(m.name,bestSeven(m.roster)):null;
    nx=timelineHTML()+`<div class="dvs"><span>${crest(m.name,26)}<b>${esc(m.name)}</b></span><span class="dpw"><i>tu</i> ${me} <i>·</i> ${op} <i>loro</i></span></div>`+(G.opt.wind===false?'':`<small class="dtag dtag1">Meteo: ${esc(meteoTxt(m))}</small>`)+`<small class="dtag dtag1">${crowdTxt(m)}</small>`;   // quanta gente aspettarsi (30-stadi.js)
  }else if(SV.event==='camp')nx=timelineHTML()+`<div class="dvs"><span><b>${SV.next?esc(SV.next.short.replace(' Per la prossima stagione si sblocca il Campionato europeo.','')):''}</b></span></div><small class="dtag">${europe?'Concludi l’EUCF per iniziare il prossimo campionato.':'Premi e riepilogo in Lega: da lì parte la nuova stagione'}</small>`;
  else nx=timelineHTML()+`<div class="dvs"><span><b>${euEndTxt()}</b></span></div><small class="dtag">${SV.done?'Torna al riepilogo del campionato in Lega':'Si torna al campionato: la prossima edizione è tra una stagione, se vi qualificate'}</small>`;
  $('hNext').innerHTML=nx;
  let tab;
  if(isUS()&&!SV.done&&SV.us.ph!=='reg')tab=usHomeTab();   // Play-in e Nationals (15-usa-schermate.js)
  else if(isLN()&&SV.event==='camp'&&!SV.done&&SV.ln.ph!=='grp')tab=lnHomeTab();   // fasi finali delle leghe europee (19-leghe-schermate.js)
  else if(SV.event==='camp'){
    const ord=ranking(SV.tab,names),me=ord.indexOf(SV.team),a=clamp(me-1,0,Math.max(0,ord.length-3));
    tab=ord.slice(a,a+3).map((n,i)=>`<div class="${n===SV.team?'me':''}"><span>${a+i+1}. ${esc(n)}</span><b>${SV.tab[n].pts}</b></div>`).join('');
  }else tab=euHomeTab();
  const provisional=SV.event==='camp'&&!SV.round&&!SV.done;
  $('hTab').innerHTML=(provisional?'<small class="note">Classifica provvisoria</small>':'')+tab;
  // i crediti stanno nella barra in alto: qui erano un doppione
  $('hBars').innerHTML=statBar('Tifosi',fansOf(),'#ff9a3a','%')+`<div class="dbar"><span>Morale</span><span class="cbar"><i style="width:${Math.round(SV.mor)}%;background:#4fe58f"></i></span><b>${moodFace(teamMoodKey())}</b></div>`+statBar('Affiatamento',SV.chem,'#5ac8ff');
  renderTodo();   // «Questa settimana»: cosa serve adesso, ognuna porta alla schermata giusta (24-guscio-carriera.js)
  renderTicker();   // consiglio o novità in fondo (09-consigli-fumetti.js)
  // l'azione principale e' sempre quella che serve adesso: giocare, oppure aprire la nuova stagione (o il nuovo torneo europeo)
  const su=suspOk();
  // a competizione conclusa il tasto dice che cosa succede davvero: nuova stagione (se il campionato e' finito) oppure ritorno al campionato (coppa finita)
  const toCamp=!m&&SV.event==='eu'&&!SV.done;
  $('hPlayT').textContent=su?'Riprendi la partita':(m?'Inizia partita':(toCamp?'Torna al campionato':europe?'Gioca l’EUCF':'Nuova stagione'));
  $('hPlayS').textContent=su?`Sospesa sul ${SV.susp.score[0]}–${SV.susp.score[1]} contro ${m.name}`:(m?`Contro ${m.name} · ${VENUE_SHORT[venueOf()]} · ${carDiff().name}`:(toCamp?`Giornata ${SV.round+1} di ${totalRounds()}`:europe?'Prima del prossimo campionato':'Riepilogo, premi e ripartenza'));
  $('hSim').classList.toggle('hidden',!m||su);   // una partita sospesa si riprende, non si simula
  const left=3-SQ.filter(p=>p.tr).length,hurt=SQ.filter(p=>p.inj&&!p.abs).length,absent=SQ.filter(p=>p.inj&&p.abs).length,low=SQ.filter(p=>p.cond<50).length;
  $('hTrainS').textContent=!trainOpen()?`Tra ${trainWait()} ${trainWait()>1?'partite':'partita'}`:!SV.tTeam?'Da fare':(left?`Restano ${left} singoli`:'Fatti');   // testi brevi: sul telefono i lunghi venivano troncati
  $('hRosterS').textContent=`Forza ${Math.round(squadPower())}`+(absent?` · ${absent} indisp.`+(hurt?` · ${hurt} infort.`: '') :hurt?` · ${hurt} infort.`:(low?` · ${low} scarichi`:` · ${SQ.length} in rosa`));
  $('hMarketS').textContent=`${SV.market.filter(m=>!canSign(m)).length} alla portata`;
  $('hClubS').textContent=SV.chal&&!SV.chal.done?'Strutture, sfida':'Strutture, staff';
  const lineBad=SV.lineO.length<7||SV.lineD.length<7||SQ.some(p=>p.inj&&(SV.lineO.includes(p.full)||SV.lineD.includes(p.full)));
  $('hRosterB').classList.toggle('hidden',!lineBad);
  $('hTrainB').classList.toggle('hidden',!(trainOpen()&&(!SV.tTeam||left>0)));
  $('hMarketB').classList.toggle('hidden',SV.mkSeen===SV.mkN);
  if(!SV.evt&&SV.sp&&SV.sp.off)SV.evt={id:'spons',a:{}};   // inizio stagione: la scelta dello sponsor aspetta una risposta, come un imprevisto
  // ordine delle finestre che si aprono da sole: prima il fumetto della schermata Partita (alla prima visita), poi sponsor e imprevisti
  // (sono scelte), poi la Posta con decisioni ed emergenze; ognuna si apre quando si chiude la precedente (tipAfter, evOk, alX richiamano renderHome)
  const homeOn=!$('home').classList.contains('hidden'),free=homeOn&&$('opts').classList.contains('hidden')&&$('simres').classList.contains('hidden')&&$('over').classList.contains('hidden');
  if(!$('tip').classList.contains('hidden')||(homeOn&&tipOnce('home',()=>{if(!$('home').classList.contains('hidden'))renderHome();}))){}   // fumetto aperto: il resto aspetta
  else if(SV.evt&&!SV.fired&&$('evt').classList.contains('hidden')&&$('alerts').classList.contains('hidden')&&free)openEvt();   // uno sponsor o un imprevisto aspetta una risposta
  else if(urgentAlerts()&&$('alerts').classList.contains('hidden')&&$('evt').classList.contains('hidden')&&free)openAlerts();   // si apre da solo soltanto per le decisioni e le emergenze; le notizie restano nella campanella
  else if(SV.fired&&$('fired').classList.contains('hidden')&&$('alerts').classList.contains('hidden')&&homeOn&&$('over').classList.contains('hidden')&&$('simres').classList.contains('hidden'))openFired();   // esonerato: bisogna scegliere un altro club
  else if(SV.evt&&$('evt').classList.contains('hidden')&&$('alerts').classList.contains('hidden')&&free)openEvt();
  $('hEventS').textContent=isUS()?usEventSub():(isLN()&&SV.event==='camp')?(SV.done?'Stagione conclusa: premi e ripartenza':lnShort()):SV.event==='camp'?(SV.done?'Stagione conclusa: premi e ripartenza':(SV.po&&SV.po.on?PO_NAME[SV.po.kind]+(SV.po.round?' · finale':' · semifinale'):`Giornata ${SV.round+1} di ${totalRounds()}`)):euEventSub();
}
// ---- pezzi comuni delle schermate di carriera ----
const esc=x=>String(x).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/"/g,'&quot;');
const ovrCls=v=>v>=80?'o5':(v>=70?'o4':(v>=60?'o3':(v>=50?'o2':'o1')));
const potTxt=x=>{const r=potRange(x);return r[0]===r[1]?String(r[0]):r[0]+'–'+r[1];};
const traitBadge=x=>x.trait&&TRAITS[x.trait]?`<span class="trb" title="${esc(TRAITS[x.trait][1])}">${TRAITS[x.trait][0]}</span>`:'';
const condBar=c=>`<span class="cbar" title="Condizione ${Math.round(c)}"><i style="width:${Math.round(c)}%;background:${barColor(c)}"></i></span>`;
const statBar=(l,v,c,u)=>`<div class="dbar"><span>${l}</span><span class="cbar"><i style="width:${Math.round(v)}%;background:${c}"></i></span><b>${Math.round(v)}${u||''}</b></div>`;
let swapSel=null;
// scambio in formazione durante la partita: tocca un giocatore in campo e uno in panchina. Il cambio vale anche per le prossime mete della stessa linea
function tapSwap(id){
  const inL=i=>T[0].some(p=>p.id===i);
  if(!inL(id)&&SQ[id].inj)return;   // un infortunato non puo' entrare
  if(swapSel===null){swapSel=id;return;}
  if(swapSel===id){swapSel=null;return;}
  if(inL(swapSel)!==inL(id)){
    const out=inL(swapSel)?swapSel:id,inn=inL(swapSel)?id:swapSel;
    setLineup(lineupIds().map(x=>x===out?inn:x));
    if(G.inMatch&&G.lines&&G.lineK)G.lines[G.lineK]=lineupIds();
    persist();swapSel=null;
  }else swapSel=id;
}
// cambia tutta la formazione in una volta (blockIds); in carriera vale anche per le prossime mete della stessa linea, come un cambio singolo
function swapAll(){
  const ids=blockIds(blockDef());if(!ids)return;
  setLineup(ids);if(G.inMatch&&G.lines&&G.lineK)G.lines[G.lineK]=lineupIds();
  persist();swapSel=null;
}
const openDet=new Set();
let rView=(()=>{try{return localStorage.getItem('ultimate-vista-rosa')==='t'?'t':'c';}catch(e){return 'c';}})(),cardOpen=null,nickEdit=null,rOrd=[];   // vista: carte (c) o tabella (t)
// ordinamenti della Rosa (R_FILT resta solo per «Tutti»: i filtri per linea e ruolo sono stati tolti, erano troppe scritte)
let rFilt='all',rSort='ovr';
const R_FILT={all:['Tutti',()=>true],lineO:['Linea d’attacco',p=>SV.lineO.includes(p.full)],lineD:['Linea di difesa',p=>SV.lineD.includes(p.full)],H:['Handler',p=>posOf(p)==='H'],C:['Cutter',p=>posOf(p)==='C'],D:['Defender',p=>posOf(p)==='D'],out:['Fuori linea',p=>!SV.lineO.includes(p.full)&&!SV.lineD.includes(p.full)],ko:['Da gestire',p=>!!p.inj||p.cond<50||p.mood>0||p.ret===1]};
const R_SORT={ovr:['Overall',(a,b)=>ovrX(b)-ovrX(a)],pot:['Potenziale',(a,b)=>{const x=potRange(a),y=potRange(b);return (y[0]+y[1])-(x[0]+x[1]);}],age:['Età',(a,b)=>a.age-b.age],cond:['Condizione',(a,b)=>a.cond-b.cond],wage:['Stipendio',(a,b)=>wageOf(b)-wageOf(a)],ssn:['Rendimento',(a,b)=>seasonScore(b.car)-seasonScore(a.car)]};
let rosterMsg='',sellArm=null;
function lineToggle(p,k){
  const L=SV[k],i=L.indexOf(p.full);
  if(i>=0){L.splice(i,1);return '';}
  if(p.inj)return 'La convocazione è bloccata fino al rientro dall’infortunio.';
  if(L.length>=7)return (k==='lineO'?'La linea d’attacco':'La linea di difesa')+' ha già 7 giocatori: togline uno prima di aggiungerne un altro.';
  L.push(p.full);return '';
}
// confronto con un compagno: si sceglie dal menu (di base il compagno dello stesso ruolo piu' vicino come Overall)
const cmpWith={};
function rosterCmp(p){
  const pos=posOf(p),others=SQ.filter(q=>q!==p).sort((a,b)=>(posOf(b)===pos)-(posOf(a)===pos)||Math.abs(ovrX(a)-ovrX(p))-Math.abs(ovrX(b)-ovrX(p)));
  if(!others.length)return '';
  const q=byFull(cmpWith[p.full])||others[0];
  return `<div class="dst"><b style="color:var(--gold);font-weight:400">Confronta con</b> <select class="qs cmpsel" data-cmp="${p.id}">${others.map(o=>`<option value="${esc(o.full)}"${o===q?' selected':''}>${esc(pname(o))} · ${POS_NAME[posOf(o)]} ${ovr(o)}</option>`).join('')}</select></div>${compareHTML(p,q,pname(p),pname(q))}`;
}
// storico dei progressi: l'Overall a fine di ogni stagione passata con te, e quello di adesso
function histHTML(p){
  const h=p.hist||[],now=ovr(p);
  if(!h.length)return `<div class="dst"><b style="color:var(--gold);font-weight:400">Storico</b>: prima stagione con te (Overall ${now}).</div>`;
  const pk=Math.max(now,...h.map(x=>x[1]));
  return `<div class="dst"><b style="color:var(--gold);font-weight:400">Storico</b>: <span class="hsl">${h.map((x,i)=>`<i class="${i&&x[1]>h[i-1][1]?'u':(i&&x[1]<h[i-1][1]?'d':'')}">S${x[0]} ${x[1]}</i>`).join('')}<i class="now ${now>h[h.length-1][1]?'u':(now<h[h.length-1][1]?'d':'')}">ora ${now}</i></span>${pk>now?` · massimo toccato ${pk}`:''}</div>`;
}
// margine di crescita per categoria: quanto manca al limite (lo si conosce solo dopo aver osservato il giocatore a fondo)
function roomHTML(p,sure){
  if(!sure)return `<div class="dst"><b style="color:var(--gold);font-weight:400">Limiti</b>: ancora da scoprire. Osservalo (oppure tienilo in rosa: ogni stagione lo conosci meglio).</div>`;
  return `<div class="dst"><b style="color:var(--gold);font-weight:400">Limiti</b>: ${CATS.map(c=>{const room=c.keys.reduce((a,k)=>a+Math.max(0,capX(p,k)-p.s[k]),0);return `${c.name} ${room?'+'+room:'al massimo'}`;}).join(' · ')} (punti ancora raggiungibili)</div>`;
}
// SCHEDA DEL GIOCATORE in tre parti: Attributi (che cosa sa fare), Prestazioni (che cosa ha fatto), Sviluppo (dove puo' arrivare). Prima era un unico elenco lungo
const DET_TABS=[['att','Attributi'],['pre','Prestazioni'],['svi','Sviluppo']],detTab={};
function detailHTML(p){
  const sure=(p.sk|0)>=3,c=p.car,ss=c?c.ss:null,pos=posOf(p),tab=detTab[p.full]||'att';
  const tabs=`<div class="seg dtabs">${DET_TABS.map(t=>`<button type="button" class="sg${tab===t[0]?' on':''}" data-dtab="${t[0]}" data-pid="${p.id}">${t[1]}</button>`).join('')}</div>`;
  let body='';
  if(tab==='att'){
    const bar=k=>{const v=p.s[k],cp=sure?capX(p,k):0;return `<div class="ab"><span>${LBL[k]}</span><span class="abb"><i style="width:${v}%;background:${barColor(v)}"></i>${cp>v?`<u style="left:${cp}%" title="limite ${cp}"></u>`:''}</span><b>${v}</b></div>`;};
    const stats=CATS.map(ct=>`<div class="abg"><h4>${ct.name} <b>${catLevel(p,ct)}</b></h4>${ct.keys.map(bar).join('')}</div>`).join('');
    const rr=['H','C','D'].map(r=>`<span class="${pos===r?'on':''}">${POS_NAME[r]} ${Math.round(rate(p.s,r))}</span>`).join('');
    const tr=p.trait&&TRAITS[p.trait]?`<div class="dtr"><b>${TRAITS[p.trait][0]}</b>: ${TRAITS[p.trait][1].toLowerCase()}.</div>`:'';
    body=`<div class="drole">${rr}</div>${tr}<div class="dg abgrid">${stats}</div>${rosterCmp(p)}`;
  }else if(tab==='pre'){
    const per=(x,n)=>n?(x/n).toFixed(1):'–',lm=p.lm;
    const col=(t,x)=>`<div class="dpc"><b>${t}</b>${x?`<span>Partite<i>${x.mp}</i></span><span>Mete<i>${x.g}</i></span><span>Assist<i>${x.a}</i></span><span>Difese<i>${x.b}</i></span><span>Voto<i>${per(x.g*2+x.a*2+x.b*3,x.mp)}</i></span>`:'<small>nessuna partita</small>'}</div>`;
    const st=`<div class="dp3">${col('Ultima partita',lm?{mp:1,g:lm.g,a:lm.a,b:lm.b}:null)}${col('Stagione',ss&&ss.mp?ss:null)}${col('Carriera',c&&c.mp?c:null)}</div>`;
    const md=medalsOf(p),medals=md.length?`<div class="medals">${md.map(m=>`<span class="md2" style="--mc:${m.c}"><i>${m.n}</i>${m.lab}</span>`).join('')}</div>`:'<div class="dst">Ancora nessun premio o titolo.</div>';
    const mk=moodKey(p),mood=p.mood===2?'chiede la cessione':(p.mood===1?'scontent'+oa(p):(p.idle>=4?'gioca poco ('+p.idle+' partite fuori)':'sereno'));
    body=`${st}${medals}<div class="dst">${moodFace(mk)} umore: ${mood} · condizione ${Math.round(p.cond)}${p.cond<45?' <b style="color:var(--bad);font-weight:400">(bassa: rende meno, più prese mancate e rischio di infortunio)</b>':''} ${p.hang?` · <b style="color:var(--bad);font-weight:400">serata storta: −${Math.round(p.hang*100)}% nella prossima partita</b>`:''} · stipendio ${Math.round(wageOf(p))} a stagione${wageRes(p)?(wagePart(p)<0.5?' (riserva: ne paghi un quarto)':' (riserva: ne paghi metà)'):''}${SV.lineO.includes(p.full)&&SV.lineD.includes(p.full)?` · <b style="color:var(--bad);font-weight:400">in entrambe le linee: rende ${DBL_PEN} in meno e si stanca il doppio</b>`:''}${(p.injC|0)?' · infortuni seri: '+p.injC:''}${p.inj?` · <b style="color:var(--bad);font-weight:400">${p.abs?'indisponibile':'infortunat'+oa(p)}, ${p.inj} ${p.inj>1?'partite':'partita'}</b>`:''}</div>${goalLineHTML(p)}${duoHTML(p)}${p.aw&&p.aw.length?`<div class="dst"><b style="color:var(--gold);font-weight:400">Premi</b>: ${p.aw.map(a=>esc(a.k)+' (S'+a.s+')').join(', ')}</div>`:''}`;
  }else{
    const ret=p.ret===1?'<b style="color:#c9a0ff;font-weight:400">si ritira a fine stagione</b>':(retScore(p)>-1.5?'<b style="color:#c9a0ff;font-weight:400">pensa al ritiro</b>':(p.age>=30?'ritiro lontano':''));
    body=`<div class="dst">Potenziale ${potTxt(p)}${sure?' (certo)':''} · crescita ${(p.sk|0)>=2?devLabel(p.dev):'da osservare'} · ${p.age} anni${ret?' · '+ret:''}${(p.ext|0)?` · ha superato il proprio limite ${p.ext} ${p.ext>1?'volte':'volta'} su ${EXT_MAX}`:''}</div>${histHTML(p)}${roomHTML(p,sure)}${specHTML(p)}<div class="dst scr">${scoutReport(p)}</div>`;
  }
  if(tab==='svi')body+=pNewsHTML(p);   // le ultime notizie su di lui (prima solo nella Posta)
  if(tab==='svi')body+=`<div class="dst"><b style="color:#7fd8ff;font-weight:400">Allenamento</b>: <button type="button" class="sec${p.pri?' onb':''}" data-pri="${p.id}">${p.pri?'★ Priorità del programma':'Segna come priorità'}</button> <span>${p.pri?'il programma automatico gli riserva un lavoro individuale':'fino a 3 giocatori: il programma automatico allena prima loro'}</span></div>`;
  return `${tabs}${body}${nickEdit===p.id?`<div class="dst nkrow"><label>Soprannome <input type="text" id="nkIn" translate="no" maxlength="${NICK_MAX}" value="${esc(p.nick||'')}" placeholder="${esc(p.sur||p.name)}"></label><button type="button" class="go sm" data-nkok="${p.id}">OK</button><button type="button" class="sec" data-nkx="1">Annulla</button></div>`:''}<div class="dact"><button type="button" class="sec" data-rest="${p.id}"${p.inj||p.cond>=95?' disabled':''} title="Salta la prossima partita e recupera ${RIPOSO_COND} di condizione">Riposo</button><button type="button" class="sec" data-talk="${p.id}"${(!p.mood&&(p.idle|0)<2&&SV.mor>=40)||SV.cash<TALK_COST?' disabled':''} title="Costo ${TALK_COST}: solleva l’umore, ma funziona meno se lo ripeti">Colloquio · ${TALK_COST}</button><button type="button" class="sec" data-nick="${p.id}">Soprannome</button>${sure?'':`<button type="button" class="sec" data-scout="${p.id}"${SV.cash<scoutCost(p)?' disabled':''}>Osserva (${scoutCost(p)} crediti)</button>`}<button type="button" class="sec" data-sell="${p.id}"${SQ.length>SQ_MIN?'':' disabled'}>${sellArm===p.id?'Conferma la cessione':'Cedi'} (+${sellValue(p)})</button></div>`;
}
$('rBox').addEventListener('change',e=>{const so=e.target.closest('[data-rsort]');if(so){rSort=so.value;renderRoster();return;}const s=e.target.closest('[data-cmp]');if(!s)return;const p=SQ[+s.dataset.cmp];if(p){cmpWith[p.full]=s.value;renderRoster();}});
// ROSA A CARTE: ritratto, ruolo colorato, cognome (o soprannome), stelle, condizione e umore; le linee si vedono dai bollini A (attacco) e D (difesa)
// colori dei ruoli: verde acqua, ambra, viola (non il blu e il rosso delle due squadre in campo, che facevano pensare alla divisa)
const ROLE_COL={H:'#1f9e8f',C:'#e8a020',D:'#8a52d6'},ROLE_ABB={H:'HAN',C:'CUT',D:'DEF'};
function cardHTML(p){
  const pos=posOf(p),v=ovr(p),inO=SV.lineO.includes(p.full),inD=SV.lineD.includes(p.full);
  return `<button type="button" class="pcard${p.inj?' inj':''}${(inO||inD)?' on':''}" data-card="${p.id}" style="--rc:${ROLE_COL[pos]||'#2f7bff'}" aria-label="${esc(pname(p))}, ${POS_NAME[pos]}, ${starsOf(v)} stelle">
    <span class="pch"><b>${ROLE_ABB[pos]||''}</b><b class="ov pov ${ovrCls(v)}">${v}</b></span>
    <span class="pca">${avatar(p,46)}${p.star?'<i class="stb">★</i>':''}</span>
    <span class="pcn" translate="no">${esc(p.nick||p.name)}</span>
    ${starsHTML(starsOf(v))}
    ${condBar(p.cond)}
    <span class="pcl">${moodFace(moodKey(p))}<i class="${inO?'a':''}">A</i><i class="${inD?'d':''}">D</i>${p.inj?`<em>${p.abs?'IND':'INF'} ${p.inj}</em>`:(p.hang?`<em>−${Math.round(p.hang*100)}%</em>`:(p.ret===1?'<em class="r">ULT</em>':''))}</span>
  </button>`;
}
// scheda a tutto schermo di un giocatore (dalla vista a carte): intestazione, linee, schede Attributi/Prestazioni/Sviluppo e azioni
function cardPanel(p){
  const v=ovr(p),pos=posOf(p),inO=SV.lineO.includes(p.full),inD=SV.lineD.includes(p.full),mk=moodKey(p),i=SQ.indexOf(p);
  return `<div class="pcov" data-pcx="1"><div class="pcpanel" style="--rc:${ROLE_COL[pos]||'#2f7bff'}">
    <div class="pcph"><span class="pcav">${avatar(p,54)}</span><div class="pcti"><h3>${esc(p.label||p.name)}${p.nick?` <small>«${esc(p.nick)}»</small>`:''}${p.star?'<span class="stb">★</span>':''}${traitBadge(p)}</h3><p>${POS_NAME[pos]} · ${p.age} anni · ${moodFace(mk)} ${MOOD_TXT[mk]}</p>${starsHTML(starsOf(v))} <b class="ov ovbig ${ovrCls(v)}">${v}</b> <span class="pot">pot. ${potTxt(p)}</span></div>
    <div class="pcln"><button type="button" class="lb${inO?' on':''}" data-line="lineO" data-id="${p.id}">ATT</button><button type="button" class="lb d${inD?' on':''}" data-line="lineD" data-id="${p.id}">DIF</button></div><button type="button" class="pcnv" data-pcn="-1" aria-label="Giocatore precedente">‹</button><button type="button" class="pcnv nx" data-pcn="1" aria-label="Giocatore successivo">›</button><button type="button" class="pcx" data-pcx="1" aria-label="Chiudi">✕</button></div>
    <div class="pcbd">${rosterMsg?`<p class="rmsg">${rosterMsg}</p>`:''}${detailHTML(p)}</div></div></div>`;
}
function renderRoster(){
  rFilt='all';   // niente filtri per linea o ruolo: erano troppe scritte (resta l'ordinamento, e la tabella mostra le linee di ognuno)
  const inO=new Set(SV.lineO),inD=new Set(SV.lineD);
  const ord=SQ.filter(R_FILT[rFilt]?R_FILT[rFilt][1]:()=>true).sort((a,b)=>R_SORT[rSort][1](a,b)||ovrX(b)-ovrX(a)||a.name.localeCompare(b.name));
  rOrd=ord.map(p=>p.id);   // l'ordine che vedi: le frecce della scheda scorrono quello
  const cnt=k=>SQ.filter(R_FILT[k][1]).length;
  const bar=`<div class="rbar"><div class="seg rview"><button type="button" class="sg${rView==='c'?' on':''}" data-rv="c">Carte</button><button type="button" class="sg${rView==='t'?' on':''}" data-rv="t">Tabella</button></div><label class="rsort">Ordina per <select class="qs" data-rsort="1">${Object.keys(R_SORT).map(k=>`<option value="${k}"${rSort===k?' selected':''}>${R_SORT[k][0]}</option>`).join('')}</select></label></div>`;
  $('rTop').innerHTML=`${infoB('rost')}<span>Rosa <b>${SQ.length}</b>/${SQ_MAX}</span>${lineSum('lineO','Attacco')}${lineSum('lineD','Difesa')}<span class="ract"><button type="button" class="sec" id="rAuto">Linee consigliate</button><button type="button" class="sec" id="rSmart" aria-pressed="${!!SV.autoSub}">Cambi intelligenti: ${SV.autoSub?'sì':'no'}</button></span>`;
  const head='<tr><th>Giocatore</th><th>OVR</th><th>POT</th><th>Cond</th><th>Linee</th><th></th></tr>';
  const row=p=>{
    const op=openDet.has(p.id),v=ovr(p);
    return `<tr class="pl" data-id="${p.id}"><td><span class="rn">${avatar(p,30)}<span>${moodFace(moodKey(p))} ${esc(p.label||p.name)}${p.nick?` <small class="nk">«${esc(p.nick)}»</small>`:''}${p.star?'<span class="stb">★</span>':''}${traitBadge(p)}${p.ret===1?'<span class="tg r">ultima stagione</span>':''}${p.mood===2?'<span class="tg m">chiede la cessione</span>':(p.mood===1?`<span class="tg m">scontent${oa(p)}</span>`:'')}<small class="rl${p.inj?' bad':''}">${p.age} anni · ${POS_NAME[posOf(p)]}${p.aw&&p.aw.length?' · '+p.aw.length+(p.aw.length>1?' premi':' premio'):''}${p.inj?` · ${p.abs?'indisponibile':'infortunat'+oa(p)} ${p.inj} ${p.inj>1?'partite':'partita'}`:''}</small></span></span></td><td><b class="ov ${ovrCls(v)}">${v}</b></td><td class="pot">${potTxt(p)}</td><td>${condBar(p.cond)}</td><td class="lnb"><button type="button" class="lb${inO.has(p.full)?' on':''}" data-line="lineO" data-id="${p.id}">ATT</button><button type="button" class="lb d${inD.has(p.full)?' on':''}" data-line="lineD" data-id="${p.id}">DIF</button></td><td><button type="button" class="dbtn" data-d="${p.id}" aria-expanded="${op}" aria-label="Scheda di ${esc(p.label||p.name)}">${op?'▴':'▾'}</button></td></tr>`+(op?`<tr class="dt"><td colspan="6">${detailHTML(p)}</td></tr>`:'');
  };
  const warn=(SV.lineO.length<7||SV.lineD.length<7)?'Una linea ha meno di 7 giocatori: alla partita verrà completata con i migliori disponibili.':(SQ.some(p=>p.inj&&(inO.has(p.full)||inD.has(p.full)))?'Un giocatore in linea è indisponibile: al suo posto gioca il migliore disponibile dello stesso ruolo.':(SV.lineO.some(n=>inD.has(n))?`${SV.lineO.filter(n=>inD.has(n)).length===1?'1 giocatore':SV.lineO.filter(n=>inD.has(n)).length+' giocatori'} in entrambe le linee: −${DBL_PEN} in partita e fatica doppia.`:''));
  $('rBox').innerHTML=`${infoX('rost',ROST_INFO)}${(rosterMsg&&!(rView==='c'&&cardOpen!==null))||warn?`<p class="rmsg">${(rView==='c'&&cardOpen!==null)?warn:(rosterMsg||warn)}</p>`:''}${bar}${ord.length?(rView==='c'?`<div class="pgrid">${ord.map(cardHTML).join('')}</div>`:`<div class="roster-table" tabindex="0" role="region" aria-label="Tabella della rosa, scorrevole orizzontalmente"><table class="rt">${head}${ord.map(row).join('')}</table></div>`):'<p class="note">Nessun giocatore con questo filtro.</p>'}${rView==='c'&&cardOpen!==null&&SQ[cardOpen]?cardPanel(SQ[cardOpen]):''}`;
}
const barColor=st=>`hsl(${Math.round(Math.max(0,Math.min(100,st))*1.2)},70%,45%)`;
let forcedSubs=false;
// avviso sul giocatore selezionato per il cambio (nei Cambi e nella Rosa)
function selBanner(){
  if(swapSel===null)return '';
  const p=SQ[swapSel],inL=T[0].some(q=>q.id===swapSel);
  return `<div class="selbar"><b translate="no">${esc(p.name)}</b> · scegli chi inserire al suo posto</div>`;
}
const swapRole=id=>{   // 'sel' selezionato, 'tgt' puo' essere scambiato con lui, 'dim' non c'entra
  if(swapSel===null)return '';
  if(swapSel===id)return 'sel';
  const inL=i=>T[0].some(q=>q.id===i);
  return (inL(swapSel)!==inL(id)&&!(!inL(id)&&SQ[id].inj))?'tgt':'dim';
};
function renderLineupBox(){
  // l'Overall accanto al nome: senza, per scegliere chi entra bisognava ricordarsi la rosa a memoria; e' quello vero (ovrB), non quello della forma del giorno
  const on=new Set(T[0].map(p=>p.id));
  // «D»: i 7 migliori in difesa della rosa (valutazione di ruolo D, senza la forma del giorno), per scegliere a colpo d'occhio chi far entrare nella linea di difesa
  const dTop=new Set(SQ.filter(p=>!p.inj).sort((a,b)=>rate(b.b||b.s,'D')-rate(a.b||a.s,'D')).slice(0,7).map(p=>p.id));
  const chip=p=>`<button type="button" class="${on.has(p.id)?'on':''} ${swapRole(p.id)}${p.inj?' inj':''}" data-id="${p.id}"><span class="rn"><span class="lu-face">${avatar(p,26)}${dTop.has(p.id)?'<span class="dbd" title="Tra i 7 più forti in difesa">D</span>':''}</span><span translate="no">${esc(p.name)}<small>${p.inj?`${p.abs?'indisponibile':'infortunat'+oa(p)}, ${p.inj} ${p.inj>1?'partite':'partita'}`:(p.role==='H'?'handler':'cutter')}</small></span><b class="ov luov ${ovrCls(ovrB(p))}">${ovrB(p)}</b></span><span class="eb"><i style="width:${Math.round(p.st)}%;background:${barColor(p.st)}"></i></span></button>`;
  $('subBox').innerHTML=`${selBanner()}<p class="lu-h lu-hr">In campo${blockIds(blockDef())?`<button type="button" class="sec lu-all" data-all="1" title="Fa entrare i 7 migliori della panchina al posto di tutti quelli in campo">Cambia tutti e 7</button>`:''}</p><div class="lu">${T[0].map(chip).join('')}</div><p class="lu-h">Panchina</p><div class="lu">${SQ.filter(p=>!on.has(p.id)).map(chip).join('')}</div>`;
  $('bSubGo').disabled=mustSub();$('bSubAuto').classList.toggle('hidden',!T[0].some(p=>p.inj));
}
function standingsHTML(sr){
  sr=sr||SV.sr;const names=SV.mem[sr],t=lgTab(sr),ord=ranking(t,names),n=ord.length;
  const rows=ord.map((nm,pos)=>{
    const cls=[nm===SV.team?'me':'',(sr!=='A'&&pos<PROMO)?'up':'',(sr!=='C'&&pos>=n-PROMO)?'dn':''].filter(Boolean).join(' ');
    return `<tr${cls?` class="${cls}"`:''}><td>${pos+1}. ${crest(nm,15)} ${nm}<span class="tp">${Math.round(teamPower(nm)||0)}</span></td><td>${t[nm].w+t[nm].l}</td><td>${t[nm].w}</td><td>${t[nm].l}</td><td>${t[nm].pf-t[nm].pa}</td><td><b>${t[nm].pts}</b></td></tr>`;
  }).join('');
  return `<div style="overflow-x:auto"><table class="rt"><tr><th>Squadra e forza</th><th data-lgk="th-G">G</th><th data-lgk="th-V">V</th><th data-lgk="th-S">S</th><th>Diff</th><th>Pt</th></tr>${rows}</table></div>`;
}
let evSr='';
$('eBody').addEventListener('click',e=>{const b=e.target.closest('#evTabs [data-sr]');if(!b)return;evSr=b.dataset.sr;renderEvent();});
let eventPage='table';
const EVENT_PAGES=[['table','Classifica'],['calendar','Calendario'],['stats','Statistiche'],['final','Fase finale']];
function eventPages(active=eventPage){
  return `<nav class="seg evpages" aria-label="Viste della lega">${EVENT_PAGES.map(([id,label])=>`<button type="button" class="sg${active===id?' on':''}" data-evpage="${id}"${active===id?' aria-current="page"':''}>${label}</button>`).join('')}</nav>`;
}
function eventCalendar(){
  const results=SV.res||[],next=nextMatch(),regular=regularPhase(),rows=[];
  const add=(label,name,result,pending)=>{
    if(!name&&!result)return;
    const status=result?(result.su>result.so?'w':'l'):pending?'n':'';
    const score=result?`${result.su} – ${result.so}`:pending?'Prossima':'Da giocare';
    rows.push(`<li class="${status}"><span>${esc(label)} · ${esc(result?.opp||name)}</span><strong>${score}</strong></li>`);
  };
  if(isUS()){
    let round=0,cross=0;
    US_CAL.forEach((kind,i)=>{
      const played=i<(SV.us.ci|0);
      if(!played&&!regular)return;
      const upcoming=regular&&i===(SV.us.ci|0);
      if(kind==='c'){
        const result=results[round];
        if(!played||result)add(`Giornata ${round+1} di Conference`,oppAt(round),result,upcoming);
        round++;
      }else{
        const result=SV.us.xl?.[cross];
        if(!played||result)add(`Interregionale ${cross+1}`,usCrossOpp(cross),result,upcoming);
        cross++;
      }
    });
  }else{
    let played=0,marked=false;
    for(let round=0;round<SV.sched.length;round++){
      const name=oppAt(round);
      if(!name)continue;
      const label=`Giornata ${round+1}`;
      if(round<SV.round){
        const result=results[played++];
        if(result)add(label,name,result,false);
      }else if(regular){
        add(label,name,null,!marked);
        marked=true;
      }
    }
  }
  if(isLN()&&SV.ln.F&&SV.event==='camp'){
    const F=SV.ln.F;
    for(const lv of [...(F.pools||[]),...F.lv]){
      lv.R.forEach((round,rd)=>round.forEach(([a,b,sa,sb],k)=>{
        if(!a||!b||a!==SV.team&&b!==SV.team)return;
        const home=a===SV.team,opp=home?b:a;
        const result=sa===null?null:{opp,su:home?sa:sb,so:home?sb:sa};
        add(lnLvLabel(lv,rd,k),opp,result,!result&&next?.name===opp&&SV.po?.round===rd);
      }));
    }
  }else if(next&&!regular)add(next.label,next.name,null,true);
  return rows.length?`<ul class="elist">${rows.join('')}</ul>`:'<p class="note">Il calendario comparirà quando inizierà il campionato.</p>';
}
$('eBody').addEventListener('click',e=>{
  const button=e.target.closest('[data-evpage]');
  if(!button)return;
  eventPage=button.dataset.evpage;renderEvent();
  $('eBody').querySelector(`[data-evpage="${eventPage}"]`)?.focus();
});
function renderEvent(){
  $('eCards').classList.remove('mini','solo');
  if(isUS())return renderEventUS();   // Classifica del campionato USA: 15-usa-schermate.js
  if(isLN())return renderEventLN();   // Classifica delle leghe europee: 19-leghe-schermate.js
  const cs=SV.done?`${SERIES_NAME[SV.sr]}, stagione conclusa`:(SV.po&&SV.po.on?`${SERIES_NAME[SV.sr]}, ${PO_NAME[SV.po.kind].toLowerCase()}`:`${SERIES_NAME[SV.sr]}, giornata ${SV.round+1} di ${totalRounds()}`);
  $('eCards').innerHTML=
    `<button type="button" class="ecard${SV.event==='camp'?' on':''}" data-e="camp"><strong>Campionato</strong><small>Serie A, B e C, girone unico di sola andata. A: playoff fra le prime 4, prime 3 all’EUCF. B e C: 1ª promossa, 2ª-5ª spareggio per la promozione. Retrocedono le ultime 2. ${cs}.</small></button>`+
    (SV.euUnlocked
      ?`<button type="button" class="ecard${SV.event==='eu'?' on':''}" data-e="eu"><strong>Campionato europeo (EUCF)</strong><small>${EU_FIELD_TXT} ${euCardSub()}</small></button>`
      :`<button type="button" class="ecard" data-e="eu" disabled><strong>Campionato europeo</strong><small>${euQualifiedPending()?'Qualificati: apri il torneo dal riepilogo.':'Per qualificarti: prime 3 della Serie A dopo i playoff, o quarta più forte fra i campionati.'}</small></button>`);
  let body='';
  if(SV.event==='camp'){
    if(!SV.lg||!SV.lg[evSr])evSr=SV.sr;
    let endH='';
    if(SV.done)endH=endSeasonHTML({});
    body+=endH;
    body+=eventPages();
    if(eventPage==='calendar'){$('eBody').innerHTML=body+eventCalendar();return;}
    if(eventPage==='stats'){$('eBody').innerHTML=body+(leadersHTML()||'<p class="note">Le statistiche compariranno dopo le prime partite.</p>');return;}
    if(eventPage==='final'){
      const po=SV.po?.on?poBracketHTML(SV.po):SV.next?.po?poBracketHTML(null,SV.next.po):'';
      $('eBody').innerHTML=body+(po||'<p class="note">Il tabellone sarà disponibile dopo la stagione regolare.</p>');
      return;
    }   // a stagione conclusa il riepilogo, i premi e il tasto per ripartire stanno in cima: prima erano in fondo a una pagina lunga
    body+=`<div class="seg" id="evTabs">${['A','B','C'].map(s=>`<button type="button" class="sg${evSr===s?' on':''}" data-sr="${s}">${SERIES_NAME[s]}${s===SV.sr?' (tua)':''}</button>`).join('')}</div>`;
    body+=`<p class="estat">${SERIES_NAME[evSr]}, stagione ${SV.season}${evSr!=='A'?', in verde chi sale':''}${evSr!=='C'?`${evSr!=='A'?' e in rosso':', in rosso'} chi scende`:''}${evSr!==SV.sr&&SV.lg[evSr]?` · giornata ${SV.lg[evSr].round} di ${SV.lg[evSr].sched.length}`:''}</p>`;
    if(SV.po&&SV.po.on&&evSr===SV.sr)body+=`<h3 class="eh">${PO_NAME[SV.po.kind]}</h3>${poBracketHTML(SV.po)}`;
    else if(SV.done&&SV.next&&SV.next.po&&evSr===SV.sr)body+=`<h3 class="eh">${PO_NAME[SV.next.po.kind]}</h3>${poBracketHTML(null,SV.next.po)}`;
    body+=standingsHTML(evSr);
    if(evSr!==SV.sr&&SV.lg[evSr]&&SV.lg[evSr].last.length)body+=`<h3 class="eh">Ultima giornata in ${SERIES_NAME[evSr]}</h3><ul class="elist">${SV.lg[evSr].last.map(m=>`<li class="${m[2]>m[3]?'w':'l'}"><span>${esc(m[0])} – ${esc(m[1])}</span><span>${m[2]} – ${m[3]}</span></li>`).join('')}</ul>`;
    if(evSr===SV.sr&&SV.riv)body+=`<p class="note" style="margin:8px 0 0">${derbyTxt()}.</p>`;
    if(SV.story&&SV.story.length)body+=`<h3 class="eh">Dal campionato</h3><ul class="elist">${SV.story.slice(0,6).map(x=>`<li><span>${esc(x.txt)}</span><span>S${x.s}·G${x.r}</span></li>`).join('')}</ul>`;
  }else{
    body+=euView();   // EUCF: gironi e tabellone (18-eucf-schermate.js)
  }
  $('eBody').innerHTML=body;
}
// riepilogo di una linea in alto nella Squadra: quanti sono, la forza media e che cosa non va (infortunati, stanchi, chi gioca in entrambe)
function lineSum(k,lab){
  const L=SV[k].map(byFull).filter(Boolean),n=L.length,avg=n?Math.round(L.reduce((a,p)=>a+ovr(p),0)/n):0;
  const inj=L.filter(p=>p.inj).length,tired=L.filter(p=>!p.inj&&p.cond<50).length,both=L.filter(p=>SV.lineO.includes(p.full)&&SV.lineD.includes(p.full)).length;
  const warn=[n<7?`mancano ${7-n}`:'',inj?`${inj} indisponibil${inj>1?'i':'e'}`:'',tired?`${tired} stanc${tired>1?'hi':'o'}`:''].filter(Boolean).map(t=>lgTr(t));   // «in entrambe» lo dice l'avviso sotto, una volta sola: qui resta il colore
  const lv=n<7||inj?'bad':(warn.length||both?'warn':'ok'),tip=warn.concat(both?[both+' in entrambe le linee']:[]).join(', ')||'Linea completa';
  return `<span class="lsum ${lv}" title="${esc(tip)}"><i></i>${lab} <b>${n}/7</b>${n?` · forza <b>${avg}</b>`:''}${warn.length?` <small>${warn.join(' · ')}</small>`:''}</span>`;
}
