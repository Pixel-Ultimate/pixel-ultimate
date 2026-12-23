#!/usr/bin/env node
/* I nomi inventati al posto di quelli delle persone reali sotto i 18 anni (età di gioco nel 2026). Chi ha dato il consenso al nome vero NON va nell'elenco di `crea`. Cambiano SOLO nome e cognome: età, ruolo, Overall,
   statistiche, aspetto e potenziale restano identici, perché ogni estrazione casuale legata al nome usa un «seme equivalente» (vedi dati/identita.gd).

   dati/json/identita.json non contiene nessun nome vero:
     nuovi  impronta SHA-256 troncata del nome vero (chiave senza accenti, parole in ordine alfabetico) -> [cognome, nome] inventati e, per i salvataggi
            vecchi, le prime 8 cifre dell'impronta di «cognome nome»: dicono in quale ordine era scritto un nome isolato
     semi   testo del nome nuovo -> testo casuale della stessa lunghezza e con lo stesso Js.hash_str del nome vero, in ogni ordine usato dal gioco

   Uso:  node tools/dati/identita.js crea <elenco.json>   da un elenco locale [[lega, cognome, nome, 1 se donna], ...] MAI da pubblicare
         node tools/dati/identita.js applica <file...>    riscrive i file (JSON o testo) con i nomi inventati
         node tools/dati/identita.js cerca [file...]      esce con 1 se trova ancora un nome da sostituire (senza file: tutto il gioco)
   Lo usano anche l'esportazione dei dati e i generatori della parità (tools/parita/pwa.js), che leggono la PWA congelata con i nomi di origine. */
const fs=require('fs'),path=require('path'),crypto=require('crypto'),{execFileSync}=require('child_process');
const ROOT=path.join(__dirname,'..','..'),FILE=path.join(ROOT,'dati','json','identita.json');
const piano=s=>s.normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/[^a-z]+/g,' ').trim();
const chiave=s=>piano(s).split(' ').sort().join(' ');
const impronta=k=>crypto.createHash('sha256').update(k).digest('hex').slice(0,20);
const hash=s=>{let h=0;for(let i=0;i<s.length;i++)h=(Math.imul(h,31)+s.charCodeAt(i))>>>0;return h;};
let _t=null;
const tabella=()=>_t||(_t=fs.existsSync(FILE)?JSON.parse(fs.readFileSync(FILE,'utf8')).dati:{nuovi:{},semi:{}});
const _memo=new Map();
// solo app: eta' confermate a mano (chiave: parole del nome in ordine alfabetico, eta' nel 2026), usate dall'esportazione dei dati e dalla parita'
const ETA_CONFERMATE={'han pisano':18,'ongenaet stern':18,'bono vandamme':19,'leon pannemans':19,'decraene staf':20,'hill sam':20};
// [cognome, nome] inventati se il testo e' il nome completo di una persona da sostituire, altrimenti null
function trova(testo){
  if(_memo.has(testo))return _memo.get(testo);
  const k=chiave(testo),n=k.split(' ').length,r=n>1&&n<7?tabella().nuovi[impronta(k)]||null:null;
  _memo.set(testo,r);return r;
}
/* Testo libero o con separatori: si cercano i gruppi di 2-4 parole vicine che sono un nome da sostituire. L'ordine (nome cognome o cognome nome) viene da `versi`,
   raccolto dalle righe dei dati; per un nome mai visto in una riga vale «nome cognome», come nelle liste a testo unico. */
