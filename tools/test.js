#!/usr/bin/env node
/* Verifiche del repository, scelte in base ai file cambiati. Dice SEMPRE che cosa ha eseguito e che cosa ha saltato, con il motivo:
   un controllo saltato non è mai nascosto (regola di docs/TEST.md).
   Uso:  npm test                       livello PR: le aree toccate dal ramo rispetto a origin/main
         npm run test:rapido            livello rapido: come sopra ma con i passi più corti (per i passi intermedi)
         npm run test:completo          livello completo: tutte le aree, senza guardare i file cambiati
         node tools/test.js --ref <rif>  confronta con un altro riferimento invece di origin/main
         --base <sha> usa il diff esatto fino a HEAD in CI, anche con --solo
         --piano stampa le aree da verificare in JSON senza eseguire i test
         --rigoroso (o PIXEL_ESITO_RIGOROSO=1) anche la caduta di Godot in chiusura e le risorse rimaste vive rendono rossa la corsa dei test Godot
   Aree:  radice  sempre (tools/controlli-radice.js)
          strumenti  se cambiano tools/prepara-export.js, android-sdk.js o export_presets.cfg: tools/test-strumenti.js
          pwa     se cambia qualcosa in legacy-pwa/: la sua verifica (npm test; con --rapido npm run test:rapido)
         --solo=godot,radice   esegue soltanto quelle aree (nomi: radice, strumenti, parita, pwa, godot), senza guardare i file cambiati: lo usa la CI
          godot   se cambia il progetto Godot: controlli statici (tools/controlli.js), importazione e test (tests/esegui.gd) con le sole aree toccate
                  (tests/aree.json). Il programma e' quello di tools/godot-scarica.js (o GODOT_BIN, o «godot» nel PATH se e' la versione di .godot-version) */
const {spawnSync,execFileSync}=require('child_process'),fs=require('fs'),path=require('path');
const {esito}=require('./esito-godot');
const RIGOROSO=process.argv.includes('--rigoroso')||process.env.PIXEL_ESITO_RIGOROSO==='1';   // anche la caduta in chiusura e le risorse residue di Godot rendono rossa la corsa (tools/esito-godot.js)
const ROOT=path.join(__dirname,'..');
const args=process.argv.slice(2),flag=f=>args.includes(f);
const livello=flag('--completo')?'completo':flag('--rapido')?'rapido':'pr';
const soloI=args.find(a=>a.startsWith('--solo='));const solo=soloI?soloI.slice(7).split(','):null;   // --solo=godot: esegue solo quelle aree, a prescindere dai file cambiati (lo usa la CI)
const refI=args.indexOf('--ref'),REF=refI>=0&&args[refI+1]?args[refI+1]:'origin/main';
const baseI=args.indexOf('--base'),base=baseI>=0?args[baseI+1]:null;
const git=(...a)=>execFileSync('git',a,{cwd:ROOT,encoding:'utf8',stdio:['ignore','pipe','pipe']});
const SCOPO_STRUMENTI=/^(tools\/(prepara-export|build-info|note-distribuzione|test-strumenti|android-sdk|esito-godot|play-carica)\.js|export_presets\.cfg)$/;
const SCOPO_PARITA=/^(legacy-pwa\/(src\/|package(?:-lock)?\.json$|tools\/build\.js$)|tools\/parita\/|tests\/riferimenti(?:\/|\.gd$))/;
const SCOPO_GODOT=/^(project\.godot|export_presets\.cfg|\.godot-version|nucleo|motore|dominio|dati|servizi|grafica|interfaccia|app|assets|tests)(\/|$)|^tools\/(controlli|godot-scarica|prepara-export|test)\.js$|^tools\/parita\//;
const SCOPO_WORKFLOW=/^\.github\/workflows\//;

const WORKFLOW_VERIFICA='.github/workflows/verifica.yml';
const SCOPO_SELEZIONE=/^(\.github\/workflows\/verifica\.yml|tools\/test\.js|tests\/aree\.json)$/;
const SCOPO_PWA=/^legacy-pwa\//;

