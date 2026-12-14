/* ---- menu di inizio meta ---- */
const ATTS=[
  {id:'vert',name:'Verticale',desc:'Fila al centro. Apertura: uno viene sotto sul lato aperto, uno va lungo sull’altro. Forte contro l’uomo, soffre la zona.',pos:[[.1,.5],[.24,.15],[.24,.85],[.45,.5],[.58,.5],[.71,.5],[.84,.5]]},
  {id:'horz',name:'Orizzontale',desc:'Cutter in linea larga. Apertura: il cutter interno va lungo, quello accanto viene incontro. Allarga e batte la zona; contro l’uomo che forza dentro fatica.',pos:[[.1,.5],[.24,.12],[.24,.88],[.48,.1],[.56,.37],[.64,.63],[.72,.9]]},
  {id:'hex',name:'Esagono',desc:'Tutti spaziati: molti tagli corti. Buono contro gli aiuti, la zona lo chiude.',pos:[[.14,.25],[.14,.75],[.36,.08],[.36,.92],[.56,.5],[.8,.25],[.8,.75]]}
];
ATTS.push({id:'side',name:'Stack laterale',desc:'Cutter in fila su un lato: mezzo campo libero per i tagli in isolamento. Solido contro ogni marcatura a uomo, meno efficace contro la zona.',pos:[[.1,.5],[.24,.2],[.3,.36],[.46,.85],[.58,.85],[.7,.85],[.82,.84]]});
ATTS.push({id:'weave',name:'Weave',desc:'Tre handler che si passano il disco in diagonale correndosi davanti. Guadagna metri contro la zona; contro gli aiuti i passaggi corti si complicano.',pos:[[.1,.5],[.18,.2],[.06,.8],[.42,.12],[.52,.38],[.62,.62],[.72,.88]]});
ATTS.push({id:'t1',name:'T1',desc:'Sequenza: un cutter taglia verso il disco, poi taglio in meta o di rientro. Il più efficace, ma se lo ripeti l’IA lo riconosce. Si segue alla lettera con Visione alta.',pos:[[.19,.51],[.09,.13],[.09,.90],[.5,.06],[.5,.36],[.5,.63],[.5,.93]]});
ATTS.push({id:'i34',name:'1 in 3-4',desc:'Sequenza: quattro cutter in fila larga. Due vengono incontro, uno va lungo; di solito chi è andato lungo torna incontro e poi si lancia lungo a chi va in meta. Si segue alla lettera con Visione alta.',pos:[[.17,.5],[.07,.2],[.07,.8],[.44,.08],[.44,.37],[.44,.63],[.44,.92]]});
const DEFS=[
  {id:'man_out',name:'Uomo, forza fuori',desc:'Il marcatore chiude il centro: il disco va verso la linea laterale.',pos:[[.1,.5],[.26,.15],[.26,.85],[.46,.5],[.6,.5],[.74,.5],[.88,.5]]},
  {id:'man_in',name:'Uomo, forza dentro',desc:'Il marcatore chiude la linea laterale: lanci verso il centro.',pos:[[.1,.5],[.26,.15],[.26,.85],[.46,.5],[.6,.5],[.74,.5],[.88,.5]]},
  {id:'zone',name:'Zona a coppa',desc:'Tre sul disco a coppa, quattro dietro per chiudere gli spazi.',pos:[[.2,.5],[.32,.22],[.32,.78],[.55,.16],[.55,.84],[.8,.34],[.8,.66]]},
  {id:'man_poach',name:'Uomo con aiuti',desc:'Chi marca un uomo lontano dal disco scala sulle linee di passaggio: più intercetti, ma un taglio improvviso lo trova in ritardo.',pos:[[.1,.5],[.26,.15],[.26,.85],[.42,.5],[.52,.5],[.62,.5],[.72,.5]]}
];
function icon(o,col){
  const dots=o.pos.map(p=>`<rect x="${(p[0]*100-2.6).toFixed(1)}" y="${(p[1]*50-4.2).toFixed(1)}" width="5.2" height="8.4" fill="${col}" stroke="#10131f" stroke-width="1.2"/>`).join('');
  return `<svg viewBox="0 0 100 50" preserveAspectRatio="none" aria-hidden="true"><rect x="1" y="1" width="98" height="48" fill="none" stroke="rgba(255,255,255,.55)"/>${dots}</svg>`;
}
const SCHEME_LV={vert:0,horz:0,man_out:0,man_in:0,side:1,zone:1,hex:2,weave:2,man_poach:2,t1:3,i34:3};
const careerSchemes=(list,lv=staffLv('ana'))=>list.filter(o=>SCHEME_LV[o.id]<=lv);
function useCareerSchemes(sch){
  return {
    att:careerSchemes(ATTS).some(o=>o.id===sch?.att)?sch.att:'vert',
    def:careerSchemes(DEFS).some(o=>o.id===sch?.def)?sch.def:'man_out'
  };
}
function buildOpts(box,list,col,cur,set,career){
  box.innerHTML='';
  for(const o of list){
    const b=document.createElement('button');b.className='opt'+(o.id===cur?' on':'');b.type='button';
    const level=SCHEME_LV[o.id];
    b.disabled=career&&level>staffLv('ana');
    b.innerHTML=icon(o,col)+`<strong>${o.name}</strong><span>${b.disabled?'Richiede analista di livello '+level:o.desc}</span>`;
    b.addEventListener('click',()=>{set(o.id);for(const x of box.children)x.classList.remove('on');b.classList.add('on');});
    box.appendChild(b);
  }
}
function openSchemes(first,fromHome){
  if(G.primi)tutEv('schemi');
  G.schemeOpen=true;$('menu').classList.remove('hidden');$('over').classList.add('hidden');
  $('mTitle').textContent='Schemi';
  $('mScore').textContent=`${G.myName||'Blu'} ${G.score[0]} – ${G.score[1]} ${G.oppName||'Rossi'}`;
  $('hAtt').textContent='Attacco';$('hDef').textContent='Difesa';
  // a inizio meta si sceglie solo lo schema che serve: se difendi (tiri tu il pull) quello difensivo, se attacchi quello d'attacco
  const role=(G.inMatch&&G.mode==='ready'&&!fromHome)?(G.pullTeam===0?'def':'att'):'both';
  $('hAtt').parentElement.classList.toggle('hidden',role==='def');$('hDef').parentElement.classList.toggle('hidden',role==='att');
  $('mSub').textContent=(role==='def'?'In questa meta difendi: scegli lo schema difensivo.':(role==='att'?'In questa meta attacchi: scegli lo schema d’attacco.':'Restano quelli scelti finché non li cambi.'))+(G.inMatch&&G.idn&&G.idn[1]&&G.idn[1].tags.length?' Stile degli avversari: '+G.idn[1].tags.map(t=>lgTr(t)).join(', ')+'.':'');
  const career=!QM.on&&!G.drill&&G.inMatch;
  const choose=(side,id)=>{G.sch[side]=id;if(career&&!G.primi)SV.scheme={...G.sch};};
  buildOpts($('optAtt'),ATTS,'#2f7bff',G.sch.att,v=>choose('att',v),career);
  buildOpts($('optDef'),DEFS,'#ff4b4b',G.sch.def,v=>choose('def',v),career);
  $('mTip').textContent=first?'Nella prima partita trovi i Primi passi. Apri la guida dal menu di pausa (II).':'';
}
// riepilogo: rendimento delle linee (O = mete in cui ricevi il pull, D = quelle in cui lo tiri), schemi usati e migliori in campo
// i migliori in campo della tua squadra (mete, assist e difese contano di piu', poi i lanci riusciti)
const overBest=()=>SQ.filter(p=>p.m&&p.m.pts>0).map(p=>{const m=p.m,t=m.lan[0]+m.lan[1]+m.spa[0]+m.spa[1]+m.buc[0]+m.buc[1],ok=m.lan[0]+m.spa[0]+m.buc[0];return {p,sc:(m.g|0)*3+(m.a|0)*3+(m.dif|0)*3+ok*0.3+(p.xpLast||0)*0.1,g:m.g|0,a:m.a|0,b:m.dif|0,c:t?Math.round(ok/t*100)+'%':'–'};}).sort((a,b)=>b.sc-a.sc).slice(0,3);
function overMoreHTML(){
  const L=G.ptLog||[],o=L.filter(x=>x.rec===0),d=L.filter(x=>x.rec===1),hold=o.filter(x=>x.by===0).length,brk=d.filter(x=>x.by===0).length;
  let h=`<div class="omore"><div><b>In attacco</b> (ricevi il pull): ${hold} mete su ${o.length}${o.length?' ('+Math.round(hold/o.length*100)+'%)':''}</div><div><b>In difesa</b> (tiri il pull): ${brk} break su ${d.length}${d.length?' ('+Math.round(brk/d.length*100)+'%)':''}</div>`;
  const sch=(R,N,lab)=>{const ks=Object.keys(R||{}).filter(k=>R[k][0]);return ks.length?`<div><b>${lab}</b>: ${ks.map(k=>`${lgTr(N[k]||k)} ${R[k][1]}/${R[k][0]}`).join(' · ')}</div>`:'';};
  h+=sch(G.schR,ATT_NAME,'Schemi d’attacco (mete su possessi)')+sch(G.defR,DEF_NAME,'Difese (mete subite su possessi avversari)');
  const pl=overBest();
  if(pl.length)h+=`<div class="otop"><span class="hd">Migliori</span><span class="hd">Mete</span><span class="hd">Assist</span><span class="hd">Difese</span><span class="hd">Lanci</span>${pl.map((x,i)=>`<span translate="no">${i===0?'★ ':''}${esc(x.p.label||x.p.name)}</span><span>${x.g}</span><span>${x.a}</span><span>${x.b}</span><span>${x.c}</span>`).join('')}</div>`;
  return h+'</div>';
}
// partite che contano: carriera, torneo, Ultimate Team (non la partita veloce ne' gli allenamenti)
const matchCounts=()=>!!G.inMatch&&!G.recorded&&!G.drill&&(!QM.on||UT.on||TN.on);
// abbandono di una partita che conta: sconfitta a tavolino. L'avversario arriva al punteggio che chiude la partita, il tuo resta quello che era
function forfeitMatch(){
  ppStop();
  if(!matchCounts())return false;
  $('half').classList.add('hidden');G.paused=false;G.schemeOpen=false;
  G.score=[Math.min(G.score[0],G.target-1),G.target];G.mode='over';G.forfeit=true;
  showOver();return true;
}
function recordFinishedMatch(){
  if(!G.inMatch||G.recorded)return;
  const win=G.score[0]>G.score[1];
  const hurt=QM.on?[]:SQ.filter(p=>p.injNew);
  let msg='',grow=[],mny='',title=null;
  G.recorded=true;
  restoreForm();
  if(!QM.on){
    grow=matchGrowth(0,carGrowK());
    recordMatchStats();
    const wasDone=SV.done,wasEuropeanChampion=SV.eu?.state==='champ';
    msg=recordResult(win,G.score[0],G.score[1]);
    title=careerTitleAfter(wasDone,wasEuropeanChampion);
    mny=moneyHTML(SV.lastMoney);
    pressPending=null;
    if(!G.forfeit)pressNext=pressCtxOf(win,G.score[0],G.score[1],G.oppName);
  }else if(UT.on)msg=UO.on?uoRecord(win):utRecord(win);
  else if(TN.on)msg=tnRecord(win,G.score[0],G.score[1]);
  else msg='Partita veloce: non cambia la carriera.';
  G.finish={msg,grow,mny,hurt,title};
}
function showOver(){
  recordFinishedMatch();
  const w=G.score[0]>G.score[1],on=G.oppName||'Rossi';
  const {msg='',grow=[],mny='',hurt=[],title=null}=G.finish||{};
  // crescita in partita, raggruppata per giocatore
  let gh='';
  if(!QM.on){
    // i migliori in campo stanno nel riepilogo (overMoreHTML)
    const by=new Map();for(const g of grow){if(!by.has(g.p))by.set(g.p,[]);by.get(g.p).push(g);}
    if(by.size)gh+='<strong>Crescita in partita</strong>'+[...by].map(([p,l])=>`<div>${p.name}: ${l.map(g=>`${LONG[g.k]} ${g.from}→${g.to}`).join(', ')}</div>`).join('');
  }
  $('oGrow').innerHTML=gh;
  $('oMore').innerHTML=`<details class="odet"><summary>Dettagli della partita</summary>${overMoreHTML()}</details>`;   // attacco, difesa, schemi e migliori: si aprono a richiesta
  $('oTitle').textContent=w?'Vittoria!':(G.forfeit?'Sconfitta a tavolino':'Sconfitta');
  if(title)$('oTitle').textContent=title.text;
  // TABELLONE: stemmi, nomi e punteggio grande (i numeri contano da zero); sotto il migliore in campo
  const my=G.myName||'Blu',best=overBest()[0];
  $('oScore').innerHTML=`<span class="osb"><span class="ot">${crest(my,34)}<b>${esc(my)}</b></span><em class="${w?'w':''}">0</em><i>–</i><em class="${w?'':'w'}">0</em><span class="ot r"><b>${esc(on)}</b>${crest(on,34)}</span></span>`+
    (best?`<span class="omvp">★ Migliore in campo: <b translate="no">${esc(best.p.label||best.p.name)}</b>${best.g||best.a||best.b?' · '+[best.g?best.g+(best.g>1?' mete':' meta'):'',best.a?best.a+' assist':'',best.b?best.b+(best.b>1?' difese':' difesa'):''].filter(Boolean).map(t=>lgTr(t)).join(', '):''}</span>`:'');
  const ems=$('oScore').querySelectorAll('em');countUp(ems[0],G.score[0]);countUp(ems[1],G.score[1]);
  $('oEvent').textContent=msg;$('oMoney').innerHTML=mny;   // i conti della giornata: biglietti, sponsor, premio, trasferta, stipendi
  $('oInj').textContent=hurt.length?'Infortuni: '+hurt.map(p=>lgTr(`${p.name} (${p.inj} ${p.inj>1?'partite':'partita'} di stop)`)).join(', ')+'.':'';
  const pct=t=>G.st.thr[t]?Math.round(G.st.cmp[t]/G.st.thr[t]*100)+'%':'–';
  const rows=[['',G.myName||'Blu',on],['Lanci riusciti',pct(0),pct(1)],['Turnover causati',G.st.to[1],G.st.to[0]],['Salti vinti',G.st.jump[0],G.st.jump[1]],['Tuffi riusciti',G.st.dive[0],G.st.dive[1]],['Handblock',G.st.hb[0],G.st.hb[1]],['Prese mancate',G.st.drop[0],G.st.drop[1]]];
  // statistiche a confronto: una barra divisa tra le due squadre (blu la tua, rossa l'avversaria) al posto della tabella fitta
  const num=v=>parseFloat(v)||0;
  $('oStats').innerHTML=`<div class="osh"><span>${esc(my)}</span><span>${esc(on)}</span></div>`+rows.slice(1).map(r=>{const a=num(r[1]),b=num(r[2]),t=a+b,k=t?Math.round(a/t*100):50;
    return `<div class="osr"><span class="v">${r[1]}</span><span class="l">${r[0]}<i class="obar"><i style="width:${k}%"></i></i></span><span class="v">${r[2]}</span></div>`;}).join('');
  $('over').classList.remove('hidden');
}
$('bGo').addEventListener('click',()=>{
  if(toSch0!==null){toResume();return;}   // dal timeout: si riprende la partita
  $('menu').classList.add('hidden');G.schemeOpen=false;
  if(G.mode==='ready')placeTeams(G.poss);
});
$('bAgain').addEventListener('click',()=>{
  if(QM.on){exitQuick(quickNext());return;}
  $('over').classList.add('hidden');G.inMatch=false;
  const after=()=>{
    showScreen('home');
    const pc=pressNext;pressNext=null;
    if(pc)setTimeout(()=>openPress(pc),250);
  };
  if(G.finish?.title)openCupScene(G.finish.title,after);
  else after();
});