const versi=new Map();   // impronta -> [cognome vero, nome vero], solo in memoria
const RE_PAROLA=/[\p{L}\p{M}'’.()-]+/gu;
function nota(sur,nm){const k=impronta(chiave(sur+' '+nm));if(!versi.has(k))versi.set(k,[sur,nm]);}
function rendi(testo,nuovo){
  const [s,n]=nuovo,v=versi.get(impronta(chiave(testo)));
  const minuscolo=testo===testo.toLowerCase();
  if(minuscolo&&testo===chiave(testo))return chiave(s+' '+n);   // le chiavi dei dati: parole in ordine alfabetico
  const sep=testo.includes('|')?'|':' ',primo=v&&piano(testo).startsWith(piano(v[0])+' ')?[s,n]:[n,s];
  const out=primo.join(sep);return minuscolo?out.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,''):out;
}
function inTesto(t){
  if(t.length<5)return t;
  const intero=trova(t);if(intero)return rendi(t,intero);
  const w=[...t.matchAll(RE_PAROLA)];if(w.length<2)return t;
  let out='',da=0;
  for(let i=0;i<w.length;i++)for(let L=Math.min(5,w.length-i);L>1;L--){
    const a=w[i].index,u=w[i+L-1],b=u.index+u[0].length,pezzo=t.slice(a,b).replace(/[.,;:()]+$/,'');
    if(/[,;:\n]/.test(pezzo))continue;
    const r=trova(pezzo);if(!r)continue;
    out+=t.slice(da,a)+rendi(pezzo,r);da=a+pezzo.length;i+=L-1;break;
  }
  return out+t.slice(da);
}
function raccogli(x){
  if(Array.isArray(x)){if(typeof x[0]==='string'&&typeof x[1]==='string'&&trova(x[0]+' '+x[1]))nota(x[0],x[1]);x.forEach(raccogli);}
  else if(x&&typeof x==='object'){
    if(typeof x.sur==='string'){if(typeof x.nm==='string'&&trova(x.sur+' '+x.nm))nota(x.sur,x.nm);
      else if(typeof x.label==='string'&&x.sur&&x.label.endsWith(' '+x.sur)&&trova(x.label))nota(x.sur,x.label.slice(0,-x.sur.length-1));}
    Object.values(x).forEach(raccogli);}
}
function sostituisci(x){
  if(typeof x==='string')return inTesto(x);
  if(Array.isArray(x)){
    const r=typeof x[0]==='string'&&typeof x[1]==='string'?trova(x[0]+' '+x[1]):null;
    return x.map((y,i)=>r&&i<2?r[i]:sostituisci(y));
  }
  if(x&&typeof x==='object'){
    const o={},l=typeof x.label==='string'?x.label:typeof x.full==='string'?x.full:null;
    const r=typeof x.sur==='string'?(typeof x.nm==='string'?trova(x.sur+' '+x.nm):l?trova(l):null):l?trova(l):null;
    for(const k of Object.keys(x)){
      const v=x[k];
      if(r&&k==='sur')o[k]=r[0];
      else if(r&&k==='nm')o[k]=r[1];
      else if(r&&(k==='n'||k==='name')&&typeof v==='string'&&!trova(v)){   // il nome corto della maglia: «Cognome», «Cognome I.» o il solo nome
        const m=v.match(/ (\S)\.$/);o[k]=typeof x.nm==='undefined'&&typeof x.sur==='string'&&piano(v)===piano(l).split(' ')[0]&&piano(v)!==piano(x.sur).split(' ')[0]?r[1]:r[0]+(m?' '+r[1][0]+'.':'');}
      else o[inTesto(k)]=sostituisci(v);
    }
    return o;
  }
  return x;
}
const rinomina=x=>{raccogli(x);return sostituisci(x);};

/* I sorgenti della PWA con i nomi inventati (solo in memoria: legacy-pwa/ non si tocca). Nelle tabelle cognome e nome stanno in stringhe vicine («"X","Y"», «{sur:"X",nm:"Y"», «X|Y») o in una
   sola («Nome Cognome»): si cambiano le parole e si lasciano i separatori. hashStr riceve lo stesso seme equivalente dell'app, cosi' la PWA calcola le stesse cose di prima. */
