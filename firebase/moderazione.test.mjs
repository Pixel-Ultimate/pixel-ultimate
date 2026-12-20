import test from 'node:test'
import assert from 'node:assert/strict'
import {elenco, rimuovi} from './moderazione.mjs'

function finto(dati) {
  const scritture = []
  const leggi = path => path.split('/').reduce((n, k) => (n == null ? n : n[k]), dati) ?? null
  const db = {ref: path => ({once: async () => ({val: () => (path ? leggi(path) : dati)}), update: async patch => { scritture.push(patch) }})}
  db.ref = (orig => path => path === undefined ? {update: async patch => { scritture.push(patch) }} : orig(path))(db.ref)
  return {db, scritture}
}
const dati = {ut: {
  reports: {a: {x: {n: 'Brutto', r: 'o', at: 5}, y: {n: 'Admin', r: 'i', at: 9}}, b: {x: {n: 'Brutto', r: 'o', at: 7}, b: {n: 'io', r: 'o', at: 1}}, 'non valido': {x: {n: 'z', r: 'o', at: 1}}},
  players: {x: {n: 'Brutto2'}}}}

test('elenco: per giocatore segnalato, piu persone prima', async () => {
  const {db} = finto(dati)
  const r = await elenco(db)
  assert.deepEqual(r.map(x => x.uid), ['x', 'y'])
  assert.equal(r[0].persone, 2)
  assert.equal(r[0].nomeOra, 'Brutto2')
  assert.equal(r[1].nomeOra, null)
  assert.match(r[0].motivi, /offensivo x2/)
  assert.equal(r[0].ultima, 7)
})
test('rimuovi senza conferma non scrive niente', async () => {
  const {db, scritture} = finto(dati)
  const r = await rimuovi(db, 'x', false, 100)
  assert.deepEqual(r, {uid: 'x', applicato: false, segnalazioniPulite: 2})
  assert.deepEqual(scritture, [])
})
test('rimuovi con conferma: richiesta di cancellazione e segnalazioni pulite, nient altro', async () => {
  const {db, scritture} = finto(dati)
  await rimuovi(db, 'x', true, 100)
  assert.deepEqual(scritture, [{'deletionRequests/x': 100, 'ut/reports/a/x': null, 'ut/reports/b/x': null}])
})
test('identificativi non validi rifiutati', async () => {
  const {db} = finto(dati)
  for (const uid of ['', 'a b', '../x', 'x/y', null, 'a'.repeat(129)]) await assert.rejects(() => rimuovi(db, uid, true))
})
