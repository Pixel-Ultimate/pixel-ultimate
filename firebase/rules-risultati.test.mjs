import {test} from 'node:test'
import {readFileSync} from 'node:fs'
import {initializeTestEnvironment,assertFails,assertSucceeds} from '@firebase/rules-unit-testing'
import {ref,set,update,serverTimestamp} from 'firebase/database'

// Risultati e punteggi condivisi: ogni scrittura deve essere coerente con la precedente (un colpo solo non puo' regalare vittorie o partite).
// Solo emulatore e profili di prova (progetto «demo-»): nessun servizio vero.
for (const radice of ['ut','uh']) {
  test(`classifica ${radice}: vittorie e sconfitte seguono le partite giocate`, async t => {
    const env = await initializeTestEnvironment({projectId:'demo-pixel-ultimate',database:{
      host:'127.0.0.1',port:9000,rules:readFileSync(new URL('./database.rules.json',import.meta.url),'utf8')}})
    t.after(() => env.cleanup())
    await env.clearDatabase()
    const a = env.authenticatedContext('a').database()
    const profilo = ref(a,`${radice}/players/a`)
    const nuovo = {n:'Prova',p:1000,g:0,w:0,l:0,pw:52,u:serverTimestamp()}

    await assertFails(set(profilo,{...nuovo,w:5}))                       // un profilo nuovo parte da zero vittorie
    await assertFails(set(profilo,{...nuovo,l:1}))                       // e da zero sconfitte
    await assertSucceeds(set(profilo,nuovo))

    await assertSucceeds(update(profilo,{p:1010,g:1,w:1,u:serverTimestamp()}))        // una partita vinta
    await assertSucceeds(update(profilo,{p:1000,g:2,l:1,u:serverTimestamp()}))        // una persa
    await assertFails(update(profilo,{p:1010,g:3,w:3,u:serverTimestamp()}))           // due vittorie in piu' con una sola partita
    await assertFails(update(profilo,{p:1010,g:3,w:2,l:2,u:serverTimestamp()}))       // una vittoria e una sconfitta in piu' con una sola partita
    await assertFails(update(profilo,{w:1000,u:serverTimestamp()}))                   // vittorie regalate senza giocare
    await assertFails(update(profilo,{p:1010,g:3,w:0,u:serverTimestamp()}))           // le vittorie non scendono
    await assertFails(update(profilo,{p:1010,g:3,l:0,w:2,u:serverTimestamp()}))       // le sconfitte non si cancellano
    await assertSucceeds(update(profilo,{p:1010,g:3,w:2,u:serverTimestamp()}))        // e una vittoria vera passa ancora
  })
}
