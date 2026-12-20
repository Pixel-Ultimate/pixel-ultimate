/* Come si giudica la fine di una corsa dei test di Godot (usato da tools/test.js).
   Godot 4.7.2 ha un difetto suo: dopo che tutti i test sono finiti, in chiusura puo' usare memoria gia' liberata e il processo muore per
   segnale (SIGABRT, «corrupted size»). Succede dopo il riepilogo, anche su main e su versioni vecchie, nei test che aprono certe schermate
   della carriera; non tocca il gioco. Una corsa e' buona solo se vale TUTTO questo: il riepilogo c'e', non ha nessun errore ("N superati su N",
   N > 0) e il processo e' morto di segnale dopo averlo scritto. Un test fallito, un errore di script o una morte prima del riepilogo restano rossi.
   Il risultato tiene SEPARATI quattro fatti, cosi' la tolleranza non nasconde niente: `dettagli.test` (i controlli), `dettagli.chiusura` (uscita normale
   o caduta per segnale), `dettagli.risorse` (quante risorse sono rimaste vive alla chiusura, 0 se nessuna riga) e `dettagli.errori` (righe ERROR/SCRIPT ERROR).
   Con `{rigoroso:true}` (per la verifica notturna e il livello completo, quando il difetto del motore sara' risolto) anche la caduta in chiusura e le
   risorse residue rendono la corsa rossa: oggi, con Godot 4.7.2, la modalita' rigorosa fallirebbe quasi sempre, quindi non e' quella predefinita. */
const MORTE_IN_CHIUSURA=['SIGABRT','SIGSEGV'];

/** `uscita`: {status, signal} di spawnSync; `testo`: stdout+stderr dei test. Restituisce {ok, nota, dettagli}. */
function esito(uscita,testo,opzioni={}){
  const rigoroso=!!opzioni.rigoroso;
  const righe=testo.split(/\r?\n/);
  const residui=/^ERROR: (\d+) resources still in use at exit \(run with --verbose for details\)\.$/;
  const errori=righe.filter(l=>/^(SCRIPT )?ERROR:/.test(l)&&!residui.test(l));
  const rigaResidui=righe.map(l=>residui.exec(l)).find(Boolean);
  const m=/^ {2}(\d+) controlli superati su (\d+)$/m.exec(testo);
  const caduta=uscita.status===null&&MORTE_IN_CHIUSURA.includes(uscita.signal);
  const dettagli={
    test:m?`${m[1]}/${m[2]}`:null,
    chiusura:uscita.status===0?'normale':(uscita.status===null?`caduta (${uscita.signal})`:`codice ${uscita.status}`),
    risorse:rigaResidui?Number(rigaResidui[1]):0,
    errori:errori.length,
  };
  const rosso=nota=>({ok:false,nota,dettagli});
  if(errori.length)return rosso(errori[0]);
  if(uscita.status===0){
    if(rigoroso&&dettagli.risorse>0)return rosso(`rigoroso: ${dettagli.risorse} risorse ancora vive alla chiusura`);
    return {ok:true,nota:rigaResidui?rigaResidui[0]:'',dettagli};
  }
  if(!caduta)return rosso('');
  if(!m||Number(m[2])===0||m[1]!==m[2])return rosso('');
  if(rigoroso)return rosso(`rigoroso: tutti i ${m[2]} controlli superati, ma Godot è caduto in chiusura (${uscita.signal})`);
  return {ok:true,nota:`tutti i ${m[2]} controlli superati; Godot è caduto in chiusura (${uscita.signal}), difetto noto del motore`,dettagli};
}

module.exports={esito};