function jobPwa(revisione){
  try{
    const righe=git('show',`${revisione}:${WORKFLOW_VERIFICA}`).split('\n');
    const inizio=righe.findIndex(riga=>/^  pwa:\s*(#.*)?$/.test(riga));
    if(inizio<0)return null;
    const fine=righe.findIndex((riga,i)=>i>inizio&&/^ {0,2}[^\s#]/.test(riga));
    return righe.slice(inizio,fine<0?righe.length:fine).join('\n').trimEnd();
  }catch(e){return null;}
}

// In CI il confronto usa la base effettiva dell'evento, anche se il
// workflow gira sul commit di merge sintetico della pull request.
let cambiati=null,motivoTutto='';
let pwaInCi;
let pianoModificato=false;
if(livello==='completo')motivoTutto='livello completo: si esegue tutto';
else if(baseI>=0){
  try{
    if(!/^[a-f0-9]{40}$/.test(base||'')||/^0+$/.test(base))throw new Error('base non disponibile');
    cambiati=git('diff','--name-only','--no-renames','-z',base,'HEAD','--').split('\0').filter(Boolean);
    pwaInCi=cambiati.some(f=>SCOPO_PWA.test(f));
    if(!pwaInCi&&cambiati.includes(WORKFLOW_VERIFICA)){
      const prima=jobPwa(base),dopo=jobPwa('HEAD');
      pwaInCi=prima===null||dopo===null||prima!==dopo;
    }
    pianoModificato=cambiati.some(f=>SCOPO_SELEZIONE.test(f));
  }catch(e){motivoTutto='base CI non disponibile: si esegue tutto';}
}else if(solo)motivoTutto='richiesto con --solo: si esegue tutto per quelle aree';
else{
  try{
    const set=new Set(git('diff','--name-only',`${REF}...HEAD`).split('\n').filter(Boolean));
    for(const l of git('status','--porcelain','-uall').split('\n').filter(Boolean)){const p=l.slice(3);set.add(p.includes(' -> ')?p.split(' -> ')[1]:p);}
    cambiati=[...set];
  }catch(e){motivoTutto=`non riesco a confrontare con ${REF} (hai fatto «git fetch origin»?): si esegue tutto`;}
}
const tocca=re=>cambiati===null||cambiati.some(f=>re.test(f));
if(flag('--piano')){
  console.log(JSON.stringify({
    godot:pianoModificato||tocca(SCOPO_GODOT),
    parita:tocca(SCOPO_PARITA),
    pwa:pwaInCi??tocca(SCOPO_PWA),
    piano:tocca(SCOPO_SELEZIONE)||tocca(/^tools\/test-piano-ci\.js$/),
    strumenti:tocca(SCOPO_STRUMENTI),
    workflow:tocca(SCOPO_WORKFLOW),
    motivo:motivoTutto||`${cambiati.length} file cambiati`
  }));
  process.exit(0);
}
const richiesta=nome=>!solo||solo.includes(nome);   // con --solo si eseguono soltanto le aree elencate
const NON_RICHIESTA='non richiesta con --solo';
const riepilogo=[];
let fallito=false;
function esegui(area,perche,cmd,args,cwd){
  console.log(`\n### ${area}  (${perche})`);
  const provaGodot=area==='Godot: test';
  const r=spawnSync(cmd,args,provaGodot?{cwd,encoding:'utf8',maxBuffer:1<<28}:{cwd,stdio:'inherit'});
  if(provaGodot){process.stdout.write(r.stdout||'');process.stderr.write(r.stderr||'');}
  const {ok,nota}=provaGodot?esito(r,(r.stdout||'')+'\n'+(r.stderr||''),{rigoroso:RIGOROSO}):{ok:r.status===0,nota:''};
  if(!ok)fallito=true;
  const dettaglio=nota||(r.error?r.error.message:'codice '+r.status);
  riepilogo.push([area,ok?'eseguita: superata'+(nota?` (${nota})`:''):`eseguita: FALLITA (${dettaglio})`]);
  return ok;
}
function salta(area,motivo){riepilogo.push([area,'saltata: '+motivo]);}

console.log(`Livello: ${livello}.`+(cambiati===null?` ${motivoTutto}.`:` File cambiati rispetto a ${REF} (più le modifiche non salvate): ${cambiati.length}.`));

// radice: sempre
if(richiesta('radice'))esegui('Radice',"sempre",process.execPath,['tools/controlli-radice.js'],ROOT);
else salta('Radice',NON_RICHIESTA);

// strumenti della radice (prepara-export e simili): solo se cambia tools/ o il preset, o a livello completo
if(!richiesta('strumenti'))salta('Strumenti',NON_RICHIESTA);
else if(tocca(SCOPO_STRUMENTI))esegui('Strumenti',cambiati===null?motivoTutto||'tutto':'cambiati strumenti o preset',process.execPath,['tools/test-strumenti.js'],ROOT);
else salta('Strumenti','nessuno strumento o preset e\' cambiato');

// riferimenti di parita': i file salvati devono essere quelli che la PWA produce oggi (tools/parita/genera.js --verifica)
if(!richiesta('parita'))salta('Parità',NON_RICHIESTA);
else if(tocca(SCOPO_PARITA)){
  // generatori che girano solo con Node (la PWA nel contesto di Node, senza browser); quelli con il browser (genera-rose.js, tools/dati/esporta-dati-pwa.js) si lanciano a mano: servono Playwright e Chromium
  const motivoP=cambiati===null?motivoTutto||'tutto':'cambiati PWA, generatore o riferimenti';
  for(const g of ['genera.js','genera-schemi-dati.js','genera-motore.js','genera-suite.js','genera-comandi.js','genera-grafica.js'])esegui('Parità ('+g+')',motivoP,process.execPath,['tools/parita/'+g,'--verifica'],ROOT);
}
else salta('Parità','né la PWA né i riferimenti sono cambiati');

// PWA
if(!richiesta('pwa'))salta('PWA (legacy-pwa/)',NON_RICHIESTA);
else if(pwaInCi??tocca(SCOPO_PWA)){
  const motivo=cambiati===null?motivoTutto:(tocca(SCOPO_PWA)?'cambiati file in legacy-pwa/':'cambiato il job PWA');
  esegui('PWA (legacy-pwa/)',motivo,process.execPath,['tools/test.js'].concat(livello==='rapido'?['--rapido']:[]),path.join(ROOT,'legacy-pwa'));
}
else salta('PWA (legacy-pwa/)','nessun file di legacy-pwa/ è cambiato');

// Godot
// aree di test da eseguire: quelle che toccano i file cambiati, piu' le collegate (dipendenze incrociate). Un file non mappato fa eseguire tutto.
function areeDaProvare(){
  if(cambiati===null)return {tutte:true,perche:motivoTutto};
  if(pianoModificato)return {tutte:true,perche:'cambia la selezione CI: si eseguono tutte le aree Godot'};
  if(cambiati.some(f=>/^(project\.godot$|\.godot-version$)/.test(f)))return {tutte:true,perche:'cambia il progetto o la versione del motore'};
  const A=JSON.parse(fs.readFileSync(path.join(ROOT,'tests/aree.json'),'utf8')),scelte=new Set(),toccati=cambiati.filter(f=>SCOPO_GODOT.test(f));
  for(const f of toccati){
    if((A.tutto||[]).some(t=>f===t||(t.endsWith('/')&&f.startsWith(t))))return {tutte:true,perche:`${f} cambia il modo di provare: si esegue tutto`};
    const hit=Object.entries(A.aree).filter(([,a])=>a.percorsi.some(pr=>f===pr||(pr.endsWith('/')&&f.startsWith(pr))));
    if(!hit.length)return {tutte:true,perche:`${f} non e' in nessuna area di tests/aree.json: si esegue tutto`};
    hit.forEach(([n])=>scelte.add(n));
  }
  let cambio=true;while(cambio){cambio=false;for(const n of [...scelte])for(const c of A.aree[n].collegate||[])if(!scelte.has(c)){scelte.add(c);cambio=true;}}
  return {tutte:false,aree:[...scelte],perche:`aree toccate: ${[...scelte].join(', ')}`};
}
if(!richiesta('godot'))salta('Godot',NON_RICHIESTA);
else if(!fs.existsSync(path.join(ROOT,'project.godot')))salta('Godot','il progetto Godot non esiste ancora');
else if(!pianoModificato&&!tocca(SCOPO_GODOT))salta('Godot','nessun file del progetto Godot e\' cambiato');
else{
  const sc=areeDaProvare();
  if(esegui('Godot: controlli statici',sc.perche,process.execPath,['tools/controlli.js'],ROOT)){
    const godot=require('./godot-scarica').trova();
    if(!godot){riepilogo.push(['Godot: test','NON eseguita: Godot non trovato. Esegui «node tools/godot-scarica.js» (o imposta GODOT_BIN)']);fallito=true;}
    else{
      console.log(`\n### Godot: importazione  (${godot})`);
      const imp=spawnSync(godot,['--headless','--path','.','--import'],{cwd:ROOT,encoding:'utf8'});   // l'uscita si mostra solo se fallisce: e' lunga e non serve
      if(imp.status!==0){console.log((imp.stdout||'')+(imp.stderr||''));fallito=true;riepilogo.push(['Godot: importazione',`FALLITA (codice ${imp.status})`]);}
      else{
        riepilogo.push(['Godot: importazione','eseguita: superata']);
        fs.mkdirSync(path.join(ROOT,'test-results'),{recursive:true});
        esegui('Godot: test',sc.perche,godot,['--headless','--path','.','--script','res://tests/esegui.gd','--',`--livello=${livello}`,...(sc.tutte?[]:[`--area=${sc.aree.join(',')}`]),'--junit=test-results/godot.xml'],ROOT);
      }
    }
  }
}

console.log('\n=== Riepilogo ===');
for(const [a,s] of riepilogo)console.log(`  ${a}: ${s}`);
console.log(fallito?'\nVERIFICA FALLITA':'\nVERIFICA SUPERATA'+(livello==='rapido'?' (livello rapido)':''));
process.exit(fallito?1:0);
