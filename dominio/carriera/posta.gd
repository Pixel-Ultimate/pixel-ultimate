class_name Posta
extends RefCounted
## La Posta e le notizie: cosa chiede un'azione e cosa e' solo una notizia. PWA: AL_POSTA, alOpen, alPosta, alNow, alShort, AL_GO, alGroups, AL_PL, alWho, alGroupTitle, AL_SUM, newsSummary, postaUnread
## (30-carriera/09b-posta-notizie.js), AL_URGENT, urgentAlerts (50-schermate/05-avvisi-opzioni-guida-pausa.js). Le parti HTML (pNewsHTML, mkNewsHTML) sono interfaccia. newsSummary non traduce (lgTr): le lingue arrivano con l'interfaccia.

const AL_POSTA: Dictionary = {"inj": 1, "bye": 1, "dir": 1, "tired": 1, "off": 1}
const AL_URGENT: Dictionary = {"inj": 1, "bye": 1, "off": 1, "dir": 1}   # dir: la dirigenza protesta per i conti in rosso
const AL_GO: Dictionary = {"inj": "roster", "ok": "roster", "tired": "roster", "mood": "roster", "up": "roster", "dec": "roster", "ret": "roster", "goal": "roster", "bye": "roster", "staff": "roster", "dir": "club", "club": "club", "ach": "club", "evt": "club", "mkt": "market"}
const AL_PL: Dictionary = {"inj": "infortuni", "ok": "rientri", "up": "in crescita", "dec": "in calo", "mood": "notizie sull’umore", "ret": "notizie sui ritiri", "bye": "addii", "club": "notizie del club", "tired": "avvisi di stanchezza",
	"ach": "traguardi", "evt": "imprevisti", "goal": "notizie sugli obiettivi", "staff": "consigli dello staff", "mkt": "notizie di mercato", "dir": "avvisi della dirigenza"}
const AL_SUM: Dictionary = {"up": ["in crescita", "in crescita"], "dec": ["in calo", "in calo"], "ok": ["rientro", "rientri"], "mood": ["notizia sull’umore", "notizie sull’umore"], "ret": ["notizia sui ritiri", "notizie sui ritiri"],
	"club": ["notizia del club", "notizie del club"], "ach": ["traguardo", "traguardi"], "evt": ["imprevisto", "imprevisti"], "goal": ["notizia sugli obiettivi", "notizie sugli obiettivi"], "staff": ["consiglio dello staff", "consigli dello staff"]}


## PWA: alOpen(a). Una decisione ancora aperta: ha una risposta da dare e la situazione c'e' ancora.
static func al_open(sv: StatoCarriera, a: Dictionary) -> bool:
	if a.get("done"):
		return false
	if a.get("act") == "job" or a.get("act") == "trade":
		return true
	if a.get("act") == "rinnovo":   # solo app: la richiesta di rinnovo resta aperta finche' al giocatore restano 2 stagioni e non si e' ritirato
		var q: int = RosaLinee.by_full(sv, str(a.get("full")))
		return q >= 0 and Contratti.anni(sv.squad[q]) == Contratti.ANNI_RICHIESTA and int(sv.squad[q].get("ret", 0)) != 1
	if a.get("act") == "lite":   # solo app: l'intervento resta aperto finche' il litigio e' in corso, ed e' serio o gravissimo
		var l: Variant = Litigi.attivo(sv)
		return l != null and str(l["a"]) == str(a.get("full")) and Litigi.intervento(sv) != ""
	var i: int = RosaLinee.by_full(sv, str(a["full"])) if a.get("full") else -1
	if i < 0:
		return false
	var p: Dictionary = sv.squad[i]
	var offer: Variant = sv.d.get("offer")
	return (a.get("act") == "stay" and p.get("ret") == 1) or (a.get("act") == "offer" and offer is Dictionary and offer.get("full") == a["full"]) or (a.get("act") == "unhappy" and p.get("mood") == 2)


## PWA: alPosta(a). Nella Posta resta solo cio' che chiede un'azione e le emergenze.
static func al_posta(a: Dictionary) -> bool:
	return Js.vero(a.get("act")) or Js.vero(a.get("imp")) or AL_POSTA.has(a.get("k"))


## PWA: alNow(a). Della giornata in corso.
static func al_now(sv: StatoCarriera, a: Dictionary) -> bool:
	return a.get("s") == sv.season and a.get("r") == sv.round + 1


