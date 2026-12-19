#!/usr/bin/env node
/* Carica un AAB nei TEST INTERNI o nei TEST CHIUSI «Alpha» di Google Play (Google Play Developer API, «edits»). E' l'equivalente Android dell'invio a TestFlight.
   Nessuna dipendenza: solo Node (crypto e fetch). Si usa in CI dal workflow play-test-interno.yml; l'account di servizio sta nel Secret
   PLAY_SERVICE_ACCOUNT_JSON (mai nel repository, mai stampato).
   Uso:  node tools/play-carica.js --aab build/file.aab [--pacchetto it.esempio.app] [--traccia internal|alpha] [--stato completed|draft] [--versione-codice N] [--nome «0.1.0 (334)»]
   Numero automatico:  node tools/play-carica.js --prossimo-codice   stampa 1 + il version code più alto già su Google Play (solo lettura)
   Variabili:  PLAY_SERVICE_ACCOUNT_JSON  contenuto del file JSON dell'account di servizio (obbligatoria)
               APP_ID_ANDROID             identificativo dell'app, se non si passa --pacchetto
   Solo «internal» (test interni, predefinita) e «alpha» (il canale «Test chiusi - Alpha»): non esiste un modo di spedire per sbaglio alla produzione. Il primo caricamento di un'app resta manuale (lo richiede Google). */
const fs=require('fs'),crypto=require('crypto');
const SCOPE='https://www.googleapis.com/auth/androidpublisher';
const API='https://androidpublisher.googleapis.com';
const TOKEN_URI='https://oauth2.googleapis.com/token';
const TRACCE=['internal','alpha'];   // mai «production»
const b64u=b=>Buffer.from(b).toString('base64url');

// legge e controlla il JSON dell'account di servizio: errore chiaro, senza mai citare il contenuto
function leggiAccount(testo){
  let a;
  try{a=JSON.parse(testo||'');}catch(e){throw new Error('PLAY_SERVICE_ACCOUNT_JSON non è un JSON valido: incolla nel Secret il contenuto intero del file scaricato da Google Cloud.');}
  if(!a||a.type!=='service_account'||!a.client_email||!a.private_key)throw new Error('PLAY_SERVICE_ACCOUNT_JSON non sembra la chiave di un account di servizio (mancano type, client_email o private_key).');
  return a;
}
// JWT firmato RS256 da scambiare con un token d'accesso
function creaJwt(account,adesso=Math.floor(Date.now()/1000)){
  const testa=b64u(JSON.stringify({alg:'RS256',typ:'JWT'}));
  const corpo=b64u(JSON.stringify({iss:account.client_email,scope:SCOPE,aud:TOKEN_URI,iat:adesso,exp:adesso+3000}));
  const firma=crypto.createSign('RSA-SHA256').update(testa+'.'+corpo).sign(account.private_key);
  return testa+'.'+corpo+'.'+b64u(firma);
}
// controlla le opzioni prima di toccare la rete: {errori:[...]}
function controlla(o){
  const errori=[];
  if(!o.aab||!fs.existsSync(o.aab))errori.push('file AAB non trovato: '+o.aab);
  if(!o.pacchetto)errori.push('manca l\'identificativo dell\'app (--pacchetto o APP_ID_ANDROID)');
  else if(!/^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/.test(o.pacchetto))errori.push('identificativo non valido: '+o.pacchetto);
  else if(/^com\.example\./.test(o.pacchetto))errori.push('l\'identificativo provvisorio com.example.* non si può pubblicare');
  if(!TRACCE.includes(o.traccia))errori.push('--traccia deve essere internal o alpha (la produzione non è ammessa)');
  if(!['completed','draft'].includes(o.stato))errori.push('--stato deve essere completed o draft');
  if(o.versioneCodice!==undefined&&!/^[1-9]\d{0,9}$/.test(String(o.versioneCodice)))errori.push('--versione-codice deve essere un intero >= 1');
  return errori;
}
// spiega gli errori più frequenti di Google in parole semplici
function suggerimento(stato,corpo){
  if(/versionCode|already been used|apkUpgradeVersionConflict/i.test(corpo))return 'Il version code è già stato usato: serve un numero più alto di quelli già caricati (campo version_code del workflow).';
  if(stato===401)return 'Credenziali rifiutate: controlla il Secret PLAY_SERVICE_ACCOUNT_JSON.';
  if(stato===403)return 'Permessi insufficienti: l\'email dell\'account di servizio va invitata in Play Console (Utenti e autorizzazioni) con il permesso di rilasciare l\'app; dopo l\'invito possono servire alcuni minuti.';
  if(stato===404)return 'App non trovata: controlla APP_ID_ANDROID e che la prima versione sia già stata caricata a mano in Play Console.';
  if(/draft/i.test(corpo))return 'L\'app è ancora in bozza: riprova con stato «draft».';
  return '';
}

