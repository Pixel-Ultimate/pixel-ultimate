#!/usr/bin/env node
/* Compone le note di versione che i tester leggono su Firebase App Distribution: che build e', da quale commit, cosa c'e' di nuovo
   (la sezione «Non ancora pubblicato» di docs/CHANGELOG.md) e le note scritte a mano da chi avvia la distribuzione.
   Uso:  node tools/note-distribuzione.js --piattaforma Android --tipo debug --build 57 [--note "testo"] [--uscita note.txt]
   Legge commit e ramo da build-info (GITHUB_SHA, GITHUB_HEAD_REF o GITHUB_REF_NAME). Firebase accetta al massimo 16 KB di note: qui ne usiamo molte meno. */
const fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..'),{costruisci}=require('./build-info');
const MAX_RIGHE=14,MAX_CARATTERI=3000;
function novita(testoChangelog){   // la sezione «Non ancora pubblicato», senza intestazione, accorciata
  const m=testoChangelog.match(/^## Non ancora pubblicato\s*\n([\s\S]*?)(?=^## |\s*$(?![\s\S]))/m);
  if(!m)return [];
  return m[1].split('\n').map(r=>r.trimEnd()).filter(r=>r.trim()).slice(0,MAX_RIGHE);
}
function componi({piattaforma,tipo,numero,note,changelog},env=process.env){
  const i=costruisci({piattaforma,tipo},env);
  const righe=[`Pixel Ultimate v${i.versione} (build ${numero}) · ${piattaforma} · ${tipo==='release'?'release':'prova'}`,
    `Commit ${i.commit.slice(0,7)} · ramo ${i.ramo} · ${i.data.slice(0,16).replace('T',' ')} UTC`,''];
  const n=novita(changelog||'');
  if(n.length){righe.push('Novità (docs/CHANGELOG.md):',...n,'');}
  if(note&&note.trim())righe.push('Note di chi ha avviato la distribuzione:',note.trim(),'');
  const t=righe.join('\n').trimEnd();
  return t.length>MAX_CARATTERI?t.slice(0,MAX_CARATTERI-1)+'…':t;
}
module.exports={componi,novita};
if(require.main===module){
  const a=process.argv.slice(2),arg=n=>{const i=a.indexOf(n);return i>=0?a[i+1]:undefined;};
  try{
    if(!arg('--build'))throw new Error('manca --build (il numero di build)');
    const t=componi({piattaforma:arg('--piattaforma'),tipo:arg('--tipo'),numero:arg('--build'),note:arg('--note'),changelog:fs.readFileSync(path.join(ROOT,'docs/CHANGELOG.md'),'utf8')});
    if(arg('--uscita'))fs.writeFileSync(arg('--uscita'),t+'\n');else console.log(t);
  }catch(e){console.error('[note-distribuzione] ERRORE: '+e.message);process.exit(1);}
}
