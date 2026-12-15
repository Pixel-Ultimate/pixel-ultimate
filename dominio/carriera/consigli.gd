class_name Consigli
extends RefCounted
## La finestra «Consiglio» e i fumetti di primo accesso: che cosa serve davvero adesso e, se non c'e' niente di urgente, un consiglio di gioco.
## PWA: 50-schermate/09-consigli-fumetti.js (adviceList, adviceText, TIPS, tipOnce) e 21-tutorial.js (TIP_LES).

## I fumetti: uno per schermata, la prima volta che si apre. PWA: TIPS.
const TIPS: Dictionary = {
	"home": "Tocca «Inizia partita» per giocare o «Simula» per lasciare giocare il computer. Nella prima partita trovi i Primi passi. «Questa settimana» ti dice cosa sistemare prima di partire.",
	"roster": "Qui ci sono i tuoi giocatori. Su ogni carta: Overall (quanto è forte), barra verde (condizione) e faccina (umore). Tocca una carta per aprire la scheda. A e D dicono chi gioca in attacco e in difesa: si cambiano con ATT e DIF, o con «Linee consigliate».",
	"market": "Qui compri giocatori; l’elenco cambia ogni 5 giornate. Il potenziale dei giovani è un intervallo: «Osserva» (qualche credito) lo restringe. Ogni acquisto ha uno stipendio a ogni partita.",
	"club": "Gestisci qui conti, strutture e staff. Dai un’occhiata alla cassa prima di investire.",
	"train": "Quando l’allenamento è disponibile, puoi fare una seduta di squadra e fino a tre lavori individuali. Sopra ogni tasto vedi i punti che guadagni e la condizione che costa: alterna lavoro e Recupero. Il Programma automatico può farlo al posto tuo.",
	"event": "Qui trovi la classifica della tua serie e delle altre e i migliori per mete, assist e difese. A fine stagione vedi premi e riepilogo, e da qui parte la stagione nuova.",
}
## La lezione del tutorial aperta da «Scopri di più». PWA: TIP_LES.
## Il fumetto della schermata Partita nell'app: al posto dei Primi passi ci sono i consigli in partita (docs/DIFFERENZE-NOTE.md).
const FUMETTO_CASA_APP: String = "Tocca «Inizia partita» per giocare o «Simula» per affidarti al computer. A Difficile prova a giocare le partite decisive. In «Questa settimana» trovi cosa sistemare prima di partire."
const TIP_LES: Dictionary = {"home": "car-cruscotto", "roster": "car-rosa", "market": "car-mercato", "club": "car-club", "train": "car-allenamenti", "event": "car-classifica"}
const BASE: Array[String] = [
	"In partita, tre azioni atletiche dello stesso tipo accendono la scia arancione.",
	"Tocca un compagno per chiamargli il taglio: lancia dove sta correndo, non dove si trova.",
	"Il timeout (uno a partita) azzera lo stall e fa recuperare energia.",
	"Con più Sparo il lanciatore arriva più lontano: lo vedi dall’arco rosso mentre mira.",
	"Controlla il meteo prima di partire: con vento forte i lanci lunghi sono più difficili.",
	"Un giocatore che resta fuori troppo a lungo diventa scontento: ruota le linee.",
	"Se esaurisci spesso i biglietti, amplia le Tribune.",
	"Il programma automatico degli Allenamenti fa le sedute al posto tuo.",
	"Nel derby si guadagna di più, ma si perde di più.",
]


## PWA: il mercato rinnovato e non ancora guardato (SV.mkSeen!==SV.mkN: due campi mancanti sono uguali).
static func mercato_nuovo(sv: StatoCarriera) -> bool:
	var visto: Variant = sv.d.get("mkSeen")
	var n: Variant = sv.d.get("mkN")
	if visto == null or n == null:
		return visto != null or n != null
	return int(visto) != int(n)


static func _linea_rotta(sv: StatoCarriera) -> bool:
	var lo: Array = sv.d.get("lineO", [])
	var ld: Array = sv.d.get("lineD", [])
	if lo.size() < 7 or ld.size() < 7:
		return true
	for p in sv.squad:
		if Js.vero(p.get("inj")) and (lo.has(p["full"]) or ld.has(p["full"])):
			return true
	return false


