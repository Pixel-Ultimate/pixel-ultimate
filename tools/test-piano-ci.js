#!/usr/bin/env node
/* Prova il selettore della CI sul diff effettivo fra commit locali di prova. */
const assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');

const repo=fs.mkdtempSync(path.join(os.tmpdir(),'pixel-piano-ci-'));
const workflow='.github/workflows/verifica.yml';
const contenutoWorkflow=[
  'jobs:',
  '  radice:',
  '    name: Radice',
  '  pwa:',
  '    name: PWA',
  '    steps:',
  '      - run: npm test',
  '  godot:',
  '    name: Godot',
  ''
].join('\n');
const esegui=(cmd,args)=>execFileSync(cmd,args,{cwd:repo,encoding:'utf8',stdio:['ignore','pipe','pipe']});
const git=(...args)=>esegui('git',args);
function scrivi(nome,contenuto){
  const file=path.join(repo,nome);
  fs.mkdirSync(path.dirname(file),{recursive:true});
  fs.writeFileSync(file,contenuto);
}
function commit(){
  git('add','--all');
  git('-c','user.name=Test CI','-c','user.email=ci@example.invalid','-c','commit.gpgsign=false',
    'commit','--quiet','-m','Esempio per il selettore');
  return git('rev-parse','HEAD').trim();
}
function piano(base){
  return JSON.parse(esegui(process.execPath,['tools/test.js','--piano','--base',base]));
}

try{
  git('init','--quiet');
  scrivi('tools/test.js',fs.readFileSync(path.join(__dirname,'test.js')));
  scrivi('tools/esito-godot.js',fs.readFileSync(path.join(__dirname,'esito-godot.js')));   // test.js lo carica: senza, il pianificatore di prova non parte
  scrivi(workflow,contenutoWorkflow);
  scrivi('legacy-pwa/src/main.js','// versione iniziale\n');
  const base=commit();

  const casi=[
    {nome:'Godot da solo',file:'app/main.gd',attesi:{godot:true,pwa:false}},
    {nome:'sorgente PWA',file:'legacy-pwa/src/main.js',attesi:{godot:false,pwa:true}},
    {nome:'job PWA modificato',file:workflow,contenuto:contenutoWorkflow.replace('npm test','npm run test:rapido'),
      attesi:{godot:true,pwa:true,piano:true}},
    {nome:'altro job modificato',file:workflow,contenuto:contenutoWorkflow.replace('name: Radice','name: Controllo radice'),
      attesi:{godot:true,pwa:false,piano:true,workflow:true}},
    {nome:'pianificatore modificato',file:'tools/test.js',
      contenuto:fs.readFileSync(path.join(__dirname,'test.js'),'utf8')+'\n// modifica di prova\n',
      attesi:{godot:true,pwa:false,piano:true}},
    {nome:'test del pianificatore modificato',file:'tools/test-piano-ci.js',
      attesi:{godot:false,pwa:false,piano:true}}
  ];
  for(const {nome,file,contenuto,attesi} of casi){
    git('reset','--hard',base);
    scrivi(file,contenuto||'// modifica di prova\n');
    commit();
    const risultato=piano(base);
    for(const [chiave,valore] of Object.entries(attesi))assert.equal(risultato[chiave],valore,`${nome}: ${chiave}`);
    console.log(`[OK] ${nome}`);
  }
  assert.equal(piano('1'.repeat(40)).pwa,true,'base irraggiungibile: verifica PWA completa');
  assert.equal(piano('').pwa,true,'avvio senza base: verifica PWA completa');
  console.log('[OK] fallback con base assente o irraggiungibile');
}finally{
  fs.rmSync(repo,{recursive:true,force:true});
}