## PWA: urgentAlerts(). Emergenze e decisioni non ancora lette ne' gia' mostrate: aprono la Posta da sole, una volta.
static func urgenti(sv: StatoCarriera) -> int:
	return sv.d.get("alerts", []).filter(func(a: Dictionary) -> bool: return not Js.vero(a.get("seen")) and not Js.vero(a.get("sh")) and (AL_URGENT.has(a.get("k")) or Js.vero(a.get("act")))).size()


## PWA: alShort(a). Il titolo corto: la frase senza parentesi, fino ai due punti o al primo punto.
## Nelle altre lingue si accorcia la frase gia' tradotta: il dizionario conosce quella intera, non il pezzo che resta. `italiano` da' il titolo com'e' scritto nel codice, per riconoscerlo.
static func al_short(a: Dictionary, italiano: bool = false) -> String:
	var t: String = str(a.get("txt", ""))
	var tradotto: bool = Traduttore.lingua != "it" and not italiano
	if tradotto:
		t = Traduttore.tr_testo(t)
	t = RegEx.create_from_string("[\\s\\x{00A0}]*\\([^)]*\\)").sub(t, "", true)
	t = RegEx.create_from_string("\\s+").sub(t, " ", true).strip_edges()
	if a.get("k") == "mkt":
		t = RegEx.create_from_string("(?<=\\.)\\s[^.]*:$" if tradotto else "\\s*I colpi più grandi:\\s*$").sub(t, "")
		t = RegEx.create_from_string("\\.$").sub(t, "")
	else:
		# in tedesco «3. Platz» non e' la fine della frase
		var m: RegExMatch = RegEx.create_from_string("\\s?:(\\s|$)|\\.$|(?<![0-9])\\.\\s" if tradotto else "[:.](\\s|$)").search(t)
		if m != null and m.get_start() > 0:
			t = t.left(m.get_start())
	if t.length() > 72:
		return RegEx.create_from_string("\\s+\\S*$").sub(t.left(70), "") + "…"
	return t


## PWA: alGroups(L). Gli avvisi dello stesso tipo e della stessa giornata stanno insieme; le decisioni restano una per una.
static func al_groups(lista: Array) -> Array:
	var out: Array = []
	var by: Dictionary = {}
	for a in lista:
		if a.get("act") or (a.get("data") is Dictionary and a["data"].has("faseLite")):
			out.append([a])
			continue
		var key: String = "%s|%s|%s" % [a["k"], a["s"], a["r"]]
		if not by.has(key):
			by[key] = []
			out.append(by[key])
		by[key].append(a)
	return out


static func _who(sv: StatoCarriera, a: Dictionary) -> String:
	var i: int = RosaLinee.by_full(sv, str(a["full"])) if a.get("full") else -1
	return Notizie.pname(sv.squad[i]) if i >= 0 else ""


## PWA: alGroupTitle(g).
static func al_group_title(sv: StatoCarriera, g: Array) -> String:
	if g.size() == 1:
		return al_short(g[0])
	var w: Array = []
	for a in g:
		var n: String = _who(sv, a)
		if n != "" and not w.has(n):
			w.append(n)
	return "%d %s%s" % [g.size(), AL_PL.get(g[0]["k"], "avvisi"), (": " + ", ".join(w.slice(0, 4)) + ("…" if w.size() > 4 else "")) if not w.is_empty() else ""]


## PWA: newsSummary(). Riepilogo delle notizie non lette, per la riga di «Questa settimana».
static func news_summary(sv: StatoCarriera) -> String:
	var c: Dictionary = {}
	for a in sv.d.get("alerts", []):
		if not al_posta(a) and not a.get("seen"):
			c[a["k"]] = int(c.get(a["k"], 0)) + 1
	var chiavi: Array = Js.ordina_stabile(c.keys(), func(x: String, y: String) -> float: return float(c[y] - c[x]))
	var parts: Array = chiavi.map(func(k: String) -> String: return "mercato" if k == "mkt" else "%d %s" % [c[k], (AL_SUM.get(k, ["notizia", "notizie"]))[1 if c[k] > 1 else 0]])
	return (", ".join(parts.slice(0, 3)) + ("…" if parts.size() > 3 else "")) if not parts.is_empty() else ""


## PWA: postaUnread(). Quanti messaggi della Posta non sono letti.
static func posta_unread(sv: StatoCarriera) -> int:
	return sv.d.get("alerts", []).filter(func(a: Dictionary) -> bool: return not a.get("seen") and al_posta(a)).size()
