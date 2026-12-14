#!/usr/bin/env node
/* Riferimento di parita' del traduttore (20-ui/30-lingua.js): per inglese, francese e tedesco la risposta di lgTr e lgC su un campione dei testi del dizionario, su tutti i modelli
   riempiti con valori di prova e su casi limite. Uso: node tools/parita/genera-lingue.js [--verifica] */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('./pwa');
const {apri}=require('./pwa-browser');
const CODICE=`(function(){
  const prima=LANG,out={};
  const riempi=m=>m.replace(/\\{([#^=]?)(\\d+)\\}/g,(x,t,k)=>t==='#'?String(3+ +k):(t==='^'?'meta':['Marco','Lancio','12'][k%3]));
  for(const l of ['en','fr','de']){
    LANG=l;lgCache.clear();
    const ing=[];
    Object.keys(LANG_TXT[l]).forEach((k,i)=>{if(i%12===0)ing.push(k);});
    LANG_PAT[l].forEach(p=>ing.push(riempi(p[0])));
    ing.push('  Impostazioni\\n ','Testo che non esiste nel dizionario','12 – 7','V','Indietro\\u00a0','Un\\n  testo   qualsiasi','');
    const campo=['META!','INDIETRO','SERIE A','PARTITA','TOCCA NEL VERDE','Meta','XYZ SCONOSCIUTO'];
    out[l]={testi:ing.map(s=>[s,lgTr(s)]),campo:campo.map(s=>[s,lgC(s)]),sigle:['G','V','S','X'].map(k=>[k,lgSigla(k)])};
  }
  LANG=prima;lgCache.clear();
  return out;
})()`;
(async()=>{
  const verifica=process.argv.includes('--verifica'),pwa=await apri();
  const dati=await pwa.ev(CODICE);
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  const testo=JSON.stringify({origine:{pwa_src:versionePwa(),generato_da:'tools/parita/genera-lingue.js',nota:'non modificare a mano: si rigenera'},dati:codifica(dati)})+'\n';
  const file=path.join(ROOT,'tests','riferimenti','lingue.json'),vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
  if(verifica){console.log((vecchio===testo?'ok: ':'DIVERSO: ')+rel);process.exit(vecchio===testo?0:1);}
  fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel} (${(testo.length/1024).toFixed(0)} KB)`);
})().catch(e=>{console.error(e);process.exit(1);});
