#!/usr/bin/env node
/* Riassume le righe JSON di simula-bilanciamento.gd (una per partita) in una tabella per scenario (forza della rivale x livello):
   quante partite, quante finite, vittorie del lato 0 (rosa 62 con l'IA di base) e del lato 1 (rivale), punti medi e durata mediana (in secondi di gioco a 60 passi al secondo).
   Uso: node tools/diagnostica/riassumi-bilanciamento.js file1.jsonl file2.jsonl ... */
const fs=require('fs');
const scenari=new Map();
for(const file of process.argv.slice(2)){
  for(const riga of fs.readFileSync(file,'utf8').split(/\r?\n/)){
    if(!riga.startsWith('{'))continue;
    let r;try{r=JSON.parse(riga);}catch{continue;}
    const k=`${r.forza}|${r.livello}`;
    if(!scenari.has(k))scenari.set(k,[]);
    scenari.get(k).push(r);
  }
}
const nomi=['Facile','Normale','Difficile','Estrema'];
const mediana=a=>{const s=[...a].sort((x,y)=>x-y);return s.length?s[Math.floor(s.length/2)]:0;};
const media=a=>a.length?a.reduce((x,y)=>x+y,0)/a.length:0;
console.log('| Forza rivale | Livello | Partite | Finite | Vince lato 0 | Vince lato 1 | Punti lato 0 | Punti lato 1 | Durata mediana (s) |');
console.log('|---|---|---|---|---|---|---|---|---|');
for(const k of [...scenari.keys()].sort((a,b)=>{const[x1,y1]=a.split('|').map(Number),[x2,y2]=b.split('|').map(Number);return x1-x2||y1-y2;})){
  const rs=scenari.get(k),[forza,liv]=k.split('|').map(Number);
  const finite=rs.filter(r=>r.fine);
  const v0=finite.filter(r=>r.punti[0]>r.punti[1]).length,v1=finite.filter(r=>r.punti[1]>r.punti[0]).length;
  console.log(`| ${forza} | ${nomi[liv]} | ${rs.length} | ${finite.length} | ${v0} (${(100*v0/Math.max(1,finite.length)).toFixed(0)}%) | ${v1} (${(100*v1/Math.max(1,finite.length)).toFixed(0)}%) | ${media(finite.map(r=>r.punti[0])).toFixed(2)} | ${media(finite.map(r=>r.punti[1])).toFixed(2)} | ${(mediana(finite.map(r=>r.passi))/60).toFixed(0)} |`);
}
