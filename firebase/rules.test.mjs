import {test} from 'node:test'
import {readFileSync} from 'node:fs'
import {initializeTestEnvironment,assertFails,assertSucceeds} from '@firebase/rules-unit-testing'
import {ref,set,get,update,query,orderByChild,limitToLast,serverTimestamp,increment} from 'firebase/database'

test('permessi RTDB su progetto dimostrativo', async t => {
  const env = await initializeTestEnvironment({projectId:'demo-pixel-ultimate',database:{
    host:'127.0.0.1',port:9000,rules:readFileSync(new URL('./database.rules.json',import.meta.url),'utf8')}})
  t.after(() => env.cleanup())
  await env.clearDatabase()
  await env.withSecurityRulesDisabled(c=>set(ref(c.database(),'ut/adminKey'),'demo-only'))
  const a = env.authenticatedContext('a').database()
  const b = env.authenticatedContext('b').database()
  const classifica = (db,n) => get(query(ref(db,'ut/players'),orderByChild('p'),limitToLast(n)))
  await assertFails(classifica(env.unauthenticatedContext().database(),40))
  await assertFails(get(ref(a,'ut/players')))
  await assertFails(classifica(a,51))
  await assertSucceeds(classifica(a,50))
  await assertFails(get(ref(a,'uh/teams')))
  await assertSucceeds(get(ref(a,'uh/teams/b')))
  const profilo = {n:'Test',p:1000,g:0,w:0,l:0,pw:52,u:serverTimestamp()}
  await assertFails(set(ref(b,'ut/players/a'),profilo))
  await assertSucceeds(set(ref(a,'ut/players/a'),profilo))
  await assertFails(set(ref(a,'ut/players/a'),null))
  await assertFails(get(ref(a,'ut/adminKey')))
  await assertFails(get(ref(a,'ut/stats')))
  const conta = {'statRate/a':serverTimestamp(),'stats/2026-12-01/apre':increment(1)}
  await assertFails(update(ref(b,'ut'),conta))
  await assertFails(update(ref(a,'ut'),{...conta,'stats/2026-12-01/apre':increment(101)}))
  await assertSucceeds(update(ref(a,'ut'),conta))
  await new Promise(resolve=>setTimeout(resolve,10))
  await assertFails(update(ref(a,'ut'),conta))
  const sessione = ref(a,'ut/sessions/a')
  await assertFails(set(sessione,{k:'errata',at:serverTimestamp()}))
  await assertSucceeds(set(sessione,{k:'demo-only',at:serverTimestamp()}))
  await assertFails(get(sessione))
  await assertSucceeds(get(ref(a,'ut/stats')))
  await assertSucceeds(set(sessione,null))
  await assertFails(get(ref(a,'ut/stats')))
  await assertFails(set(ref(b,'deletionRequests/a'),serverTimestamp()))
  await assertSucceeds(set(ref(a,'deletionRequests/a'),serverTimestamp()))
  await assertFails(classifica(a,40))
  await assertFails(set(ref(a,'deletionRequests/a'),null))
  await assertSucceeds(classifica(b,40))
})

test('segnalazioni dei nomi: solo scrittura, una per giocatore, mai a nome di altri', async t => {
  const env = await initializeTestEnvironment({projectId:'demo-pixel-ultimate',database:{
    host:'127.0.0.1',port:9000,rules:readFileSync(new URL('./database.rules.json',import.meta.url),'utf8')}})
  t.after(() => env.cleanup())
  await env.clearDatabase()
  const a = env.authenticatedContext('a').database()
  const b = env.authenticatedContext('b').database()
  await env.withSecurityRulesDisabled(c=>update(ref(c.database()),{
    'ut/players/a/n':'A','uh/players/b/n':'B','ut/players/c/n':'C','ut/players/d/n':'D','blockedUntil/d':Date.now()+60000
  }))
  const segnalazione = {n:'Nome',r:'o',at:serverTimestamp()}
  await assertFails(set(ref(env.unauthenticatedContext().database(),'ut/reports/a/b'),segnalazione))
  await assertFails(set(ref(b,'ut/reports/a/b'),segnalazione))
  await assertFails(set(ref(a,'ut/reports/a/a'),segnalazione))
  await assertFails(set(ref(a,'ut/reports/a/b'),{...segnalazione,r:'x'}))
  await assertFails(set(ref(a,'ut/reports/a/b'),{...segnalazione,n:''}))
  await assertFails(set(ref(a,'ut/reports/a/b'),{...segnalazione,n:'x'.repeat(21)}))
  await assertFails(set(ref(a,'ut/reports/a/b'),{...segnalazione,extra:1}))
  await assertFails(set(ref(a,'ut/reports/a/missing'),segnalazione))
  await assertFails(set(ref(a,'ut/reports/a/d'),segnalazione))
  await assertSucceeds(set(ref(a,'ut/reports/a/b'),segnalazione))
  await assertFails(set(ref(a,'ut/reports/a/b'),{...segnalazione,r:'i'}))   // una sola segnalazione per giocatore, senza riscriverla
  await assertFails(get(ref(a,'ut/reports/a/b')))
  await assertFails(get(ref(b,'ut/reports')))
  await assertSucceeds(set(ref(b,'ut/reports/b/a'),{...segnalazione,r:'a'}))
  await assertSucceeds(set(ref(a,'deletionRequests/a'),serverTimestamp()))
  const c = env.authenticatedContext('c').database()
  await assertFails(set(ref(c,'ut/reports/c/a'),segnalazione))
  await assertSucceeds(set(ref(c,'ut/reports/c/b'),segnalazione))
  await assertFails(set(ref(a,'ut/reports/a/c'),segnalazione))   // chi ha chiesto la cancellazione non scrive piu'
})
