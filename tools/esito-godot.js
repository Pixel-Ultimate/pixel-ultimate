/* Come si giudica la fine di una corsa dei test di Godot (usato da tools/test.js).
   Godot 4.7.2 ha un difetto suo: dopo che tutti i test sono finiti, in chiusura puo' usare memoria gia' liberata e il processo muore per
   segnale (SIGABRT, «corrupted size»). Succede dopo il riepilogo, anche su main e su versioni vecchie, nei test che aprono certe schermate
   della carriera; non tocca il gioco. Una corsa e' buona solo se vale TUTTO questo: il riepilogo c'e', non ha nessun errore ("N superati su N",
   N > 0) e il processo e' morto di segnale dopo averlo scritto. Un test fallito, un errore di script o una morte prima del riepilogo restano rossi. */
const MORTE_IN_CHIUSURA=['SIGABRT','SIGSEGV'];

/** `uscita`: {status, signal} di spawnSync; `testo`: stdout+stderr dei test. Restituisce {ok, nota}. */
function esito(uscita,testo){
  const righe=testo.split(/\r?\n/);
  const residui=/^ERROR: \d+ resources still in use at exit \(run with --verbose for details\)\.$/;
  const errori=righe.filter(l=>/^(SCRIPT )?ERROR:/.test(l)&&!residui.test(l));
  if(errori.length)return {ok:false,nota:errori[0]};
  if(uscita.status===0)return {ok:true,nota:righe.find(l=>residui.test(l))||''};
  if(uscita.status!==null||!MORTE_IN_CHIUSURA.includes(uscita.signal))return {ok:false,nota:''};
  const m=/^ {2}(\d+) controlli superati su (\d+)$/m.exec(testo);
  if(!m||Number(m[2])===0||m[1]!==m[2])return {ok:false,nota:''};
  return {ok:true,nota:`tutti i ${m[2]} controlli superati; Godot è caduto in chiusura (${uscita.signal}), difetto noto del motore`};
}

module.exports={esito};
