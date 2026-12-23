/* Apre la PWA COMPLETA (non solo il motore) in Chromium senza finestra e permette di valutare espressioni dentro il suo ambito, come fa
   legacy-pwa/tools/test-bilanci.js. Serve per i dati e le funzioni di carriera, di campionato e di rose, che stanno fuori dal blocco del motore.
   Uso:   const {apri}=require('./pwa-browser');  const pwa=await apri();  const x=await pwa.ev('LEAGUES.length');  await pwa.chiudi();
   Il browser e' Chromium (stesso V8 di Node per Math.*, ma si usa solo per rose, dati e conteggi: la matematica del motore si verifica con tools/parita/pwa.js). */
const fs=require('fs'),os=require('os'),path=require('path');
const ROOT=path.join(__dirname,'..','..');
async function apri(){
  const {sorgentePwa}=require('./pwa');
  let chromium;
  try{({chromium}=require('playwright'));}catch(e){({chromium}=require(path.join(ROOT,'legacy-pwa','node_modules','playwright')));}   // in CI Playwright sta in legacy-pwa/node_modules
  let html=sorgentePwa();const mk='requestAnimationFrame(frame);\n})();',i=html.lastIndexOf(mk);
  if(i<0)throw new Error('non trovo la fine del gioco nel file costruito');
  html=html.slice(0,i)+'window.__ev=s=>eval(s);\n'+html.slice(i);
  const tmp=path.join(fs.mkdtempSync(path.join(os.tmpdir(),'parita-')),'gioco.html');fs.writeFileSync(tmp,html);
  const browser=await chromium.launch(),ctx=await browser.newContext({viewport:{width:844,height:390}}),pg=await ctx.newPage();
  const errori=[];pg.on('pageerror',e=>errori.push(e.message));
  await pg.goto('file://'+tmp);await pg.evaluate(()=>localStorage.setItem('ultimate-primi','{"d":[],"m":0,"off":1}'));await pg.reload();await pg.waitForTimeout(400);
  return {
    // valuta un'espressione; il risultato deve essere serializzabile (JSON)
    ev:s=>pg.evaluate(x=>window.__ev(x),s),
    errori,
    chiudi:async()=>{await browser.close();fs.rmSync(path.dirname(tmp),{recursive:true,force:true});}
  };
}
module.exports={apri};
