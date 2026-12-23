#!/usr/bin/env node
/* Esporta i dati della PWA (legacy-pwa/) nei file JSON che legge il gioco Godot (dati/json/). Si apre la PWA completa in un browser e si leggono le stesse
   tabelle del gioco originale: i dati sono esattamente quelli. Da qui in poi i JSON sono la fonte (docs/PIANO-MIGRAZIONE-GODOT.md, sezione 8): non si ritoccano a mano.
   Uso:  node tools/dati/esporta-dati-pwa.js            riscrive i file
         node tools/dati/esporta-dati-pwa.js --verifica  non scrive: esce con 1 se un file salvato e' diverso da cio' che la PWA produce
   I decimali si scrivono come bit esatti («f:<esadecimale>», vedi tools/parita/pwa.js e docs/GUIDA-PORTING.md). Uscita deterministica.
   DATI_V (in dati/json/manifest.json) sale quando cambia il contenuto di una tabella. Serve Playwright (legacy-pwa: npm install). */
const fs=require('fs'),path=require('path');
const {versionePwa,codifica,ROOT}=require('../parita/pwa');
const {apri}=require('../parita/pwa-browser');
// tabelle: nome del file -> espressione valutata DENTRO la PWA (deve restituire solo dati)
const TABELLE={
  generazione:`({nomi:NAME_POOL,cognomi:SURN,capelli:HAIR_COLORS,pelle:SKIN_TONES,aspetti:LOOKS})`,   // aspetti: giocatori veri (12-allenamenti-rose.js + 23-aspetti-veri.js)
  italia:`({serie:SERIES,nomi_serie:SERIES_NAME,team:TEAM,real:REAL})`,                   // REAL e' gia' unito alla revisione Overall 2026 (ovrMergeIT): si esporta il risultato
  stemmi:`({art:CLUB_ART,mark:CLUB_MARK,abbr:CLUB_ABBR,mono:CLUB_MONO,norm:(()=>{const m={};for(const [a,b] of [[0xA0,0x250],[0x1E00,0x1F00],[0xFB00,0xFB07]])for(let c=a;c<b;c++){const ch=String.fromCharCode(c),n=ch.normalize('NFKD').replace(/[\\u0300-\\u036f]/g,'');if(n!==ch)m[ch]=n;}return m;})()})`,   // stemmi e sigle dei club (20-ui/02a-stemmi-dati.js): griglie a corse orizzontali, nessuna immagine
  sponsor:`({icone:SP_ICON,marchi:SP_BRAND,locali:SP_LOCAL,nomi:SP_NAMES})`,   // marchi degli sponsor e dei cartelloni (20-ui/18-cartelloni.js, 30-carriera/26-economia-partita.js)
  sprite:`({crew_p:CREW_P,cam_f:SP_CAM_F,cam_b:SP_CAM_B,photo:SP_PHOTO,man_f:SP_MAN_F,man_b:SP_MAN_B,coach_b:SP_COACH_B,cooler:SP_COOLER,bag:SP_BAG,snowman:SP_SNOWMAN,umb:SP_UMB,dolly:SP_DOLLY,pack:SP_PACK,duffel:SP_DUFFEL,bottle:SP_BOTTLE,discs:SP_DISCS,hoodie:SP_HOODIE,cooler2:SP_COOLER2,end_c:END_C})`,   // sprite a righe di caratteri del bordocampo e dei fondi campo (20-ui/24-bordocampo-persone.js, 24b-fondi-campo.js)
  usa:`({conf:US_CONF,raw:US_RAW,ck:US_CK,w_clubs:UW_CLUBS,w_rosters:UW_ROSTERS,age:US_AGE,age_hi:US_AGE_HI,ufa_award:US_UFA_AWARD,ff:US_FF,pow_fix:US_POW_FIX,ufa_roster:[...US_UFA_ROSTER],ufa_hist:US_UFA_HIST,core:US_CORE,star_club:US_STAR_CLUB,fn:US_FN,ln:US_LN,out:[...US_OUT],w_fn:UW_FN,w_surnames:UW_SURNAMES,rep:US_REP,cap:US_CAP,roster_add:US_ROSTER_ADD,roster_age:US_ROSTER_AGE,stage:US_STAGE,natround:US_NATROUND,prize:US_PRIZE})`,   // campionato USA e USA Women (35-usa/)
  leghe:`({def:LN_DEF,old:LN_OLD,cl:LN_CL,pl:LN_PL,pl_plus:LN_PL_PLUS,eucs_open:LN_EUCS_OPEN_LEVEL,pow_fix:LN_POW_FIX,bonus_fix:LN_BONUS_FIX,women_first:LN_WOMEN_FIRST_NAMES,age_hi:LN_AGE_HI,geo_x:LN_GEO_X,star_club:LN_STAR_CLUB,dual:LN_DUAL,out:[...LN_OUT],pool:LN_POOL,boost:LN_BOOST,be_add:LN_BE_ADD,be_age:LN_BE_AGE,de_add:LN_DE_ADD,de_age:LN_DE_AGE})`,   // leghe europee (37-leghe/)
  ovr:`({dati:OVR_2026,out:OVR_OUT,force:OVR_FORCE,add:OVR_ADD,dual_us:[...OVR_DUAL_US],cap_est:OVR_CAP_EST,shift:OVR_SHIFT,pow:OVR_POW,part:OVR_PART,other:[...OVR_OTHER],adj:OVR_ADJ,eta_int:ROSTER_AGE_INT_2026,eta_est:ROSTER_AGE_EST_2026,nfd:(()=>{const m={};for(const [a,b] of [[0xA0,0x250],[0x1E00,0x1F00],[0xFB00,0xFB07]])for(let c=a;c<b;c++){const ch=String.fromCharCode(c),n=ch.normalize('NFD').replace(/[\\u0300-\\u036f]/g,'');if(n!==ch)m[ch]=n;}return m;})()})`,   // revisione Overall 2026 delle rose (30-carriera/00-*.js): serve alle rose dei club USA ed europei
  europa:`({clubs:EU_CLUBS,slots:EU_SLOTS,cc:EU_CC,prize:EU_PRIZE})`,   // EUCF (36-europa/)
  stelle:`({stars:STARS})`,   // giocatori internazionali veri del mercato (30-carriera/06-mercato-internazionali.js)
  ritratti:`({cols:AVR_COLS,names:AVR_NAMES.split('~'),club:AVR_CLUB,shirt:AVR_SHIRT})`,   // i ritratti dei giocatori veri: l'indice per nome, la maglia di ogni squadra (30-carriera/10b-avatar-dati.js, 10c-avatar-retro.js); il foglio e' assets/immagini/ritratti.png
  manuale:`({tutorial:TUT,passi:PP_STEPS.map(s=>{const o={id:s.id,t:s.t,x:s.x};if(s.a)o.a=s.a;return o;}),guida:(()=>{const pulisci=h=>h.replace(/\\s+/g,' ').trim();const voce=li=>{const c=li.cloneNode(true);for(const u of c.querySelectorAll(':scope > ul'))u.remove();const o={x:pulisci(c.innerHTML)};const sub=[...li.querySelectorAll(':scope > ul > li')].map(voce);if(sub.length)o.s=sub;return o;};return [...document.querySelectorAll('#gdTabs button')].map(b=>({t:b.textContent.trim(),v:[...document.querySelectorAll('#gdBody > .gsec[data-g="'+b.dataset.g+'"] > li')].map(voce)}));})()})`,   // testi per imparare: tutorial a capitoli (20-tutorial-contenuti.js), passi dei Primi passi (14-primi-passi.js) e Guida a schede (07-guida.html)
  riconoscimenti:`({lg:RIC_LG,eu:RIC_EU,comp:RIC_COMP,ut:RIC_UT,al:RIC_AL,mat:RIC_MAT})`,   // badge dei Riconoscimenti (50-schermate/34-riconoscimenti.js)
  lingua_en:`({txt:LANG_TXT.en,pat:LANG_PAT.en,blk:LANG_BLK.en})`,   // dizionario en: testi interi, modelli con {0} e paragrafi con grassetti (20-ui/31-lingua-*.js, 32-lingua-*-blocchi.js)
  lingua_fr:`({txt:LANG_TXT.fr,pat:LANG_PAT.fr,blk:LANG_BLK.fr})`,   // dizionario fr: testi interi, modelli con {0} e paragrafi con grassetti (20-ui/31-lingua-*.js, 32-lingua-*-blocchi.js)
  lingua_de:`({txt:LANG_TXT.de,pat:LANG_PAT.de,blk:LANG_BLK.de})`,   // dizionario de: testi interi, modelli con {0} e paragrafi con grassetti (20-ui/31-lingua-*.js, 32-lingua-*-blocchi.js)
  grafica:`({club_font:CLUB_FONT,venues:VENUES,syn:SYN,kits:KITS,kit_away:KIT_AWAY,dig35:DIG35,schemi_att:ATTS,schemi_def:DEFS,nomi_att:ATT_NAME,nomi_def:DEF_NAME})`   // tabelle del disegno della partita (20-ui/): lettere a blocchi, prati, divise, cifre
};
const DATI_V=18;
(async()=>{
  const verifica=process.argv.includes('--verifica');
  const ver=versionePwa(),pwa=await apri();let diversi=0;const manifesto={DATI_V,pwa_src:ver,tabelle:{}};
  const dir=path.join(ROOT,'dati','json');
  const scrivi=(file,testo)=>{const vecchio=fs.existsSync(file)?fs.readFileSync(file,'utf8'):null,rel=path.relative(ROOT,file);
    if(verifica){if(vecchio!==testo){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,testo);console.log(`${vecchio===testo?'invariato':'scritto'}: ${rel}`);}};
  for(const [nome,espr] of Object.entries(TABELLE)){
    const d=await pwa.ev(espr);
    manifesto.tabelle[nome]={voci:Object.fromEntries(Object.entries(d).map(([k,v])=>[k,Array.isArray(v)?v.length:Object.keys(v).length]))};
    scrivi(path.join(dir,nome+'.json'),JSON.stringify({origine:{pwa_src:ver,generato_da:'tools/dati/esporta-dati-pwa.js'},dati:codifica(d)})+'\n');
  }
  // il foglio dei ritratti (841 sprite 32x32) come PNG vero: il PWA lo tiene in un data URI
  const foglio=await pwa.ev('AVR_SHEET'),png=Buffer.from(String(foglio).replace(/^data:image\/png;base64,/,''),'base64'),fpng=path.join(ROOT,'assets','immagini','ritratti.png');
  {const vecchio=fs.existsSync(fpng)?fs.readFileSync(fpng):null,uguale=vecchio&&vecchio.equals(png),rel=path.relative(ROOT,fpng);
    if(verifica){if(!uguale){diversi++;console.log('DIVERSO: '+rel);}else console.log('ok: '+rel);}
    else{fs.mkdirSync(path.dirname(fpng),{recursive:true});if(!uguale)fs.writeFileSync(fpng,png);console.log(`${uguale?'invariato':'scritto'}: ${rel}`);}}
  scrivi(path.join(dir,'manifest.json'),JSON.stringify(manifesto,null,1)+'\n');
  await pwa.chiudi();
  if(pwa.errori.length){console.log('ERRORI della pagina:',pwa.errori.slice(0,3));process.exit(1);}
  process.exit(diversi?1:0);
})().catch(e=>{console.error(e);process.exit(1);});
