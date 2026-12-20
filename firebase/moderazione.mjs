// Strumento di chi gestisce il gioco: legge le segnalazioni dei nomi (ut/reports/<chi segnala>/<chi e' segnalato>) e, se serve, toglie un giocatore.
// Togliere = scrivere la richiesta di cancellazione di quel profilo: poi la completa il giro orario di processa.mjs (utente Auth, rose, classifiche, premi, blocco dell'accesso).
// Nessun UID da riga di comando senza controllo: solo identificativi nel formato di Firebase, e mai il proprio.
const UID = /^[a-zA-Z0-9_-]{1,128}$/
const MOTIVI = {o: 'offensivo', i: 'finge di essere altri o il gioco', a: 'altro'}

// Raggruppa per giocatore segnalato: quante persone diverse lo hanno segnalato, con quali motivi e quale nome aveva quando e' stato segnalato.
export async function elenco(db) {
  const radice = (await db.ref('ut/reports').once('value')).val() ?? {}
  const per = new Map()
  for (const [chi, segnalati] of Object.entries(radice)) {
    if (!UID.test(chi) || typeof segnalati !== 'object' || segnalati === null) continue
    for (const [uid, s] of Object.entries(segnalati)) {
      if (!UID.test(uid) || uid === chi || typeof s !== 'object' || s === null) continue
      const v = per.get(uid) ?? {uid, persone: 0, motivi: {}, nomi: new Set(), ultima: 0}
      v.persone++
      v.motivi[s.r] = (v.motivi[s.r] ?? 0) + 1
      if (typeof s.n === 'string') v.nomi.add(s.n)
      if (Number.isSafeInteger(s.at)) v.ultima = Math.max(v.ultima, s.at)
      per.set(uid, v)
    }
  }
  const righe = []
  for (const v of per.values()) {
    const nome = (await db.ref('ut/players/' + v.uid + '/n').once('value')).val()
    righe.push({uid: v.uid, nomeOra: typeof nome === 'string' ? nome : null, nomiSegnalati: [...v.nomi], persone: v.persone,
      motivi: Object.entries(v.motivi).map(([k, n]) => `${MOTIVI[k] ?? k} x${n}`).join(', '), ultima: v.ultima})
  }
  return righe.sort((a, b) => b.persone - a.persone || b.ultima - a.ultima)
}

// Toglie un giocatore: richiesta di cancellazione (la completa processa.mjs) e pulizia delle segnalazioni che lo riguardano.
export async function rimuovi(db, uid, applica = false, ora = Date.now()) {
  if (typeof uid !== 'string' || !UID.test(uid)) throw Error('Identificativo non valido')
  const radice = (await db.ref('ut/reports').once('value')).val() ?? {}
  const patch = {['deletionRequests/' + uid]: ora}
  for (const [chi, segnalati] of Object.entries(radice)) {
    if (UID.test(chi) && segnalati && typeof segnalati === 'object' && uid in segnalati) patch['ut/reports/' + chi + '/' + uid] = null
  }
  if (applica) await db.ref().update(patch)
  return {uid, applicato: applica, segnalazioniPulite: Object.keys(patch).length - 1}
}