## PWA: adviceList(). [testo, urgenza], nell'ordine in cui nascono.
static func lista(sv: StatoCarriera) -> Array:
	var out: Array = []
	var infortunati: Array = sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("inj")) and not Js.vero(p.get("abs")))
	var scarichi: Array = sv.squad.filter(func(p: Dictionary) -> bool: return p.get("cond") != null and float(p["cond"]) < 50.0 and not Js.vero(p.get("inj")))
	if _linea_rotta(sv):
		out.append(["Una linea è incompleta o ha un giocatore indisponibile: sistema le linee in Squadra (o «Linee consigliate»).", 9])
	if sv.cash < 0:
		out.append(["Conti in rosso: mercato fermo e morale in calo; se dura la dirigenza ti esonera. Vendi una riserva o punta sulle partite in casa.", 9])
	if scarichi.size() >= 2:
		out.append(["%d giocatori sono scarichi: un Recupero negli Allenamenti o un Riposo dalla scheda li rimette in forma." % scarichi.size(), 7])
	if AllenamentiCarriera.train_open(sv) and not Js.vero(sv.d.get("tTeam")):
		out.append(["C’è una sessione di allenamento da fare: la squadra cresce solo se la usi (o accendi il Programma automatico).", 6])
	if Tifosi.fans_of(sv) < 35.0:
		out.append(["I tifosi sono pochi (%d%%): le vittorie li riportano allo stadio e le Tribune ammorbidiscono le sconfitte." % int(Js.arrotonda(Tifosi.fans_of(sv))), 5])
	if sv.mor < 45.0:
		out.append(["Il morale è basso: una vittoria, un premio o il Recupero lo alzano; un colloquio aiuta un singolo giocatore.", 5])
	var af: Array = Economia.FAC.keys().filter(func(k: String) -> bool: return sv.fac_lv(k) < Economia.FAC_MAX and sv.cash >= Economia.fac_cost(sv, k) + 30)
	af = Js.ordina_stabile(af, func(a: String, b: String) -> float: return sv.fac_lv(a) - sv.fac_lv(b))
	if not af.is_empty():
		var k: String = af[0]
		out.append(["Hai %d crediti: %s al livello %d costa %d. %s." % [sv.cash, Economia.FAC[k][0], sv.fac_lv(k) + 1, Economia.fac_cost(sv, k), Economia.FAC[k][1]], 4])
	if mercato_nuovo(sv):
		out.append(["Il mercato si è rinnovato: guarda le giovani promesse e chi è alla tua portata.", 3])
	if not infortunati.is_empty():
		var p: Dictionary = infortunati[0]
		out.append(["%s è infortunat%s: %d %s di stop." % [Notizie.pname(p), Notizie.oa(p), int(p["inj"]), "partite" if int(p["inj"]) > 1 else "partita"], 3])
	if sv.d.get("obj") is Dictionary:
		out.append(["Sponsor · %s." % Sponsor.sp_bonus_txt(sv.d["obj"]), 2])
	for t in BASE:
		out.append([t, 0])
	return out


## PWA: adviceText(). Il consiglio di adesso: prima le cose urgenti; a ogni giornata ne esce uno diverso, e `salto` («Un altro») passa al seguente.
static func testo(sv: StatoCarriera, salto: int = 0) -> String:
	var tutti: Array = lista(sv)
	var urgenti: Array = tutti.filter(func(x: Array) -> bool: return x[1] >= 3)
	urgenti = Js.ordina_stabile(urgenti, func(a: Array, b: Array) -> float: return b[1] - a[1])
	var resto: Array = tutti.filter(func(x: Array) -> bool: return x[1] < 3)
	var sponsor: Array = resto.filter(func(x: Array) -> bool: return x[1] == 2)
	var giro: Array = urgenti + sponsor + resto.slice(0, 2) if not urgenti.is_empty() else sponsor + resto
	return str(giro[(sv.round + sv.season + salto) % giro.size()][0])


## PWA: tipOnce(key) (la parte sullo stato). Il fumetto da mostrare adesso, segnato come visto; "" se e' gia' stato visto.
static func prendi_fumetto(sv: StatoCarriera, chiave: String) -> String:
	var visti: Variant = sv.d.get("tips")
	if not TIPS.has(chiave) or sv.team == "" or (visti is Dictionary and Js.vero(visti.get(chiave))):
		return ""
	if not (visti is Dictionary):
		visti = {}
		sv.d["tips"] = visti
	visti[chiave] = 1
	if chiave == "home" and not RegolePwa.solo_pwa:
		return FUMETTO_CASA_APP
	return TIPS[chiave]
