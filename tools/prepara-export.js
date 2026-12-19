#!/usr/bin/env node
/* Inserisce in export_presets.cfg i valori che NON stanno nel repository (e' pubblico): identificativo dell'app, numero di build, ID del team Apple.
   Si usa in CI, su una copia di lavoro usa e getta: il file del repository resta senza identificativi del proprietario (docs/CONTRATTI.md, «Build e segreti»).
   Fuori da CI rifiuta di scrivere (per non sporcare il file salvato in Git) a meno di --forza; con --prova stampa solo cosa cambierebbe.
   Uso:  node tools/prepara-export.js --piattaforma android|ios [--tipo debug|release] [--aab] [--solo-progetto] [--firma [--appstore]] [--prova] [--forza]
   Variabili:  NUMERO_BUILD        intero >= 1: version code Android / build number iOS (la CI usa il numero di commit di main)
               APP_ID_ANDROID      identificativo Android (es. it.esempio.pixelultimate): obbligatorio per --tipo release
               APP_BUNDLE_ID_IOS   bundle identifier iOS;  APPLE_TEAM_ID  codice del team di 10 caratteri
               IOS_IDENTITA_FIRMA  per --firma: es. «Apple Distribution»;  IOS_PROFILO  per --firma: nome del profilo di provisioning (ad hoc, o App Store con --appstore)
   --appstore (iOS, con --firma): metodo di esportazione «App Store» (0) al posto di «Ad Hoc» (2): l'IPA si carica su TestFlight, non si installa a mano.
   --solo-progetto (iOS): esporta solo il progetto Xcode, senza firmare ne' creare l'IPA (verifica che compili: senza i tuoi identificativi usa
                          valori SEGNAPOSTO che servono solo a questo controllo e non vanno mai distribuiti). */
const fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..'),FILE=path.join(ROOT,'export_presets.cfg');
const SEGNAPOSTO={bundle:'org.example.pixelultimate',team:'ABCDE12XYZ'};   // dominio riservato (RFC 2606) e codice d'esempio della documentazione di Godot
const RX={android:/^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/,bundle:/^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/,team:/^[A-Z0-9]{10}$/};

