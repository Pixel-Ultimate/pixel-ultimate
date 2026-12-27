// Prova addons/ciclo_ios/ciclo_ios.cpp con un finto sistema iOS e un finto servizio di Godot che si comporta come quello vero di Godot 4.7.2
// (app_delegate_service.mm, os_apple_embedded.mm): fuoco, disegno, suono, chiusura del motore. Si compila con clang++ o g++, senza un Mac.
// Lanciata da tools/test-strumenti.js:  clang++ -std=c++17 -Itests/nativo/finto_ios tests/nativo/prova_ciclo_ios.cpp && ./a.out
#include <objc/runtime.h>

#include <cstdio>
#include <map>
#include <string>

extern "C" int pthread_main_np(void);

struct objc_method {
	IMP imp;
};

typedef void (*Fn)(id, SEL, id);

static std::map<std::string, objc_method> &metodi() {   // costruita al primo uso: ciclo_ios.cpp si aggancia prima di main()
	static std::map<std::string, objc_method> m;
	return m;
}

// il finto Godot
static bool motore = true, fuoco = true, disegno = true, suono = true, telefonata = false;
static int uso_dopo_chiusura = 0, disegno_in_secondo_piano = 0, pause_date = 0, ricordi = 0;
static long stato_app = 0;   // 0 attiva, 1 inattiva, 2 in secondo piano
static bool principale = true;
static int rimandati = 0;

static bool vivo() {
	if (!motore) {
		uso_dopo_chiusura++;
	}
	return motore;
}
static void perde(id, SEL, id) {
	if (vivo() && fuoco) {
		fuoco = disegno = suono = false;
		pause_date++;
	}
}
static void riprende(id, SEL, id) {
	if (vivo() && !fuoco) {
		fuoco = disegno = true;
		suono = !telefonata;
		if (stato_app == 2) {
			disegno_in_secondo_piano++;
		}
	}
}
static void memoria(id, SEL, id) {
	if (vivo()) {
		ricordi++;
	}
}
static void fine(id, SEL, id) {
	motore = false;
	if (disegno) {
		uso_dopo_chiusura++;   // il disegno e' ancora programmato: al prossimo fotogramma userebbe il motore eliminato
	}
}
static void audio_di_godot(id, SEL, id) {}

static bool registra() {
	const char *perdono[] = { "sceneDidDisconnect:", "sceneWillResignActive:", "sceneDidEnterBackground:", "applicationWillResignActive:", "applicationDidEnterBackground:" };
	const char *riprendono[] = { "sceneDidBecomeActive:", "sceneWillEnterForeground:", "applicationDidBecomeActive:", "applicationWillEnterForeground:" };
	for (const char *n : perdono) {
		metodi()[n].imp = (IMP)perde;
	}
	for (const char *n : riprendono) {
		metodi()[n].imp = (IMP)riprende;
	}
	metodi()["applicationDidReceiveMemoryWarning:"].imp = (IMP)memoria;
	metodi()["applicationWillTerminate:"].imp = (IMP)fine;
	metodi()["onAudioInterruption:"].imp = (IMP)audio_di_godot;
	return true;
}

static const id SERVIZIO = (id)0x10, APP = (id)0x20, CLASSE_SERVIZIO = (id)0x30, CLASSE_APP = (id)0x40;

