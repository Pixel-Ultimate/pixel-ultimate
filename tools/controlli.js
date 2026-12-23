#!/usr/bin/env node
/* Controlli statici del progetto Godot: meno di un secondo, senza avviare Godot e senza dipendenze. Cercano cio' che i test non vedono:
   le regole sui livelli del codice (docs/ARCHITETTURA.md), le API vietate nel motore, i riferimenti rotti, i file .uid mancanti, i segreti nei preset.
   Le scelte di project.godot (renderer, orientamento, finestra...) NON si controllano qui: le prova tests/unita/test_progetto.gd guardando l'effetto vero.
   Uso:  node tools/controlli.js */
const fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..');
const DIRS_CODICE=['nucleo','motore','dominio','dati','servizi','grafica','interfaccia','app'];
// livelli: un file puo' usare solo livelli di grado uguale o piu' basso (interfaccia e app si parlano: app collega le schermate)
const GRADO={nucleo:0,dati:0,motore:1,dominio:2,servizi:3,grafica:4,interfaccia:5,app:5};
const PURI=['motore','dominio'];   // logica pura: niente pagina, niente I/O, niente caso globale
const VIETATE=/\b(Node\w*|Control|CanvasItem|SceneTree|Input|OS|FileAccess|DirAccess|Time|DisplayServer|RenderingServer|AudioServer|RandomNumberGenerator|randf|randi|randf_range|randi_range|randomize|rand_from_seed)\b|\.(shuffle|pick_random)\s*\(/;
// parita' con la PWA (docs/GUIDA-PORTING.md): nel motore la matematica passa da MathJs/Js, mai dalle funzioni di Godot, che danno risultati diversi da JavaScript
const MATEMATICA=/(?<![\w.])(sin|cos|tan|asin|acos|atan|atan2|exp|log|pow|round|roundf|roundi|hypot)\s*\(|\*\*|\.(distance_to|distance_squared_to|angle|angle_to|angle_to_point|sort|sort_custom)\s*\(/;
const DECIMALE_LUNGO=/(?<![\w.])\d+\.\d{12,}|\d\.?\d*[eE][+-]?\d{2,}/;   // Godot legge male alcune costanti decimali lunghe: si costruiscono dai bit (vedi MathJs._K)
const out=[];
const check=(nome,errori,avvisi=[])=>out.push({nome,errori,avvisi});
const esiste=p=>fs.existsSync(path.join(ROOT,p));
function elenca(dir,filtro){const r=[];const v=d=>{for(const e of fs.readdirSync(path.join(ROOT,d),{withFileTypes:true})){const p=d?d+'/'+e.name:e.name;if(e.isDirectory()){if(!e.name.startsWith('.'))v(p);}else if(filtro(p))r.push(p);}};if(esiste(dir))v(dir);return r;}
const leggi=p=>fs.readFileSync(path.join(ROOT,p),'utf8');
// toglie commenti e stringhe, tenendo i ritorni a capo (cosi' i numeri di riga restano giusti)
function pulito(src){
  let o='',i=0;const n=src.length;
  while(i<n){
    const c=src[i];
    if(c==='#'){while(i<n&&src[i]!=='\n')i++;continue;}
    if((c==='"'||c==="'")&&src.startsWith(c.repeat(3),i)){const f=src.indexOf(c.repeat(3),i+3);const e=f<0?n:f+3;o+=src.slice(i,e).replace(/[^\n]/g,' ');i=e;continue;}
    if(c==='"'||c==="'"){let j=i+1;while(j<n&&src[j]!==c&&src[j]!=='\n'){if(src[j]==='\\')j++;j++;}o+=' '.repeat(Math.max(0,j-i+1));i=j+1;continue;}
    o+=c;i++;
  }
  return o;
}
const gd=DIRS_CODICE.flatMap(d=>elenca(d,p=>p.endsWith('.gd')));
const tuttiGd=[...gd,...elenca('tests',p=>p.endsWith('.gd')),...elenca('app',p=>false)];
const strato=p=>p.split('/')[0];

// 1) versione fissata
{
  const e=[];
  if(!esiste('.godot-version'))e.push('manca .godot-version');
  else if(!/^\d+\.\d+(\.\d+)?-stable$/.test(leggi('.godot-version').trim()))e.push(`.godot-version deve avere la forma 4.7.2-stable (solo versioni stabili): trovato «${leggi('.godot-version').trim()}»`);
  check('Versione di Godot fissata (.godot-version, solo stabile)',e);
}
// 2) livelli e dipendenze
{
  const e=[],classi={};   // nome di classe o di autoload -> livello
  for(const p of gd)for(const m of pulito(leggi(p)).matchAll(/^class_name\s+(\w+)/gm))classi[m[1]]=strato(p);
  if(esiste('project.godot')){
    let sez='';for(const l of leggi('project.godot').split('\n')){const s=l.match(/^\[(.+)\]/);if(s){sez=s[1];continue;}
      const a=sez==='autoload'&&l.match(/^(\w+)="\*?res:\/\/([^/]+)\//);if(a&&GRADO[a[2]]!==undefined)classi[a[1]]=a[2];}
  }
  for(const p of gd){
    const L=strato(p),g=GRADO[L],src=leggi(p),pul=pulito(src),righe=pul.split('\n');
    righe.forEach((riga,i)=>{
      if(PURI.includes(L)){const m=riga.match(VIETATE);if(m)e.push(`${p}:${i+1}: «${m[0].replace(/^\./,'')}» non si usa in ${L}/ (logica pura, senza pagina, I/O né caso globale: docs/ARCHITETTURA.md)`);}
      if(PURI.includes(L)){const m=riga.match(MATEMATICA);if(m)e.push(`${p}:${i+1}: «${m[0].trim()}» nel motore: usa MathJs/Js (stessi risultati di JavaScript e di ogni piattaforma: docs/GUIDA-PORTING.md)`);}
      if(PURI.includes(L)||L==='nucleo'){const src0=src.split('\n')[i]||'';if(!/^\s*#/.test(src0)&&DECIMALE_LUNGO.test(riga.replace(/0[xX][0-9a-fA-F_]+/g,'')))e.push(`${p}:${i+1}: decimale lungo nel codice: Godot puo' leggerlo con un bit diverso; costruiscilo dai bit esatti (docs/GUIDA-PORTING.md)`);}
      for(const [nome,liv] of Object.entries(classi))if(GRADO[liv]>g&&new RegExp('\\b'+nome+'\\b').test(riga))e.push(`${p}:${i+1}: ${L}/ non puo' usare «${nome}» (sta in ${liv}/, un livello piu' alto)`);
    });
    src.split('\n').forEach((riga,i)=>{
      if(/^\s*#/.test(riga))return;
      for(const m of riga.matchAll(/res:\/\/(\w+)\//g))if(GRADO[m[1]]>g)e.push(`${p}:${i+1}: ${L}/ non puo' caricare risorse di ${m[1]}/ (livello piu' alto)`);
    });
  }
  check('Livelli del codice e API vietate nel motore (docs/ARCHITETTURA.md)',e);
}
// 3) igiene dei file GDScript
{
  const e=[],a=[];
  for(const p of gd){
    const src=leggi(p),righe=src.split('\n').length;
    if(righe>1000)e.push(`${p}: ${righe} righe: spezzalo (un file per sistema, di norma sotto le 600)`);
    else if(righe>600)a.push(`${p}: ${righe} righe (di norma sotto le 600)`);
    pulito(src).split('\n').forEach((riga,i)=>{if(/\b(print|prints|printt|print_debug|print_rich|breakpoint)\b/.test(riga))e.push(`${p}:${i+1}: print o breakpoint dimenticato (per gli avvisi usa push_warning, per gli errori push_error)`);});
  }
  for(const p of [...tuttiGd,...elenca('',f=>/\.(tscn|tres)$/.test(f)&&!/^(legacy-pwa|docs|tools)\//.test(f))])
    if(!/^[a-z0-9_]+\.(gd|tscn|tres)$/.test(path.basename(p)))e.push(`${p}: il nome del file deve essere in snake_case (minuscole, numeri, trattino basso)`);
  check('Igiene dei file GDScript (dimensioni, niente print, nomi)',e,a);
}
// 4) .uid: Godot li scrive da solo; vanno salvati in Git insieme agli script
{
  const e=[],tutti=elenca('',p=>/\.gd$/.test(p)&&!/^(legacy-pwa|docs|tools)\//.test(p));
  for(const p of tutti)if(!esiste(p+'.uid'))e.push(`manca ${p}.uid: apri il progetto con Godot (o «godot --headless --path . --import») e salva anche il file .uid`);
  for(const p of elenca('',p=>/\.gd\.uid$/.test(p)&&!/^(legacy-pwa|docs|tools)\//.test(p)))if(!esiste(p.replace(/\.uid$/,'')))e.push(`${p}: file .uid senza lo script: cancellalo`);
  check('File .uid presenti per ogni script',e);
}
// 5) riferimenti a risorse che non esistono
{
  const e=[];
  const verifica=(da,rif,riga)=>{if(!rif.startsWith('res://'))return;const p=rif.slice(6).split('::')[0];if(p&&!esiste(p))e.push(`${da}${riga?':'+riga:''}: la risorsa ${rif} non esiste`);};
  for(const p of elenca('',f=>/\.(tscn|tres)$/.test(f)&&!/^(legacy-pwa|docs|tools)\//.test(f)))leggi(p).split('\n').forEach((l,i)=>{for(const m of l.matchAll(/path="(res:\/\/[^"]+)"/g))verifica(p,m[1],i+1);});
  for(const p of [...gd,...elenca('tests',f=>f.endsWith('.gd'))])leggi(p).split('\n').forEach((l,i)=>{if(/^\s*#/.test(l))return;for(const m of l.matchAll(/\b(?:preload|load)\(\s*"(res:\/\/[^"]+)"/g))verifica(p,m[1],i+1);});
  if(esiste('project.godot'))for(const m of leggi('project.godot').matchAll(/="\*?(res:\/\/[^"]+)"/g))verifica('project.godot',m[1]);
  check('Riferimenti a risorse esistenti (scene, script, project.godot)',e);
}
// 6) JSON dei dati e dei test
{
  const e=[];
  for(const p of [...elenca('dati',f=>f.endsWith('.json')),...elenca('tests',f=>f.endsWith('.json'))])try{JSON.parse(leggi(p));}catch(x){e.push(`${p}: JSON non valido (${x.message})`);}
  check('JSON validi (dati/ e tests/)',e);
}
// 7) coerenza di tests/aree.json con i file di test
{
  const e=[];
  if(!esiste('tests/aree.json'))e.push('manca tests/aree.json');
  else{
    let A;try{A=JSON.parse(leggi('tests/aree.json'));}catch(x){e.push('tests/aree.json: '+x.message);}
    if(A){
      const nomi=Object.keys(A.aree||{});
      for(const [n,a] of Object.entries(A.aree||{}))for(const c of a.collegate||[])if(!nomi.includes(c))e.push(`tests/aree.json: l'area «${n}» ha come collegata «${c}», che non esiste`);
      for(const p of elenca('tests',f=>/\/test_[^/]*\.gd$/.test(f))){const m=leggi(p).match(/func area\(\) -> String:\s*\n\s*return "([^"]+)"/);if(m&&!nomi.includes(m[1]))e.push(`${p}: l'area «${m[1]}» non è in tests/aree.json`);}
    }
  }
  check('Coerenza di tests/aree.json con i file di test',e);
}
// 8) preset di esportazione: nessun segreto e nessun identificativo del proprietario (arrivano dalle variabili di CI, tools/prepara-export.js)
{
  const e=[];
  if(esiste('export_presets.cfg'))leggi('export_presets.cfg').split('\n').forEach((l,i)=>{
    const m=l.match(/^([\w/]+)="?(.*?)"?\s*$/);if(!m)return;
    const [,k,v]=m;
    if(/password|passphrase|secret|token/i.test(k)&&v!=='')e.push(`export_presets.cfg:${i+1}: «${k}» deve essere vuoto: le password stanno nei Secret di GitHub`);
    if(/^keystore\/(debug|release)(_user)?$/.test(k)&&v!=='')e.push(`export_presets.cfg:${i+1}: «${k}» deve essere vuoto (arriva dalle variabili GODOT_ANDROID_KEYSTORE_*)`);
    if(k==='application/app_store_team_id'&&v!=='')e.push(`export_presets.cfg:${i+1}: l'ID del team Apple va nella variabile APPLE_TEAM_ID, non nel file`);
    if(k==='export_path'&&/^([A-Za-z]:|\/)/.test(v))e.push(`export_presets.cfg:${i+1}: percorso di esportazione assoluto («${v}»): usa un percorso relativo`);
  });
  check('Preset di esportazione senza segreti né percorsi personali',e);
}
// 9) nessun nome di persona sotto i 18 anni nei dati del gioco (tools/dati/identita.js): l'errore dice solo il file e quanti, mai il nome
{
  const e=[],dati=[...elenca('dati/json',p=>p.endsWith('.json')),...elenca('docs/dati',p=>p.endsWith('.csv'))];
  const r=require('child_process').spawnSync(process.execPath,['tools/dati/identita.js','cerca',...dati],{cwd:ROOT,encoding:'utf8'});
  if(r.status!==0)e.push('nomi da sostituire nei dati: node tools/dati/identita.js cerca');
  check('Nessun nome di minorenne nei dati',e);
}
let male=0;
for(const c of out){console.log(`  [${c.errori.length?'NO':'OK'}] ${c.nome}`);for(const x of c.errori){console.log('        '+x);male++;}for(const x of c.avvisi)console.log('        avviso: '+x);}
console.log(male?`\n${male} problema/i nei controlli di Godot.`:'\nControlli di Godot superati.');
process.exit(male?1:0);
