import test from 'node:test'
import assert from 'node:assert/strict'
import {processa} from './worker.mjs'

function prova() {
  const scritture = [], utenti = []
  const db = {ref: path => ({
    once: async () => ({
      val: () => path === 'deletionRequests' ? {a:1, 'non valido':2, futuro:9999} : {},
      forEach: fn => path === 'ut/seasons' && ['2026-10','2026-11'].forEach(key => fn({key}))
    }),
    update: async patch => {scritture.push(patch)}
  })}
  const auth = {deleteUser: async id => {utenti.push(id)}}
  return {db, auth, scritture, utenti}
}
test('senza conferma legge soltanto', async () => {
  const {db,auth,utenti,scritture} = prova()
  assert.deepEqual(await processa(db,auth,false,100),{richieste:1,completate:0,scartate:2,errori:0})
  assert.deepEqual([...utenti,...scritture],[])
})
test('unica modifica atomica, solo per il richiedente', async () => {
  const {db,auth,utenti,scritture} = prova()
  assert.equal((await processa(db,auth,true,100)).completate,1)
  assert.deepEqual(utenti,['a'])
  assert.equal(scritture.length,1)
  const [patch] = scritture
  for (const k of ['ut/players','uh/players','ut/teams','uh/teams','ut/seasons/2026-10','ut/seasons/2026-11','ut/statRate','ut/sessions','ut/gifts','ut/admins','ut/reports','deletionRequests']) assert.equal(patch[k+'/a'],null)
  assert.ok(patch['blockedUntil/a'] > Date.now())
  assert.ok(Object.keys(patch).every(k => k.endsWith('/a')))
  assert.equal(Object.keys(patch).length,13)
})
test('errore Auth conserva la richiesta', async () => {
  const {db,auth,scritture} = prova()
  auth.deleteUser = async () => { throw Error() }
  assert.equal((await processa(db,auth,true,100)).errori,1)
  assert.equal(scritture.length,0)
})
test('interruzione dopo Auth, nuovo tentativo completa il database', async () => {
  const {db,auth,scritture} = prova()
  const ref = db.ref
  db.ref = path => path ? ref(path) : {update: async () => {throw Error()}}
  assert.equal((await processa(db,auth,true,100)).errori,1)
  db.ref = ref
  auth.deleteUser = async () => {throw {code:'auth/user-not-found'}}
  assert.equal((await processa(db,auth,true,100)).completate,1)
  assert.equal(scritture.length,1)
})
test('nessuna richiesta, nessun account cancellato e blocco rinnovato preservato',async()=>{
  const {db,auth,utenti,scritture}=prova()
  let controllato=false
  db.ref=path=>({
    once:async()=>({val:()=>path==='blockedUntil'?{a:20}:{}}),
    transaction:async fn=>{
      assert.equal(path,'blockedUntil/a')
      assert.equal(fn(null),null)
      assert.equal(fn(20),null)
      assert.equal(fn(400),undefined)
      controllato=true
    }
  })
  await processa(db,auth,true,100)
  assert.ok(controllato)
  assert.deepEqual([...utenti,...scritture],[])
})

test('rimuove in entrambe le direzioni, preserva terzi e non sovrappone i percorsi',async()=>{
  const {db,auth,scritture}=prova()
  const ref=db.ref
  const dati={a:['b','a'],b:['a','c'],c:['b'],d:['a']}
  db.ref=p=>p==='ut/reports'?{once:async()=>({
    forEach:fn=>Object.entries(dati).forEach(([key,ids])=>fn({key,hasChild:id=>ids.includes(id)}))
  })}:ref(p)
  assert.equal((await processa(db,auth,true,100)).completate,1)
  const [patch]=scritture
  assert.deepEqual(Object.keys(patch).filter(k=>k.startsWith('ut/reports/')).sort(),
    ['ut/reports/a','ut/reports/b/a','ut/reports/d/a'])
  for(const k of ['ut/reports/a','ut/reports/b/a','ut/reports/d/a','deletionRequests/a']) assert.equal(patch[k],null)
})
test('lettura segnalazioni fallita prima di Auth, nessuna scrittura',async()=>{
  const {db,auth,scritture,utenti}=prova()
  const ref=db.ref
  db.ref=p=>p==='ut/reports'?{once:async()=>{throw Error('offline')}}:ref(p)
  await assert.rejects(processa(db,auth,true,100),/offline/)
  assert.deepEqual([...scritture,...utenti],[])
})