// accesso a Google: token, funzione di chiamata (errori in parole semplici) e modifica («edit») appena aperta
async function apri(env,pacchetto,fetchFn){
  const account=leggiAccount(env.PLAY_SERVICE_ACCOUNT_JSON);
  const chiama=async(metodo,url,{intest={},corpo}={})=>{
    const r=await fetchFn(url,{method:metodo,headers:intest,body:corpo});
    const testo=await r.text();
    if(!r.ok){
      const e=new Error(`${metodo} ${url.split('?')[0].replace(API,'')} → HTTP ${r.status}\n${testo.slice(0,600)}\n${suggerimento(r.status,testo)}`.trim());
      e.http=r.status;throw e;
    }
    return testo?JSON.parse(testo):{};
  };
  const tk=await chiama('POST',TOKEN_URI,{
    intest:{'Content-Type':'application/x-www-form-urlencoded'},
    corpo:new URLSearchParams({grant_type:'urn:ietf:params:oauth:grant-type:jwt-bearer',assertion:creaJwt(account)}).toString()});
  const auth={Authorization:'Bearer '+tk.access_token};
  const base=`${API}/androidpublisher/v3/applications/${pacchetto}`;
  const edit=await chiama('POST',`${base}/edits`,{intest:{...auth,'Content-Type':'application/json'},corpo:'{}'});
  return {chiama,auth,base,edit};
}
// il prossimo version code: 1 + il più alto già presente su Google Play (bundle caricati e release di tutti i canali)
async function prossimoCodice(env,pacchetto,fetchFn=fetch){
  if(!pacchetto)throw new Error('manca l\'identificativo dell\'app (--pacchetto o APP_ID_ANDROID)');
  const {chiama,auth,base,edit}=await apri(env,pacchetto,fetchFn);
  try{
    const b=await chiama('GET',`${base}/edits/${edit.id}/bundles`,{intest:auth});
    const t=await chiama('GET',`${base}/edits/${edit.id}/tracks`,{intest:auth});
    const codici=[...(b.bundles||[]).map(x=>x.versionCode),
      ...(t.tracks||[]).flatMap(x=>(x.releases||[]).flatMap(r=>r.versionCodes||[]))].map(Number).filter(Number.isInteger);
    return (codici.length?Math.max(...codici):0)+1;
  }finally{
    await chiama('DELETE',`${base}/edits/${edit.id}`,{intest:auth}).catch(()=>{});   // solo lettura: la modifica non resta aperta
  }
}

async function carica(o,env,fetchFn=fetch){
  leggiAccount(env.PLAY_SERVICE_ACCOUNT_JSON);
  const errori=controlla(o);
  if(errori.length)throw new Error(errori.join('\n'));
  const {chiama,auth,base,edit}=await apri(env,o.pacchetto,fetchFn);
  try{
    const bundle=await chiama('POST',`${API}/upload/androidpublisher/v3/applications/${o.pacchetto}/edits/${edit.id}/bundles?uploadType=media`,
      {intest:{...auth,'Content-Type':'application/octet-stream'},corpo:fs.readFileSync(o.aab)});
    const vc=String(bundle.versionCode);
    if(o.versioneCodice!==undefined&&vc!==String(o.versioneCodice))throw new Error(`Il bundle caricato ha version code ${vc}, atteso ${o.versioneCodice}: non lo pubblico.`);
    await chiama('PUT',`${base}/edits/${edit.id}/tracks/${o.traccia}`,{intest:{...auth,'Content-Type':'application/json'},
      corpo:JSON.stringify({track:o.traccia,releases:[{name:o.nome||vc,versionCodes:[vc],status:o.stato}]})});
    await chiama('POST',`${base}/edits/${edit.id}:commit`,{intest:{...auth,'Content-Length':'0'}});
    return {versionCode:vc,stato:o.stato,traccia:o.traccia};
  }catch(e){
    // la modifica a metà non resta in sospeso: la annullo (se non riesce, l'errore vero è comunque quello sopra)
    await chiama('DELETE',`${base}/edits/${edit.id}`,{intest:auth}).catch(()=>{});
    throw e;
  }
}

if(require.main===module){
  const a=process.argv.slice(2),arg=n=>{const i=a.indexOf(n);return i>=0?a[i+1]:undefined;};
  if(a.includes('--prossimo-codice')){
    prossimoCodice(process.env,arg('--pacchetto')||process.env.APP_ID_ANDROID).then(n=>console.log(n)).catch(e=>{console.error('[play-carica] ERRORE: '+e.message);process.exit(1);});
    return;
  }
  const o={aab:arg('--aab'),pacchetto:arg('--pacchetto')||process.env.APP_ID_ANDROID,traccia:arg('--traccia')||'internal',stato:arg('--stato')||'completed',versioneCodice:arg('--versione-codice'),nome:arg('--nome')};
  carica(o,process.env).then(r=>{
    console.log(`Caricato su Google Play (traccia ${r.traccia}, stato ${r.stato}): version code ${r.versionCode}`);
  }).catch(e=>{console.error('[play-carica] ERRORE: '+e.message);process.exit(1);});
}
module.exports={leggiAccount,creaJwt,controlla,suggerimento,carica,prossimoCodice,TRACCE};
