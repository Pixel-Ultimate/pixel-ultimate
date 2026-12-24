#!/usr/bin/env node
/* Rigenera i riferimenti dei test (tests/riferimenti/) da Godot, dopo una modifica VOLUTA che cambia le uscite del gioco.
   Uso:  npm run riferimenti                  tutti i test di tests/parita/
         npm run riferimenti -- test_forza    solo i file il cui nome contiene il testo
   Poi si guarda il diff: deve cambiare soltanto quello che la modifica voleva cambiare. Un test che resta rosso confronta quel valore direttamente
   (senza Riferimenti.conferma): si controlla e si aggiorna a mano. */
const {spawnSync}=require('child_process'),fs=require('fs'),path=require('path');
const ROOT=path.join(__dirname,'..');
const godot=require('./godot-scarica').trova();
if(!godot){console.error('Godot non trovato: esegui «node tools/godot-scarica.js» (o imposta GODOT_BIN)');process.exit(1);}
const filtri=process.argv.slice(2);
const file=fs.readdirSync(path.join(ROOT,'tests','parita')).filter(f=>f.startsWith('test_')&&f.endsWith('.gd')&&(!filtri.length||filtri.some(x=>f.includes(x))));
if(!file.length){console.error('Nessun test corrisponde a: '+filtri.join(' '));process.exit(1);}
spawnSync(godot,['--headless','--path','.','--import'],{cwd:ROOT,stdio:'ignore'});
const r=spawnSync(godot,['--headless','--path','.','--script','res://tests/esegui.gd','--','--livello=completo','--file='+file.map(f=>'parita/'+f).join(',')],
  {cwd:ROOT,stdio:'inherit',env:{...process.env,RIGENERA_RIFERIMENTI:'1'}});
process.exit(r.status===null?1:r.status);
