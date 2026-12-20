// La coda è scrivibile solo dall'UID autenticato. Nessun UID da riga di comando.
export async function processa(db, auth, applica = false, ora = Date.now()) {
  const snapshot = await db.ref('deletionRequests').once('value')
  const richieste = snapshot.val() ?? {}
  const report = {richieste: 0, completate: 0, scartate: 0, errori: 0}
  const operazioni = []
  for (const [uid, data] of Object.entries(richieste)) {
    if (!/^[a-zA-Z0-9_-]{1,128}$/.test(uid) || !Number.isSafeInteger(data) || data <= 0 || data > ora) {
      report.scartate++
      continue
    }
    report.richieste++
    if (applica) operazioni.push(uid)
  }
  if (!applica) return report
  // Dopo la cancellazione Auth un ID token già emesso può restare utilizzabile.
  // Le regole negano il riuso dell'UID per altre due ore.
  const blocchi = (await db.ref('blockedUntil').once('value')).val() ?? {}
  for (const [uid, fine] of Object.entries(blocchi)) {
    if (/^[a-zA-Z0-9_-]{1,128}$/.test(uid) && Number.isSafeInteger(fine) && fine < ora) {
      await db.ref('blockedUntil/'+uid).transaction(v => v === null || v === fine ? null : undefined)
    }
  }
  if (!operazioni.length) return report
  // Le regole impediscono nuove segnalazioni verso profili in coda o rimossi.
  // Leggere dopo la coda e prima di Auth. Nessuna riscrittura dell'intero ramo.
  const reports = await db.ref('ut/reports').once('value')
  const stagioni = []
  const archivio = await db.ref('ut/seasons').once('value')
  archivio.forEach(s => { stagioni.push(s.key) })
  for (const uid of operazioni) {
    try {
      // La richiesta resta attiva fino alla riuscita di entrambe le operazioni.
      const paths = ['ut/players','ut/teams','uh/players','uh/teams','ut/gifts',
        'ut/admins','ut/sessions','ut/statRate','ut/reports','deletionRequests',
        ...stagioni.map(s => 'ut/seasons/'+s)]
      const patch = Object.fromEntries(paths.map(path => [path+'/'+uid, null]))
      reports.forEach(sender => {
        if (sender.key !== uid && sender.hasChild(uid)) {
          if (!/^[a-zA-Z0-9_-]{1,128}$/.test(sender.key)) throw Error('UID segnalante non valido')
          patch['ut/reports/'+sender.key+'/'+uid] = null
        }
      })
      try { await auth.deleteUser(uid) }
      catch (err) { if (err.code !== 'auth/user-not-found') throw err }
      patch['blockedUntil/'+uid] = Math.max(ora, Date.now()) + 7200000
      await db.ref().update(patch)
      report.completate++
    } catch { report.errori++ }
  }
  return report
}
