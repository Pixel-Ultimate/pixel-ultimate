#!/usr/bin/env node
/* Prepara l'SDK Android per esportare con Godot e dice a Godot dove stanno JDK e SDK, cosi' lo stesso comando vale sul proprio computer e in CI.
   In ordine:
     1. sceglie la cartella dell'SDK: --sdk <cartella>, poi ANDROID_HOME, ANDROID_SDK_ROOT, poi ~/Android/Sdk (Windows: %LOCALAPPDATA%\Android\Sdk);
     2. se mancano gli strumenti da riga di comando li scarica da dl.google.com (impronta SHA-1 dal catalogo ufficiale di Google);
     3. verifica che le licenze dell'SDK Android siano GIA' accettate (cartella licenses/ dell'SDK) e installa i pacchetti richiesti da Godot 4.7 (PACCHETTI);
     4. scrive nelle impostazioni dell'editor di Godot (editor_settings-<versione>.tres) i due percorsi che l'esportazione cerca:
        export/android/android_sdk_path e export/android/java_sdk_path (Godot non legge variabili d'ambiente per questi).
   LICENZE: accettare l'accordo dell'SDK Android (https://developer.android.com/studio/terms) e' una decisione di chi usa lo strumento, non dello strumento.
   Le immagini dei runner di GitHub hanno gia' le licenze accettate; sul proprio computer si accettano con «sdkmanager --licenses» oppure,
   dopo averle lette, con l'opzione esplicita --accetta-licenze. Senza, lo strumento si ferma e lo dice.
   NON servono NDK ne' CMake: servono solo alle build Gradle (AAB), non all'APK costruito con il modello precompilato.
   Uso:  node tools/android-sdk.js [--sdk <cartella>] [--accetta-licenze] [--solo-percorsi] [--aab]   (--solo-percorsi: non scarica ne' installa nulla)
   Serve un JDK 17 o piu' recente (JAVA_HOME, oppure «java» nel PATH). NODE_USE_ENV_PROXY=1 se la rete passa da un proxy (Node >= 22.21). */