// imposta (o aggiunge) chiave=valore nella sezione [preset.N.options] del preset di quella piattaforma
function imposta(testo,piattaforma,chiavi){
  const righe=testo.split('\n');let n=null;
  for(let i=0;i<righe.length;i++){const m=righe[i].match(/^\[preset\.(\d+)\]$/);if(m)n=m[1];if(n!==null&&righe[i]===`platform="${piattaforma}"`)break;else if(i===righe.length-1)n=null;}
  if(n===null)throw new Error(`export_presets.cfg non ha un preset per ${piattaforma}`);
  const sez=`[preset.${n}.options]`;let s=righe.indexOf(sez);if(s<0)throw new Error('manca '+sez);
  let fine=righe.findIndex((r,i)=>i>s&&/^\[/.test(r));if(fine<0)fine=righe.length;
  for(const [k,v] of Object.entries(chiavi)){
    const val=typeof v==='string'?`"${v}"`:String(v),riga=`${k}=${val}`;
    let trovata=false;
    for(let i=s+1;i<fine;i++)if(righe[i].startsWith(k+'=')){righe[i]=riga;trovata=true;break;}
    if(!trovata){let u=fine;while(u>s+1&&righe[u-1]==='')u--;righe.splice(u,0,riga);fine++;}
  }
  return righe.join('\n');
}
// calcola le chiavi da scrivere: {chiavi, avvisi, errori}
function calcola(piattaforma,tipo,env,{soloProgetto=false,firma=false,appStore=false,aab=false}={}){
  const chiavi={},avvisi=[],errori=[];
  const build=env.NUMERO_BUILD;
  if(build===undefined||build==='')avvisi.push('NUMERO_BUILD non impostato: resta 1 (una build di prova; per distribuire serve un numero crescente)');
  else if(!/^[1-9]\d*$/.test(build))errori.push(`NUMERO_BUILD deve essere un intero >= 1 (trovato «${build}»)`);
  if(aab){
    if(piattaforma!=='android'||tipo!=='release')errori.push('--aab richiede Android in modalità release');
    if(!build||Number(build)>2100000000)errori.push('--aab richiede un NUMERO_BUILD tra 1 e 2100000000');
    if(/^com\.example\./.test(env.APP_ID_ANDROID||''))errori.push('--aab richiede un APP_ID_ANDROID definitivo');
    chiavi['gradle_build/use_gradle_build']=true;
    chiavi['gradle_build/export_format']=1;
    chiavi['gradle_build/target_sdk']='36';
  }
  if(piattaforma==='android'){
    if(build&&!errori.length)chiavi['version/code']=+build;
    const id=env.APP_ID_ANDROID;
    if(id){if(!RX.android.test(id))errori.push(`APP_ID_ANDROID non valido: «${id}» (minuscole, numeri, trattino basso, almeno due parti separate da punti)`);else chiavi['package/unique_name']=id;}
    else if(tipo==='release')errori.push('APP_ID_ANDROID mancante: per una build release serve l\'identificativo dell\'app (variabile di GitHub, docs/BUILD-ANDROID.md)');
    else avvisi.push('APP_ID_ANDROID non impostato: la build di prova usa l\'identificativo provvisorio com.example.pixelultimate (non si puo\' pubblicare)');
  }else if(piattaforma==='ios'){
    if(build&&!errori.length)chiavi['application/version']=build;
    let bundle=env.APP_BUNDLE_ID_IOS,team=env.APPLE_TEAM_ID;
    if(!bundle||!team){
      if(soloProgetto){bundle=bundle||SEGNAPOSTO.bundle;team=team||SEGNAPOSTO.team;avvisi.push('Bundle identifier o ID del team non impostati: uso valori SEGNAPOSTO, validi solo per verificare che il progetto Xcode compili (non per distribuire)');}
      else errori.push('APP_BUNDLE_ID_IOS e APPLE_TEAM_ID obbligatori (variabili di GitHub, docs/BUILD-IOS.md)');
    }
    if(bundle&&!RX.bundle.test(bundle))errori.push(`APP_BUNDLE_ID_IOS non valido: «${bundle}» (lettere, numeri, trattini e punti)`);
    if(team&&!RX.team.test(team))errori.push(`APPLE_TEAM_ID non valido: «${team}» (10 caratteri maiuscoli e cifre, per esempio ABCDE12XYZ: non il nome visualizzato da Xcode)`);
    if(!errori.length){chiavi['application/bundle_identifier']=bundle;chiavi['application/app_store_team_id']=team;}
    if(soloProgetto)chiavi['application/export_project_only']=true;
    if(appStore&&!firma)errori.push('--appstore richiede --firma (l\'IPA per TestFlight va firmato)');
    if(firma){
      if(!env.IOS_IDENTITA_FIRMA||!env.IOS_PROFILO)errori.push(`Per --firma servono IOS_IDENTITA_FIRMA e IOS_PROFILO (nome del profilo di provisioning ${appStore?'App Store':'ad hoc'})`);
      // metodo di esportazione di Godot: 0 = App Store (TestFlight), 2 = Ad Hoc (solo i dispositivi del profilo)
      else{chiavi[`application/code_sign_identity_${tipo}`]=env.IOS_IDENTITA_FIRMA;chiavi[`application/provisioning_profile_specifier_${tipo}`]=env.IOS_PROFILO;chiavi[`application/export_method_${tipo}`]=appStore?0:2;}
    }
  }else errori.push('--piattaforma deve essere android o ios');
  return {chiavi,avvisi,errori};
}
module.exports={imposta,calcola,SEGNAPOSTO};
if(require.main===module){
  const a=process.argv.slice(2),arg=n=>{const i=a.indexOf(n);return i>=0?a[i+1]:null;};
  const piattaforma=arg('--piattaforma'),tipo=arg('--tipo')||'debug';
  if(!['debug','release'].includes(tipo)){console.error('--tipo deve essere debug o release');process.exit(2);}
  const r=calcola(piattaforma,tipo,process.env,{soloProgetto:a.includes('--solo-progetto'),firma:a.includes('--firma'),appStore:a.includes('--appstore'),aab:a.includes('--aab')});
  for(const x of r.avvisi)console.error('[prepara-export] avviso: '+x);
  if(r.errori.length){for(const x of r.errori)console.error('[prepara-export] ERRORE: '+x);process.exit(1);}
  const nuovo=imposta(fs.readFileSync(FILE,'utf8'),piattaforma==='android'?'Android':'iOS',r.chiavi);
  const mostra=()=>console.error(Object.entries(r.chiavi).map(([k,v])=>`  ${k} = ${v}`).join('\n'));
  if(a.includes('--prova')){console.error('[prepara-export] con --prova non scrivo nulla. Cambierebbe:');mostra();process.exit(0);}
  if(!process.env.CI&&!a.includes('--forza')){console.error('[prepara-export] fuori da CI non modifico export_presets.cfg (e\' un file del repository): usa --prova per vedere i cambiamenti o --forza su una copia di lavoro.');process.exit(1);}
  fs.writeFileSync(FILE,nuovo);console.error('[prepara-export] export_presets.cfg aggiornato:');mostra();
}
