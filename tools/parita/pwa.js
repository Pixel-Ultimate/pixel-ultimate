/* Carica il blocco di simulazione della PWA (legacy-pwa/, tra SIM_START e SIM_END) in Node e restituisce una funzione che valuta un'espressione
   DENTRO quel blocco: e' la «verita'» con cui si confronta il porting in Godot. Si usa solo per generare i riferimenti (tools/parita/genera.js)
   e per esportare i dati (tools/dati/): il gioco Godot non dipende mai da qui.
   La PWA e' congelata (D1): i riferimenti cambiano solo per una correzione registrata in docs/MATRICE-PARITA-FUNZIONALE.md. */
const path=require('path'),{execFileSync}=require('child_process'),{sorgente}=require('../dati/identita');
const ROOT=path.join(__dirname,'..','..');
// La PWA congelata ha ancora i nomi di origine delle persone sotto i 18 anni: qui si leggono i suoi sorgenti con i nomi inventati (tools/dati/identita.js), cosi' dati e
// riferimenti sono gia' quelli dell'app. legacy-pwa/ resta com'e'.
let _html=null;
const sorgentePwa=()=>_html||(_html=sorgente(require(path.join(ROOT,'legacy-pwa','tools','build.js')).build()));
function caricaSim(){
  const html=sorgentePwa(),a=html.indexOf('/*SIM_START*/'),b=html.indexOf('/*SIM_END*/');
  if(a<0||b<0)throw new Error('blocco di simulazione della PWA non trovato');
  // eval diretto dentro la funzione: vede tutte le costanti e funzioni del blocco come il gioco
  return new Function(html.slice(a,b)+'\nreturn s=>eval(s);')();
}
// identita' della PWA usata: l'albero dei sorgenti (cambia solo se cambia la PWA)
const versionePwa=()=>{try{return execFileSync('git',['rev-parse','HEAD:legacy-pwa/src'],{cwd:ROOT,encoding:'utf8'}).trim();}catch(e){return 'sconosciuta';}};
// I decimali si scrivono come bit esatti («f:<16 cifre esadecimali>»): il lettore JSON di Godot 4.7 sbaglia l'ultimo bit in circa un caso su cinque
// (misurato su 200.000 numeri), e un confronto «identico» fallirebbe per colpa del file. Gli interi restano numeri.
const dv=new DataView(new ArrayBuffer(8));
function codifica(x){
  if(typeof x==='number'){if(Number.isInteger(x)&&Math.abs(x)<=Number.MAX_SAFE_INTEGER&&!Object.is(x,-0))return x;dv.setFloat64(0,x);return 'f:'+dv.getBigUint64(0).toString(16).padStart(16,'0');}
  if(Array.isArray(x))return x.map(codifica);
  if(x&&typeof x==='object'){const o={};for(const k of Object.keys(x))o[k]=codifica(x[k]);return o;}
  return x;
}
module.exports={caricaSim,sorgentePwa,versionePwa,codifica,ROOT};