function sorgente(html){
  const w=[...html.matchAll(/[\p{L}\p{M}]+/gu)],p=w.map(m=>piano(m[0])),out=[];let da=0,cambi=0;
  const salta=new Set(['sur','nm']);   // le chiavi degli oggetti in mezzo al nome
  for(let i=0;i<w.length;i++){
    const idx=[];
    for(let j=i;j<w.length&&idx.length<6&&j<i+10;j++){
      if(idx.length&&w[j].index-(w[idx[idx.length-1]].index+w[idx[idx.length-1]][0].length)>9)break;
      if(j>i&&salta.has(w[j][0]))continue;
      idx.push(j);
      if(idx.length<2)continue;
      const k=idx.map(x=>p[x]).sort().join(' '),r=tabella().nuovi[impronta(k)];if(!r)continue;
      const cognomePrima=impronta(idx.map(x=>p[x]).join(' ')).slice(0,8)===r[2],fine=w[j].index+w[j][0].length;
      // dove finisce la prima parte: il primo separatore che non e' uno spazio; tutto in una stringa = si scrive tutto insieme
      let t=0;for(let q=1;q<idx.length&&!t;q++){const s=html.slice(w[idx[q-1]].index+w[idx[q-1]][0].length,w[idx[q]].index);if(!/^[ '’.()-]+$/.test(s)||/^'[ ,]/.test(s))t=q;}
      const minuscolo=html.slice(w[i].index,fine)===html.slice(w[i].index,fine).toLowerCase();
      const [x,y]=cognomePrima?[r[0],r[1]]:[r[1],r[0]];
      out.push(html.slice(da,w[i].index));
      if(minuscolo&&!t)out.push(p[idx[0]]===k.split(' ')[0]&&idx.map(q=>p[q]).join(' ')===k?chiave(x+' '+y):piano(x+' '+y));
      else if(!t)out.push(x+' '+y);
      else{const f1=w[idx[t-1]].index+w[idx[t-1]][0].length;out.push(minuscolo?piano(x):x,html.slice(f1,w[idx[t]].index),minuscolo?piano(y):y);}
      da=fine;cambi++;i=j;break;
    }
  }
  out.push(html.slice(da));
  const nuovo=out.join(''),RE=/function hashStr\((\w+)\)\{/g,n=(nuovo.match(RE)||[]).length;
  if(!cambi||n!==1)throw new Error('identita: sorgente della PWA non riconosciuto ('+cambi+' nomi, '+n+' hashStr)');
  return nuovo.replace('const ROSTER_AGE_INT_2026={','$&'+JSON.stringify(ETA_CONFERMATE).slice(1,-1)+',').replace(RE,(m,v)=>`const SEMI_NOMI=${JSON.stringify(tabella().semi)};${m}if(typeof ${v}==='string'&&${v}.length>7)${v}=${v}.split('|').map(q=>SEMI_NOMI[q]||q).join('|');`);
}

/* ---- creazione ---- */
const COGNOMI_IT='Abate Aliberti Amadori Andreoli Angelini Arcuri Baldini Balestri Barone Battaglia Bellini Benassi Berardi Bertolini Bettini Boccardi Bonetti Bordoni Borghi Boschi Bosco Brambati Brunetti Calvi Camerini Campana Candiani Capelli Carboni Cardini Carli Casadei Casini Castelli Cavalli Ceccarelli Cerutti Cherubini Ciani Ciccone Cirillo Conforti Corradi Corsini Cortesi Crespi Dallari Damiani Donati Durante Fabiani Falco Farina Fedeli Ferrante Fiore Forti Franchi Frigerio Fumagalli Galbiati Garofalo Gasparini Gatti Gentili Ghezzi Giannini Gori Granata Guidi Landi Lazzari Lodi Loi Lucchesi Macri Maggi Magnani Mainardi Malagoli Manfredi Marani Marchi Masini Mazza Melis Meloni Merlo Milani Molteni Montanari Morandi Mori Moroni Mosca Motta Nardi Natali Negri Nicoletti Oliva Olivieri Orlandi Orsini Pace Pagani Palermo Palumbo Parisi Pavan Pepe Perini Piazza Piras Pinto Poggi Poletti Porta Poli Prati Quaranta Ragusa Renzi Riva Rizzi Rocca Romagnoli Rosati Rossetti Rota Ruffini Sabatini Salerno Salvi Sanna Santini Sarti Scala Sereni Silvestri Simonetti Sorrentino Spada Spinelli Stella Tedeschi Testa Tosi Trevisan Valente Valentini Valeri Vanni Ventura Verdi Viani Vigano Villani Vinci Volpi Volta Zago Zambelli Zani Zanella Zappa Zorzi'.split(' ');
// Per l'estero cognomi che NON stanno negli elenchi dei rincalzi (leghe.pool, usa.ln): altrimenti un rincalzo inventato con lo stesso nome dovrebbe cambiare il suo.
const COGNOMI_ESTERO={
  BE:'Bogaert Carlier Cornelis Declercq Denis Desmet Dupuis Gillet Hendrickx Lejeune Maertens Moens Pauwels Renard Segers Servais Thijs Verbeke Verhaegen Wauters',
  FR:'Aubert Barbier Baron Besson Boucher Carpentier Charpentier Collet Daniel Fabre Gautier Girard Guillot Hubert Julien Lacroix Leclerc Marchand Perrin Renaud',
  DE:'Albrecht Arnold Baumann Beck Berger Brandt Dietrich Engel Franke Graf Haas Heinrich Horn Jung Keller Lorenz Pohl Roth Seidel Winkler',
  UK:'Atkinson Barker Bennett Chapman Dixon Ellis Fletcher Gibson Harvey Holmes Knight Lawson Marshall Palmer Pearson Reynolds Shaw Spencer Watts Webb',
  US:'Barrett Bishop Carlson Dalton Fowler Garrett Hayes Holland Keller Lawson Maddox Norris Pierce Quinn Ramsey Sheldon Thornton Underwood Vaughn Whitaker'};
function crea(elenco){
  const leggi=n=>JSON.parse(fs.readFileSync(path.join(ROOT,'dati','json',n+'.json'),'utf8')).dati,leghe=leggi('leghe'),usa=leggi('usa'),gen=leggi('generazione');
  const usati=new Set([gen.cognomi,usa.ln,...Object.values(leghe.pool).map(p=>p.l)].flat()),liberi=l=>l.filter(c=>!usati.has(c));
  const nomi=(lk,f)=>{const p=leghe.pool,l=lk.slice(0,2),us=/^U[SWM]$/.test(lk);
    return us?[f?usa.w_fn:usa.fn,liberi(COGNOMI_ESTERO.US.split(' '))]:/^I/.test(lk)?[f?p.IW.f:gen.nomi,liberi(COGNOMI_IT)]:[(f?p[l+'W']:p[l]).f,liberi(COGNOMI_ESTERO[l].split(' '))];};
  const h=(s,n)=>parseInt(crypto.createHash('sha256').update(s).digest('hex').slice(0,12),16)%n;
  const veri=new Set(elenco.vietati),visti=new Set(),nuovi={},semi={};
  const rnd=s=>{let i=0;return n=>h(s+'|'+i++,n);};
  const gemello=(testo,seme)=>{   // testo casuale con la stessa lunghezza e lo stesso hash: le ultime 6 lettere si risolvono in base 31
    const L=testo.length,H=BigInt(hash(testo)),M=1n<<32n,r=rnd('seme|'+seme),MIN=0x4e00,MAX=0x9fff,K=6;
    for(;;){
      const c=[];for(let i=0;i<L;i++)c.push(MIN+(r(MAX-MIN+1)));
      let fisso=0n;for(let i=0;i<L-K;i++)fisso=(fisso*31n+BigInt(c[i]))%M;for(let i=0;i<K;i++)fisso=(fisso*31n)%M;
      let min=0n;for(let i=0;i<K;i++)min=min*31n+BigInt(MIN);
      let resto=((H-fisso-min)%M+M)%M,ok=true;const amp=BigInt(MAX-MIN);let max=0n;for(let i=0;i<K;i++)max=max*31n+amp;
      const giri=(max-resto)/M;if(giri<0n)continue;resto+=M*BigInt(r(Number(giri)+1));
      for(let i=0;i<K;i++){const p=31n**BigInt(K-1-i);let q=resto/p,coda=0n;for(let j=i+1;j<K;j++)coda=coda*31n+amp;
        const lo=resto>coda?(resto-coda+p-1n)/p:0n,hi=q<amp?q:amp;if(lo>hi){ok=false;break;}q=lo+BigInt(r(Number(hi-lo)+1));c[L-K+i]=MIN+Number(q);resto-=q*p;}
      if(!ok||resto!==0n)continue;
      const t=String.fromCharCode(...c);if(hash(t)===hash(testo)&&t.length===L)return t;
    }};
  const perCognome=new Map();
  for(const [lk,sur,nm,f] of elenco.righe){
    const k=chiave(sur+' '+nm);if(nuovi[impronta(k)])continue;
    const [N,C]=nomi(lk,f);let s,n,g=0;
    for(;;g++){
      const cs=lk[0]+piano(sur);s=g<8&&perCognome.has(cs)?perCognome.get(cs):C[h('c|'+cs+'|'+Math.floor(g/8),C.length)];
      n=N[h('n|'+k+'|'+g,N.length)];
      if(s.includes(' ')||piano(s)===piano(sur)||piano(n)===piano(nm).split(' ')[0]||visti.has(chiave(s+' '+n))||veri.has(chiave(s+' '+n)))continue;
      perCognome.set(cs,s);break;
    }
    visti.add(chiave(s+' '+n));nuovi[impronta(k)]=[s,n,impronta(piano(sur+' '+nm)).slice(0,8)];
    for(const [a,b] of [[s+' '+n,sur+' '+nm],[n+' '+s,nm+' '+sur],[s+n,sur+nm],[chiave(s+' '+n),chiave(sur+' '+nm)]])if(!semi[a])semi[a]=gemello(b,a);
  }
  const ord=o=>Object.fromEntries(Object.keys(o).sort().map(k=>[k,o[k]]));
  fs.writeFileSync(FILE,JSON.stringify({origine:{generato_da:'tools/dati/identita.js'},dati:{nuovi:ord(nuovi),semi:ord(semi),ritorni:tabella().ritorni||{}}})+'\n');
  console.log('persone:',Object.keys(nuovi).length,'semi:',Object.keys(semi).length);
}
module.exports={ETA_CONFERMATE,rinomina,sorgente,trova,chiave,impronta,inTesto,tabella,FILE};
if(require.main===module){
  const [cmd,...arg]=process.argv.slice(2);
  if(cmd==='crea')crea(JSON.parse(fs.readFileSync(arg[0],'utf8')));
  else if(cmd==='applica')for(const f of arg){
    const v=fs.readFileSync(f,'utf8');let n;
    if(f.endsWith('.json')){const riga=v.startsWith('{\n')?1:0,d=JSON.parse(v);n=JSON.stringify(rinomina(d),null,riga)+(v.endsWith('\n')?'\n':'');}
    else if(f.endsWith('.csv'))n=v.split('\n').map(r=>{const c=r.split(','),i=c.findIndex((x,j)=>j+1<c.length&&x&&c[j+1]&&!trova(x)&&trova(x+' '+c[j+1]));if(i>=0){const t=trova(c[i]+' '+c[i+1]);nota(c[i],c[i+1]);c[i]=t[0];c[i+1]=t[1];return c.join(',');}return inTesto(r);}).join('\n');
    else n=inTesto(v);
    if(n!==v)fs.writeFileSync(f,n);console.log((n===v?'invariato: ':'scritto:   ')+f);
  }
  else if(cmd==='cerca'){
    const file=arg.length?arg:execFileSync('git',['ls-files'],{cwd:ROOT,encoding:'utf8'}).split('\n').filter(f=>f&&!f.startsWith('legacy-pwa/')&&/\.(gd|json|csv|md|js|py|txt|tscn|tres|cfg|html|yml)$/.test(f)).map(f=>path.join(ROOT,f));
    let tot=0;
    for(const f of file){
      let t=fs.readFileSync(f,'utf8');
      // nei riferimenti di parita' i giocatori inventati dal gioco («gen», o nome seguito da una sigla come «K41») possono avere per caso il nome di una persona vera: non contano
      const rif=/[\\/]riferimenti[\\/].*\.json$/.test(f);
      if(rif&&/"gen": ?true/.test(t))t=JSON.stringify(JSON.parse(t),(k,v)=>v&&v.gen===true?null:v);
      const w=[...t.matchAll(/[\p{L}\p{M}]+/gu)];let n=0;
      for(let i=0;i<w.length;i++)for(let L=2;L<5&&i+L<=w.length;L++){
        const k=w.slice(i,i+L).map(x=>piano(x[0])).sort().join(' ');let r=_memo.get('§'+k);if(r===undefined){r=!!tabella().nuovi[impronta(k)];_memo.set('§'+k,r);}
        if(!r)continue;
        const da=w[i].index,u=w[i+L-1],pezzo=t.slice(da,u.index+u[0].length);   // «A B|C D»: le parole ai due lati della barra sono di due persone diverse
        if(pezzo.includes('|')&&(/[\p{L}] +$/u.test(t.slice(Math.max(0,da-4),da))||/^ \p{L}/u.test(t.slice(u.index+u[0].length,u.index+u[0].length+2))))continue;
        if(rif&&/^ [A-Z]\d{1,2}\b/.test(t.slice(u.index+u[0].length,u.index+u[0].length+4)))continue;
        n++;}
      if(n){tot+=n;console.log(n+' '+path.relative(ROOT,f));}
    }
    console.log(tot?'Nomi da sostituire ancora presenti: '+tot:'Nessun nome da sostituire.');process.exit(tot?1:0);
  }
  else{console.log('Uso: crea <elenco.json> | applica <file...> | cerca [file...]');process.exit(1);}
}
