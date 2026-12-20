import {applicationDefault, initializeApp, deleteApp} from 'firebase-admin/app'
import {getDatabase} from 'firebase-admin/database'
import {elenco, rimuovi} from './moderazione.mjs'
const projectId = 'ultimate-frisbee-e640e'
const uso = 'Usa: node modera.mjs [--elenco] | --rimuovi <uid> [--applica]'
const args = process.argv.slice(2)
const azione = args[0] ?? '--elenco'
if (!['--elenco', '--rimuovi'].includes(azione)) throw Error(uso)
if (azione === '--rimuovi' && (!args[1] || (args.length === 3 && args[2] !== '--applica') || args.length > 3)) throw Error(uso)
if (azione === '--elenco' && args.length > 1) throw Error(uso)
if (process.env.FIREBASE_AUTH_EMULATOR_HOST || process.env.FIREBASE_DATABASE_EMULATOR_HOST) throw Error('Non mescolare emulatori e produzione')
const app = initializeApp({projectId, credential: applicationDefault(),
  databaseURL: 'https://' + projectId + '-default-rtdb.europe-west1.firebasedatabase.app'})
try {
  const db = getDatabase(app)
  if (azione === '--elenco') {
    const righe = await elenco(db)
    console.log(righe.length ? righe : 'Nessuna segnalazione')
  } else {
    console.log(await rimuovi(db, args[1], args[2] === '--applica'))
  }
} finally { await deleteApp(app) }
