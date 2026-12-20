# Firebase App Distribution

Questo flusso consegna le build Android ai tester. Firebase App Distribution e il Realtime Database usato dal gioco hanno credenziali e permessi distinti.

Una modifica Android verificata su `main` avanza automaticamente `testing` e avvia **Android · build e distribuzione (testing)**. Anche un push o un avvio manuale su `testing` produce l’APK. Se la distribuzione è attiva e configurata, il job Firebase carica lo stesso APK nel gruppo con le note di versione. L'IPA demo ShipThis viene conservata negli artefatti GitHub. [Flussi e configurazione](MOBILE_CI.md)

## Cosa deve fare il proprietario (una volta sola)

1. **Registrare le app** nel progetto Firebase esistente (Impostazioni progetto › Le tue app): un'app Android con il package effettivo. Da lì si legge `FIREBASE_ANDROID_APP_ID` (formato `1:123456789:android:abcdef...`).
2. **App Distribution › Tester e gruppi**: crea un gruppo (per esempio `sviluppatori`) con i tre sviluppatori. L'**alias** del gruppo è `FIREBASE_TESTER_GROUP`.
3. **Accesso da GitHub con Workload Identity Federation** (consigliato: nessuna chiave salvata). Con `gcloud`, sostituendo `PROGETTO_ID` e `NUMERO_PROGETTO`:

   ```bash
   gcloud iam workload-identity-pools create github --project=PROGETTO_ID --location=global --display-name="GitHub"
   gcloud iam workload-identity-pools providers create-oidc repo-github --project=PROGETTO_ID --location=global \
     --workload-identity-pool=github --issuer-uri="https://token.actions.githubusercontent.com" \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
     --attribute-condition="assertion.repository=='Pixel-Ultimate/pixel-ultimate' && assertion.ref=='refs/heads/testing'"
   gcloud iam service-accounts create github-distribuzione --project=PROGETTO_ID
   gcloud projects add-iam-policy-binding PROGETTO_ID \
     --member="serviceAccount:github-distribuzione@PROGETTO_ID.iam.gserviceaccount.com" --role="roles/firebaseappdistro.admin"
   gcloud iam service-accounts add-iam-policy-binding github-distribuzione@PROGETTO_ID.iam.gserviceaccount.com --project=PROGETTO_ID \
     --role="roles/iam.workloadIdentityUser" \
     --member="principalSet://iam.googleapis.com/projects/NUMERO_PROGETTO/locations/global/workloadIdentityPools/github/attribute.repository/Pixel-Ultimate/pixel-ultimate"
   ```

   La condizione limita l'accesso a questo repository e al ramo `testing`. Se riusi un provider esistente, verifica la sua condizione prima di abilitarlo. **Se il provider esisteva già prima del cambio di nome del repository** (da `ultimate-frisbee-game` a `pixel-ultimate`), la sua condizione contiene ancora il nome vecchio e la distribuzione fallisce con «permission denied»: aggiornala con `gcloud iam workload-identity-pools providers update-oidc repo-github --project=PROGETTO_ID --location=global --workload-identity-pool=github --attribute-condition="assertion.repository=='Pixel-Ultimate/pixel-ultimate' && assertion.ref=='refs/heads/testing'"` e correggi anche il `principalSet` dell'account di servizio (ultimo comando sopra). Se `gcloud` rifiuta il nome del ruolo, cerca «Firebase App Distribution Admin» nella console IAM.
4. **Variabili e secret di GitHub** (Settings › Secrets and variables › Actions):

   | Nome | Tipo | Valore |
   |---|---|---|
   | `FIREBASE_PROJECT_ID` | variabile | identificativo del progetto Firebase |
   | `FIREBASE_ANDROID_APP_ID` | variabile | dalle impostazioni dell'app Android (punto 1) |
   | `MOBILE_FIREBASE_ENABLED` | variabile | `true` per autorizzare la distribuzione automatica da `testing` |
   | `FIREBASE_TESTER_GROUP` | variabile | alias del gruppo (punto 2) |
   | `GCP_WORKLOAD_IDENTITY_PROVIDER` | variabile | `projects/NUMERO_PROGETTO/locations/global/workloadIdentityPools/github/providers/repo-github` |
   | `GCP_SERVICE_ACCOUNT` | variabile | `github-distribuzione@PROGETTO_ID.iam.gserviceaccount.com` |
   | `FIREBASE_SERVICE_ACCOUNT_JSON` | secret | **solo se non si usa la federazione**: chiave JSON dell'account di servizio (riserva) |
   | Firma Android di test | secret e variabili | elenco in [MOBILE_CI.md](MOBILE_CI.md) |

Nessun valore di questa tabella entra nel repository.

## Se qualcosa non va

- Il job Firebase riporta i prerequisiti mancanti nel riepilogo. Scarica l'APK dagli artefatti oppure completa la configurazione e rilancia su `testing`.
- `google-github-actions/auth` fallisce: controlla il nome del provider, la condizione sull'attributo (nome esatto del repository) e che l'account di servizio abbia il ruolo `workloadIdentityUser` per il repository.
- Firebase risponde con un errore di permessi: l'account di servizio deve avere il ruolo di amministratore di App Distribution nel progetto.
- Nessun tester riceve l'invito: controlla l'alias del gruppo e che le email dei tester siano nel gruppo.