extern "C" {
id objc_getClass(const char *nome) {
	static bool pronti = registra();
	(void)pronti;
	return std::string(nome) == "GDTAppDelegateService" ? CLASSE_SERVIZIO : (std::string(nome) == "UIApplication" ? CLASSE_APP : nullptr);
}
SEL sel_registerName(const char *nome) {
	static std::map<std::string, std::string *> noti;
	std::string *&s = noti[nome];
	if (s == nullptr) {
		s = new std::string(nome);
	}
	return (SEL)s;
}
BOOL sel_isEqual(SEL a, SEL b) {
	return a == b;
}
Method class_getInstanceMethod(Class, SEL nome) {
	auto i = metodi().find(*(std::string *)nome);
	return i == metodi().end() ? nullptr : &i->second;
}
IMP method_setImplementation(Method m, IMP nuovo) {
	IMP prima = m->imp;
	m->imp = nuovo;
	return prima;
}
int pthread_main_np(void) {
	return principale;
}
// ciclo_ios.cpp chiama objc_msgSend con la firma di ogni metodo, come vuole Apple: qui tutte le chiamate finiscono in questa funzione (stessi registri)
long smista(id chi, SEL nome, id a) __asm__("objc_msgSend");
long smista(id chi, SEL nome, id a) {
	const std::string &n = *(std::string *)nome;
	if (n == "sharedApplication") {
		return (long)APP;
	}
	if (n == "applicationState") {
		return stato_app;
	}
	if (n == "performSelectorOnMainThread:withObject:waitUntilDone:") {
		rimandati++;
		return 0;
	}
	((Fn)metodi().at(n).imp)(chi, nome, a);
	return 0;
}
}
#include "../../addons/ciclo_ios/ciclo_ios.cpp"

static int totale = 0, sbagliati = 0;
static void ok(const char *nome, bool vero) {
	totale++;
	sbagliati += vero ? 0 : 1;
	printf("  [%s] %s\n", vero ? "OK" : "NO", nome);
}
static void avvisa(const char *nome) {
	smista(SERVIZIO, sel_registerName(nome), nullptr);
}
static void in_primo_piano() {
	stato_app = 1;
	avvisa("sceneWillEnterForeground:");
	stato_app = 0;
	avvisa("sceneDidBecomeActive:");
}

int main() {
	// tendina delle notifiche o Centro di controllo
	stato_app = 1;
	avvisa("sceneWillResignActive:");
	ok("la tendina ferma il gioco", !fuoco && !disegno && pause_date == 1);
	stato_app = 0;
	avvisa("sceneDidBecomeActive:");
	ok("chiusa la tendina il gioco riparte", fuoco && disegno && suono);

	// telefonata con l'app in primo piano: la fine non arriva
	telefonata = true;
	avvisa("onAudioInterruption:");
	ok("una telefonata mette in pausa ma lo schermo resta vivo", pause_date == 2 && fuoco && disegno && !suono);
	telefonata = false;
	avvisa("onAudioInterruption:");
	ok("alla fine della telefonata il suono torna", disegno && suono);

	// l'interruzione arriva (o finisce) mentre l'app non e' in primo piano
	stato_app = 1;
	avvisa("sceneWillResignActive:");
	stato_app = 2;
	avvisa("sceneDidEnterBackground:");
	avvisa("onAudioInterruption:");
	ok("in secondo piano non si riprende a disegnare", !disegno && disegno_in_secondo_piano == 0);
	in_primo_piano();
	ok("al ritorno il gioco riparte", fuoco && disegno && suono);

	principale = false;
	avvisa("onAudioInterruption:");
	principale = true;
	ok("da un altro thread si rimanda al principale", rimandati == 1 && fuoco);
	avvisa("applicationDidReceiveMemoryWarning:");
	ok("l'avviso di memoria arriva a Godot", ricordi == 1);

	// chiusura, con gli avvisi che iOS puo' mandare dopo
	int prima = pause_date;
	avvisa("applicationWillTerminate:");
	ok("prima di chiudere il gioco riceve la pausa (e salva)", pause_date == prima + 1 && !motore);
	for (const char *n : { "sceneDidDisconnect:", "sceneDidBecomeActive:", "sceneDidEnterBackground:", "applicationDidReceiveMemoryWarning:", "onAudioInterruption:", "applicationWillTerminate:" }) {
		avvisa(n);
	}
	ok("dopo la chiusura nessuno usa piu' il motore", uso_dopo_chiusura == 0);
	printf("\n%d controlli superati su %d\n", totale - sbagliati, totale);
	return sbagliati ? 1 : 0;
}
