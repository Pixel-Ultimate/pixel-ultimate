import {applicationDefault, initializeApp, deleteApp} from 'firebase-admin/app'
import {getAuth} from 'firebase-admin/auth'
import {getDatabase} from 'firebase-admin/database'
import {processa} from './worker.mjs'
const projectId = 'ultimate-frisbee-e640e'
const args = process.argv.slice(2)
if (args.length && (args.length !== 1 || args[0] !== '--applica')) throw Error('Usa node processa.mjs [--applica]')
if (process.env.FIREBASE_AUTH_EMULATOR_HOST || process.env.FIREBASE_DATABASE_EMULATOR_HOST) throw Error('Non mescolare emulatori e produzione')
const app = initializeApp({projectId,credential:applicationDefault(),
  databaseURL:'https://'+projectId+'-default-rtdb.europe-west1.firebasedatabase.app'})
try {
  const r = await processa(getDatabase(app),getAuth(app),args.length === 1)
  console.log(args.length ? 'Elaborazione' : 'Sola verifica', r)
  if (r.errori || r.scartate) process.exitCode = 1
} finally { await deleteApp(app) }
