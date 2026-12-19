#!/usr/bin/env node
/* Prova le funzioni pure degli strumenti della radice sul preset VERO del repository (export_presets.cfg), senza scrivere nulla.
   Oggi: tools/prepara-export.js (che in CI mette identificativi e numero di build nei preset). Se questo si rompe, una build di distribuzione
   uscirebbe con l'identificativo sbagliato o senza numero di build: meglio accorgersene qui che dopo la consegna ai tester.
   Uso:  node tools/test-strumenti.js */
const fs=require('fs'),path=require('path');
const {imposta,calcola}=require('./prepara-export');
const cfg=fs.readFileSync(path.join(__dirname,'..','export_presets.cfg'),'utf8');
let tot=0,male=0;
const ok=(nome,cond,val='')=>{tot++;if(!cond)male++;console.log(`  [${cond?'OK':'NO'}] ${nome}${val?': '+val:''}`);};
const valore=(testo,sez,chiave)=>{let dentro=false;for(const r of testo.split('\n')){if(/^\[/.test(r))dentro=r===sez;else if(dentro&&r.startsWith(chiave+'='))return r.slice(chiave.length+1);}return undefined;};

console.log('== prepara-export: scrittura nel preset');
const a=imposta(cfg,'Android',{'version/code':57,'package/unique_name':'it.esempio.pixelultimate'});
ok('Android: sostituisce il numero di build',valore(a,'[preset.0.options]','version/code')==='57',valore(a,'[preset.0.options]','version/code'));
ok('Android: sostituisce l\'identificativo (testo tra virgolette)',valore(a,'[preset.0.options]','package/unique_name')==='"it.esempio.pixelultimate"');
ok('Android: non tocca il preset iOS',valore(a,'[preset.1.options]','application/bundle_identifier')==='""'&&a.split('[preset.1]')[1]===cfg.split('[preset.1]')[1]);
ok('è idempotente (due applicazioni = una)',imposta(a,'Android',{'version/code':57,'package/unique_name':'it.esempio.pixelultimate'})===a);
const b=imposta(cfg,'iOS',{'application/bundle_identifier':'org.esempio.pixelultimate','application/app_store_team_id':'ABCDE12XYZ','application/export_project_only':true});
ok('iOS: bundle identifier e team',valore(b,'[preset.1.options]','application/bundle_identifier')==='"org.esempio.pixelultimate"'&&valore(b,'[preset.1.options]','application/app_store_team_id')==='"ABCDE12XYZ"');
ok('iOS: valore booleano scritto senza virgolette',valore(b,'[preset.1.options]','application/export_project_only')==='true');
ok('iOS: non tocca il preset Android',b.split('[preset.1]')[0]===cfg.split('[preset.1]')[0]);
const c=imposta(cfg,'Android',{'chiave/nuova':1});
ok('una chiave assente si aggiunge dentro la sezione giusta',valore(c,'[preset.0.options]','chiave/nuova')==='1'&&valore(c,'[preset.1.options]','chiave/nuova')===undefined);
let msg='';try{imposta(cfg,'Web',{x:1});}catch(e){msg=e.message;}
ok('piattaforma senza preset: errore chiaro',/nessun|non ha un preset/.test(msg),msg);

console.log('== prepara-export: controllo dei valori');
const e=(...x)=>calcola(...x).errori.length;
ok('release senza APP_ID_ANDROID: errore',e('android','release',{NUMERO_BUILD:'5'})===1);
ok('debug senza APP_ID_ANDROID: solo avviso, identificativo provvisorio',e('android','debug',{NUMERO_BUILD:'5'})===0&&calcola('android','debug',{NUMERO_BUILD:'5'}).avvisi.length===1);
ok('numero di build non valido (0, abc, -1, 1.5): errore',['0','abc','-1','1.5'].every(n=>e('android','debug',{NUMERO_BUILD:n})>0));
ok('identificativo Android non valido (maiuscole, una sola parte, trattino): errore',['It.Esempio.x','solouno','it.esempio-x.gioco'].every(id=>e('android','debug',{NUMERO_BUILD:'1',APP_ID_ANDROID:id})>0));
ok('identificativo Android valido: chiavi con il tipo giusto (numero, testo)',(k=>typeof k['version/code']==='number'&&k['package/unique_name']==='it.esempio.pixelultimate')(calcola('android','release',{NUMERO_BUILD:'12',APP_ID_ANDROID:'it.esempio.pixelultimate'}).chiavi));
const play = {NUMERO_BUILD:'332',APP_ID_ANDROID:'it.esempio.pixelultimate'};
const aab = calcola('android','release',play,{aab:true});
ok('AAB release: Gradle, formato bundle e target API 36', !aab.errori.length &&
  aab.chiavi['gradle_build/use_gradle_build'] && aab.chiavi['gradle_build/export_format']===1 &&
  aab.chiavi['gradle_build/target_sdk']==='36');
ok('AAB rifiuta segnaposto, build code fuori intervallo e debug',
  e('android','release',{...play,APP_ID_ANDROID:'com.example.pixelultimate'},{aab:true})>0 &&
  e('android','release',{...play,NUMERO_BUILD:'2100000001'},{aab:true})>0 &&
  e('android','debug',play,{aab:true})>0);
ok('iOS senza identificativi: errore (senza --solo-progetto)',e('ios','release',{NUMERO_BUILD:'5'})===1);
ok('iOS solo progetto senza identificativi: segnaposto + avviso',(r=>r.errori.length===0&&r.avvisi.length>=1&&r.chiavi['application/bundle_identifier']==='org.example.pixelultimate')(calcola('ios','debug',{NUMERO_BUILD:'5'},{soloProgetto:true})));
ok('ID del team: minuscole e nomi sono rifiutati, ABCDE12XYZ accettato',e('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'abcde12xyz'})>0&&e('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'Mario Rossi'})>0&&e('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'ABCDE12XYZ'})===0);
ok('--firma senza identità o profilo: errore',e('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'ABCDE12XYZ'},{firma:true})>0);
ok('--firma completa: metodo ad hoc (2) e profilo scelti',(k=>k['application/export_method_release']===2&&k['application/provisioning_profile_specifier_release']==='Prof')(calcola('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'ABCDE12XYZ',IOS_IDENTITA_FIRMA:'Apple Distribution',IOS_PROFILO:'Prof'},{firma:true}).chiavi));
ok('--firma --appstore: metodo App Store (0) e profilo scelti',(k=>k['application/export_method_release']===0&&k['application/provisioning_profile_specifier_release']==='ProfAS')(calcola('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'ABCDE12XYZ',IOS_IDENTITA_FIRMA:'Apple Distribution',IOS_PROFILO:'ProfAS'},{firma:true,appStore:true}).chiavi));
ok('--appstore senza --firma: errore (TestFlight vuole un IPA firmato)',e('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'ABCDE12XYZ'},{appStore:true})>0);
ok('--appstore senza profilo: errore che nomina il profilo App Store',calcola('ios','release',{NUMERO_BUILD:'5',APP_BUNDLE_ID_IOS:'org.x.y',APPLE_TEAM_ID:'ABCDE12XYZ'},{firma:true,appStore:true}).errori.some(x=>/App Store/.test(x)));
console.log('== build-info');
const {costruisci,versioneProgetto}=require('./build-info');
const bi=costruisci({piattaforma:'Android',tipo:'debug'},{GITHUB_SHA:'a1b2c3d4e5f60718293a4b5c6d7e8f9012345678',GITHUB_HEAD_REF:'agg/prova'});
const campiApp=(fs.readFileSync(path.join(__dirname,'..','app','build.gd'),'utf8').match(/const CAMPI: Array\[String\] = \[([^\]]+)\]/)||[,''])[1].match(/"(\w+)"/g).map(x=>x.replace(/"/g,'')).sort();
ok('i campi scritti sono esattamente quelli che app/build.gd legge (CAMPI)',JSON.stringify(Object.keys(bi).sort())===JSON.stringify(campiApp)&&campiApp.length===6,Object.keys(bi).sort().join(','));
ok('la versione e\' quella di project.godot',bi.versione===versioneProgetto()&&/^\d+\.\d+\.\d+$/.test(bi.versione),bi.versione);
ok('commit e ramo dall\'ambiente di CI',bi.commit.startsWith('a1b2c3d')&&bi.ramo==='agg/prova');
ok('la data e\' ISO in UTC',/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z$/.test(bi.data),bi.data);
let m2='';try{costruisci({piattaforma:'Android',tipo:'prova'});}catch(e){m2=e.message;}
ok('tipo sconosciuto: errore',m2!=='',m2);
console.log('== note-distribuzione');
const {componi,novita}=require('./note-distribuzione');
const log=fs.readFileSync(path.join(__dirname,'..','docs','CHANGELOG.md'),'utf8');
ok('trova la sezione «Non ancora pubblicato» del registro vero',novita(log).length>=1,String(novita(log).length)+' righe');
ok('una sezione assente non da\' errori',novita('# Titolo\n\n## Altro\n- x\n').length===0);
ok('si ferma alla sezione successiva',(r=>r.length===1&&r[0]==='- a')(novita('## Non ancora pubblicato\n- a\n\n## 1.0\n- b\n')));
const nota=componi({piattaforma:'iOS',tipo:'release',numero:'57',note:'Provate il pull',changelog:'## Non ancora pubblicato\n- Novita uno\n'},{GITHUB_SHA:'a1b2c3d4e5f60718',GITHUB_REF_NAME:'main'});
ok('la nota ha build, piattaforma, commit, novita\' e il testo scritto a mano',/build 57/.test(nota)&&/iOS · release/.test(nota)&&/a1b2c3d/.test(nota)&&/Novita uno/.test(nota)&&/Provate il pull/.test(nota));
ok('la nota non rimanda al vecchio tasto di segnalazione',!nota.includes('Segnala un problema')&&!nota.includes('«!»'));
ok('la nota resta sotto i limiti di Firebase',componi({piattaforma:'Android',tipo:'debug',numero:'1',note:'x'.repeat(20000),changelog:log},{}).length<=3000);
console.log('== esito-godot (Godot che cade in chiusura)');
const {esito}=require('./esito-godot');
const RIEP=n=>`... \n  ${n} controlli superati su ${n}\n`;
for(const messaggio of ['SCRIPT ERROR: Invalid call','ERROR: Lambda capture at index 0 was freed.']){
  for(const fine of [{status:0},{status:null,signal:'SIGABRT'}])
    ok('un errore di Godot resta rosso anche dopo il riepilogo '+messaggio,!esito(fine,RIEP(5)+'\n'+messaggio).ok);
}
ok('le risorse residue alla chiusura restano visibili nel rapporto',esito({status:0},RIEP(5)+'\nERROR: 31 resources still in use at exit (run with --verbose for details).').nota.includes('31 resources'));
ok('uscita normale: buona',esito({status:0,signal:null},RIEP(5)).ok);
ok('morte per SIGABRT dopo tutti i controlli superati: buona, con la nota',(r=>r.ok&&/SIGABRT/.test(r.nota)&&/807/.test(r.nota))(esito({status:null,signal:'SIGABRT'},RIEP(807))));
ok('SIGSEGV dopo il riepilogo completo: buona',esito({status:null,signal:'SIGSEGV'},RIEP(3)).ok);
ok('un test fallito (N superati su M) con la morte: rossa',!esito({status:null,signal:'SIGABRT'},'  806 controlli superati su 807\n').ok);
ok('morte senza riepilogo (a meta\' corsa): rossa',!esito({status:null,signal:'SIGABRT'},'== tests/x.gd\n  [OK] a: \ncorrupted size\n').ok);
ok('riepilogo con zero controlli: rossa',!esito({status:null,signal:'SIGABRT'},RIEP(0)).ok);
ok('codice di uscita diverso da zero (test falliti): rossa anche col riepilogo',!esito({status:1,signal:null},RIEP(9)).ok);
ok('segnale diverso (SIGKILL, tempo scaduto): rossa',!esito({status:null,signal:'SIGKILL'},RIEP(9)).ok);
console.log(`\n${tot-male} controlli superati su ${tot}`);
process.exit(male?1:0);