const fs=require('fs'),os=require('os'),path=require('path'),crypto=require('crypto'),{spawnSync}=require('child_process'),{Readable}=require('stream'),{pipeline}=require('stream/promises');
const PACCHETTI=['platform-tools','build-tools;35.0.1','platforms;android-35'];   // https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html
// Versioni del template Gradle di Godot 4.7.2 (config.gradle in android_source.zip).
const PACCHETTI_AAB=['platform-tools','build-tools;36.1.0','platforms;android-36','ndk;29.0.14206865'];
const log=(...a)=>console.error('[android-sdk]',...a);
const arg=n=>{const i=process.argv.indexOf(n);return i>=0?process.argv[i+1]:null;};
const cartellaSdk=()=>arg('--sdk')||process.env.ANDROID_HOME||process.env.ANDROID_SDK_ROOT||(process.platform==='win32'?path.join(process.env.LOCALAPPDATA||os.homedir(),'Android','Sdk'):path.join(os.homedir(),'Android','Sdk'));
function trovaJdk(){
  const cand=[process.env.JAVA_HOME];
  const w=spawnSync(process.platform==='win32'?'where':'which',['java'],{encoding:'utf8'});
  if(w.status===0){const j=fs.realpathSync(w.stdout.split('\n')[0].trim());cand.push(path.dirname(path.dirname(j)));}
  for(const c of cand)if(c&&fs.existsSync(path.join(c,'bin',process.platform==='win32'?'keytool.exe':'keytool')))return c;
  throw new Error('JDK non trovato: installa OpenJDK 17 (o piu\' recente) e imposta JAVA_HOME');
}
const sdkmanager=sdk=>path.join(sdk,'cmdline-tools','latest','bin',process.platform==='win32'?'sdkmanager.bat':'sdkmanager');
const licenzeAccettate=sdk=>fs.existsSync(path.join(sdk,'licenses','android-sdk-license'));
async function scarica(url,dest,sha1){
  const r=await fetch(url,{redirect:'follow'});if(!r.ok)throw new Error(`risposta ${r.status} da ${url}`);
  const h=crypto.createHash('sha1');fs.mkdirSync(path.dirname(dest),{recursive:true});
  await pipeline(Readable.fromWeb(r.body),async function*(s){for await(const c of s){h.update(c);yield c;}},fs.createWriteStream(dest));
  if(sha1&&h.digest('hex')!==sha1){fs.rmSync(dest,{force:true});throw new Error('impronta SHA-1 diversa da quella del catalogo di Google: scaricamento scartato');}
}
async function installaStrumenti(sdk){
  if(fs.existsSync(sdkmanager(sdk)))return;
  const sistema=process.platform==='win32'?'win':process.platform==='darwin'?'mac':'linux';
  log('scarico gli strumenti da riga di comando dell\'SDK Android…');
  const cat=await(await fetch('https://dl.google.com/android/repository/repository2-3.xml')).text();
  const versioni=[...cat.matchAll(new RegExp(`commandlinetools-${sistema}-(\\d+)_latest\\.zip`,'g'))].map(m=>+m[1]);
  if(!versioni.length)throw new Error('non trovo gli strumenti da riga di comando nel catalogo di Google');
  const nome=`commandlinetools-${sistema}-${Math.max(...versioni)}_latest.zip`,i=cat.indexOf(nome);
  const sha=(cat.slice(Math.max(0,i-400),i).match(/<checksum type="sha1">([0-9a-f]{40})<\/checksum>\s*<url>\s*$/)||[])[1]||(cat.slice(i-400,i).match(/([0-9a-f]{40})/g)||[]).pop();
  if(!sha)throw new Error('non trovo l\'impronta degli strumenti nel catalogo di Google: non scarico senza poterla verificare');
  const zip=path.join(sdk,'.scaricati',nome);await scarica('https://dl.google.com/android/repository/'+nome,zip,sha);
  const tmp=path.join(sdk,'.scaricati','estratto');fs.rmSync(tmp,{recursive:true,force:true});fs.mkdirSync(tmp,{recursive:true});
  const r=process.platform==='win32'?spawnSync('tar',['-xf',zip,'-C',tmp]):spawnSync('unzip',['-q','-o',zip,'-d',tmp]);
  if(r.status!==0)throw new Error('estrazione degli strumenti fallita');
  fs.mkdirSync(path.join(sdk,'cmdline-tools'),{recursive:true});fs.rmSync(path.join(sdk,'cmdline-tools','latest'),{recursive:true,force:true});
  fs.renameSync(path.join(tmp,'cmdline-tools'),path.join(sdk,'cmdline-tools','latest'));fs.rmSync(path.join(sdk,'.scaricati'),{recursive:true,force:true});
  if(process.platform!=='win32')for(const f of fs.readdirSync(path.join(sdk,'cmdline-tools','latest','bin')))fs.chmodSync(path.join(sdk,'cmdline-tools','latest','bin',f),0o755);
}
function installaPacchetti(sdk,jdk){
  const env={...process.env,JAVA_HOME:jdk};
  if(!licenzeAccettate(sdk)){
    if(!process.argv.includes('--accetta-licenze'))throw new Error(`le licenze dell'SDK Android non sono accettate (manca ${path.join(sdk,'licenses','android-sdk-license')}).\n  Leggi l'accordo su https://developer.android.com/studio/terms, poi accettalo tu con «${sdkmanager(sdk)} --sdk_root=${sdk} --licenses»\n  oppure rilancia questo comando con --accetta-licenze (accetti l'accordo con quell'opzione). Non lo faccio al posto tuo.`);
    log('accetti le licenze dell\'SDK Android (https://developer.android.com/studio/terms) con --accetta-licenze');
    const r=spawnSync(sdkmanager(sdk),['--sdk_root='+sdk,'--licenses'],{input:'y\n'.repeat(40),env,stdio:['pipe','ignore','inherit']});
    if(r.status!==0)throw new Error('accettazione delle licenze fallita');
  }
  const pacchetti=process.argv.includes('--aab')?PACCHETTI_AAB:PACCHETTI;
  log('installo: '+pacchetti.join(', '));
  const r=spawnSync(sdkmanager(sdk),['--sdk_root='+sdk,...pacchetti],{env,stdio:'inherit'});
  if(r.status!==0)throw new Error('installazione dei pacchetti fallita');
}
function fileImpostazioni(){   // «editor_settings-4.7.tres» nella cartella di configurazione di Godot
  const v=fs.readFileSync(path.join(__dirname,'..','.godot-version'),'utf8').trim().split('.').slice(0,2).join('.');
  const d=process.platform==='win32'?path.join(process.env.APPDATA||os.homedir(),'Godot'):process.platform==='darwin'?path.join(os.homedir(),'Library','Application Support','Godot'):path.join(process.env.XDG_CONFIG_HOME||path.join(os.homedir(),'.config'),'godot');
  return path.join(d,`editor_settings-${v}.tres`);
}
function scriviPercorsi(sdk,jdk){
  const f=fileImpostazioni();
  if(!fs.existsSync(f)){   // la prima apertura dell'editor la crea: si fa partire Godot senza finestra
    const godot=require('./godot-scarica').trova();if(!godot)throw new Error('Godot non trovato: esegui prima «node tools/godot-scarica.js»');
    spawnSync(godot,['--headless','--path',path.join(__dirname,'..'),'--import'],{stdio:'ignore'});
    if(!fs.existsSync(f))throw new Error('Godot non ha creato '+f);
  }
  let t=fs.readFileSync(f,'utf8');
  const imposta=(k,v)=>{const riga=`${k} = ${JSON.stringify(v)}`,re=new RegExp('^'+k.replace(/[/.]/g,'\\$&')+' = .*$','m');t=re.test(t)?t.replace(re,riga):t.replace(/^\[resource\]\n/m,m=>m+riga+'\n');};
  imposta('export/android/android_sdk_path',sdk);imposta('export/android/java_sdk_path',jdk);
  fs.writeFileSync(f,t);log(`percorsi scritti in ${f}`);
}
(async()=>{
  const sdk=path.resolve(cartellaSdk()),jdk=trovaJdk();
  log(`SDK: ${sdk} · JDK: ${jdk}`);
  if(!process.argv.includes('--solo-percorsi')){await installaStrumenti(sdk);installaPacchetti(sdk,jdk);}
  scriviPercorsi(sdk,jdk);
  console.log(sdk);
})().catch(e=>{console.error('[android-sdk] ERRORE: '+e.message);process.exit(1);});
