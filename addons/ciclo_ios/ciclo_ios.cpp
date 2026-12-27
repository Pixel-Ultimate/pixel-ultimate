// Ciclo di vita dell'app su iOS (Pixel Ultimate). Corregge due comportamenti di Godot 4.7 (drivers/apple_embedded/app_delegate_service.mm) che il gioco non puo'
// evitare da GDScript, perche' quando succedono GDScript non gira piu':
//
// 1. Interruzione audio (telefonata, sveglia, Siri). All'inizio Godot ferma il disegno e lo riavvia solo quando iOS annuncia la fine. Ma la fine puo' non
//    arrivare mai (Apple non la garantisce) e, se l'app e' rimasta in primo piano, lo schermo resta congelato finche' non si esce e si rientra. Se invece la
//    fine arriva con l'app in secondo piano, Godot riprende a disegnare dove iOS non lo permette e il sistema puo' chiudere l'app.
//    Qui, con l'app attiva, si fa un giro completo «perdi il fuoco, riprendilo»: la partita va in pausa come prima, ma il gioco resta vivo e il suono riparte.
//    Con l'app non attiva non si fa niente: ci pensa gia' il normale ritorno in primo piano.
// 2. Chiusura. applicationWillTerminate elimina il motore, ma iOS puo' mandare ancora avvisi (scena scollegata, fuoco, memoria) e il disegno e' ancora
//    programmato: Godot userebbe un motore che non c'e' piu'. Qui prima si ferma il disegno, poi si chiude, e gli avvisi successivi si ignorano.
//
// Si usano solo funzioni pubbliche di Apple. Se una versione futura di Godot cambiasse i nomi, non si aggancia nulla e l'app si comporta come senza questo file.
// La prova (con un finto sistema iOS) e' tests/nativo/prova_ciclo_ios.cpp, lanciata da tools/test-strumenti.js.

#include <objc/message.h>
#include <objc/runtime.h>
#include <pthread.h>

namespace ciclo_ios {

typedef void (*Metodo)(id, SEL, id);

const char *const AVVISI[] = {
	"sceneDidDisconnect:", "sceneWillResignActive:", "sceneDidBecomeActive:", "sceneDidEnterBackground:", "sceneWillEnterForeground:",
	"applicationWillResignActive:", "applicationDidBecomeActive:", "applicationDidEnterBackground:", "applicationWillEnterForeground:",
	"applicationDidReceiveMemoryWarning:"
};
const int QUANTI = sizeof(AVVISI) / sizeof(AVVISI[0]);

SEL nomi[QUANTI];
Metodo originali[QUANTI];
Metodo termina_originale = nullptr;
bool chiusa = false;

id applicazione() {
	return ((id(*)(id, SEL))objc_msgSend)((id)objc_getClass("UIApplication"), sel_registerName("sharedApplication"));
}

void manda(id servizio, const char *messaggio) {
	((void (*)(id, SEL, id))objc_msgSend)(servizio, sel_registerName(messaggio), applicazione());
}

// Un avviso del sistema: passa a Godot solo finche' il motore esiste.
void avviso(id servizio, SEL nome, id oggetto) {
	if (chiusa) {
		return;
	}
	for (int i = 0; i < QUANTI; i++) {
		if (sel_isEqual(nomi[i], nome) && originali[i] != nullptr) {
			originali[i](servizio, nome, oggetto);
			return;
		}
	}
}

void interruzione(id servizio, SEL nome, id notifica) {
	if (!pthread_main_np()) {   // il motore si tocca solo dal thread principale
		((void (*)(id, SEL, SEL, id, BOOL))objc_msgSend)(servizio, sel_registerName("performSelectorOnMainThread:withObject:waitUntilDone:"), nome, notifica, NO);
		return;
	}
	const long ATTIVA = 0;   // UIApplicationStateActive
	if (chiusa || ((long (*)(id, SEL))objc_msgSend)(applicazione(), sel_registerName("applicationState")) != ATTIVA) {
		return;
	}
	manda(servizio, "applicationWillResignActive:");
	manda(servizio, "applicationDidBecomeActive:");
}

void termina(id servizio, SEL nome, id app) {
	if (chiusa) {
		return;
	}
	manda(servizio, "applicationWillResignActive:");   // salva la partita e ferma disegno e suono finche' il motore c'e'
	chiusa = true;
	termina_originale(servizio, nome, app);
}

Metodo sostituisci(Class classe, SEL nome, Metodo nuovo) {
	Method m = class_getInstanceMethod(classe, nome);
	return m == nullptr ? nullptr : (Metodo)method_setImplementation(m, (IMP)nuovo);
}

__attribute__((constructor)) void aggancia() {
	Class classe = (Class)objc_getClass("GDTAppDelegateService");
	if (classe == nullptr || class_getInstanceMethod(classe, sel_registerName("applicationWillTerminate:")) == nullptr) {
		return;
	}
	for (int i = 0; i < QUANTI; i++) {
		nomi[i] = sel_registerName(AVVISI[i]);
		originali[i] = sostituisci(classe, nomi[i], avviso);
	}
	termina_originale = sostituisci(classe, sel_registerName("applicationWillTerminate:"), termina);
	sostituisci(classe, sel_registerName("onAudioInterruption:"), interruzione);
}

} // namespace ciclo_ios
