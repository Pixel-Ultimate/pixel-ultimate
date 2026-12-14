class_name TestataRosa
extends RefCounted
## I pezzi sopra la rosa (PWA: renderRoster, lineSum, .rtop e .rmsg): quanti sono in rosa, lo stato delle due linee, l'avviso e le informazioni dietro la «i».

const INFO: Array[String] = [   # PWA: ROST_INFO (24-guscio-carriera.js)
	"<b>OVR</b>: il valore nel ruolo migliore. <b>POT</b>: il potenziale, un intervallo che si stringe osservando il giocatore o tenendolo in rosa. <b>Cond</b>: la condizione fisica; chi è scarico rende meno e si infortuna più facilmente.",
	"<b>ATT</b> e <b>DIF</b>: le due linee (attacco: ricevi il pull; difesa: lo tiri). Chi sta in entrambe non riposa mai: rende 7 punti in meno e si stanca il doppio.",
	"Tocca un giocatore per aprire la scheda.",
]
## Le voci di «Ordina per» (PWA: R_SORT).
const ORDINI: Array = [["ovr", "Overall"], ["pot", "Potenziale"], ["age", "Età"], ["cond", "Condizione"], ["wage", "Stipendio"], ["ssn", "Rendimento"]]


## L'ordine della rosa: gli indici in `sv.squad`. PWA: R_SORT, a parita' l'Overall e poi il nome.
static func ordinati(sv: StatoCarriera, ordine: String) -> Array:
	var indici: Array = range(sv.squad.size())
	var valori: Array = []
	var overall: PackedFloat64Array = PackedFloat64Array()
	for p: Dictionary in sv.squad:
		var valore: Variant = 0
		match ordine:
			"pot":
				var pot: Array = Progressione.pot_range(p)
				valore = -float(pot[0] + pot[1])
			"age":
				valore = float(p["age"])
			"cond":
				valore = float(p.get("cond", 100))
			"wage":
				valore = -Economia.wage_of(p)
			"ssn":
				valore = -Statistiche.season_score(p.get("car"))
		valori.append(valore)
		overall.append(Overall.ovr_x(p))
	return Js.ordina_stabile(indici, func(a: int, b: int) -> float:
		var d: float = float(valori[a] - valori[b])
		if d == 0.0:
			d = overall[b] - overall[a]
		return d if d != 0.0 else float(str(sv.squad[a]["name"]).naturalnocasecmp_to(str(sv.squad[b]["name"]))))


## PWA: lineSum(k,lab). Il riquadro di una linea: quanti, la forza media e che cosa non va.
static func linea(sv: StatoCarriera, chiave: String, nome: String) -> PanelContainer:
	var dentro: Array = sv.squad.filter(func(p: Dictionary) -> bool: return (sv.d[chiave] as Array).has(p["full"]))
	var n: int = dentro.size()
	var somma: float = 0.0
	for p in dentro:
		somma += Overall.ovr(p)
	var fermi: int = dentro.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) != 0).size()
	var stanchi: int = dentro.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) == 0 and float(p.get("cond", 100)) < 50.0).size()
	var doppi: int = dentro.filter(func(p: Dictionary) -> bool: return (sv.d["lineO"] as Array).has(p["full"]) and (sv.d["lineD"] as Array).has(p["full"])).size()
	var avvisi: Array[String] = []
	if n < 7:
		avvisi.append("mancano %d" % (7 - n))
	if fermi > 0:
		avvisi.append("%d indisponibil%s" % [fermi, "i" if fermi > 1 else "e"])
	if stanchi > 0:
		avvisi.append("%d stanc%s" % [stanchi, "hi" if stanchi > 1 else "o"])
	var colore: Color = TemaPixel.BAD if n != 7 or fermi > 0 else (RiquadriCasa.ARANCIO if not avvisi.is_empty() or doppi > 0 else TemaPixel.GOOD)
	var p_linea: PanelContainer = PanelContainer.new()
	p_linea.name = "riassunto_%s" % chiave
	p_linea.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, colore, 1, Vector2(8, 2)))
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	p_linea.add_child(r)
	var spia: ColorRect = ColorRect.new()
	spia.color = colore
	spia.custom_minimum_size = Vector2(8, 8)
	spia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(spia)
	# scritte separate, come i nodi di testo del web: cosi' si traducono una per una
	var pezzi: Array[String] = [nome, "%d/7" % n]
	if n > 0:
		pezzi.append_array(["· forza", str(int(Js.arrotonda(somma / n)))])
	for pezzo in pezzi:
		r.add_child(_scritta(pezzo, 16, TemaPixel.INTESTAZIONE if pezzo == nome else TemaPixel.INK))
	if not avvisi.is_empty():
		r.add_child(_scritta(" · ".join(avvisi), 14, Color("#ff9a8a") if colore == TemaPixel.BAD else RiquadriCasa.ARANCIO))
	return p_linea


static func avviso_eccesso(sv: StatoCarriera) -> String:
	if (sv.d["lineO"] as Array).size() > 7 or (sv.d["lineD"] as Array).size() > 7:
		return "Una linea ha più di 7 giocatori. In partita partono i primi 7 selezionati."
	return ""


## L'avviso sotto la testata (vuoto se le linee vanno bene). PWA: warn in renderRoster.
static func avviso(sv: StatoCarriera) -> String:
	var attacco: Array = sv.d["lineO"]
	var difesa: Array = sv.d["lineD"]
	if attacco.size() < 7 or difesa.size() < 7:
		return "Una linea ha meno di 7 giocatori: alla partita verrà completata con i migliori disponibili."
	if sv.squad.any(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) != 0 and (attacco.has(p["full"]) or difesa.has(p["full"]))):
		return "Un giocatore in linea è indisponibile: al suo posto gioca il migliore disponibile dello stesso ruolo."
	var doppi: int = attacco.filter(func(n: Variant) -> bool: return difesa.has(n)).size()
	if doppi == 0:
		return ""
	return "%s in entrambe le linee: −%d in partita e fatica doppia." % ["1 giocatore" if doppi == 1 else "%d giocatori" % doppi, int(RoseSim.DBL_PEN)]


## La riga arancione con il filo a sinistra (.rmsg).
static func riga_avviso(testo: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.name = "avviso"
	var s: StyleBoxFlat = TemaPixel.riquadro(Color(0, 0, 0, 0), TemaPixel.AVVISO, 0, Vector2(8, 0))
	s.border_width_left = 4
	p.add_theme_stylebox_override("panel", s)
	var l: Label = TemaPixel.etichetta(testo, 17, TemaPixel.AVVISO)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p


## PWA: askConfirm delle linee consigliate: chi entra e chi esce, per linea.
static func cambi(sv: StatoCarriera, nuove: Dictionary) -> Array:
	var out: Array = []
	var nomi: Callable = func(lista: Array) -> String:
		var etichette: Array = lista.map(func(n: Variant) -> String:
			var trovati: Array = sv.squad.filter(func(p: Dictionary) -> bool: return p["full"] == n)
			return str(trovati[0].get("label", trovati[0]["name"])) if not trovati.is_empty() else str(n))
		return ", ".join(etichette) if not etichette.is_empty() else "nessuno"
	for k in [["lineO", "Attacco"], ["lineD", "Difesa"]]:
		var prima: Array = sv.d.get(k[0], [])
		var dopo: Array = nuove[k[0]]
		out.append(_scritta(k[1], 19, TemaPixel.INTESTAZIONE))
		for pezzo in [["Entrano: ", dopo.filter(func(n: Variant) -> bool: return not prima.has(n))], ["Escono: ", prima.filter(func(n: Variant) -> bool: return not dopo.has(n))]]:
			var l: Label = _scritta(pezzo[0] + str(nomi.call(pezzo[1])), 16, TemaPixel.INK)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			out.append(l)
	return out


static func _scritta(testo: String, dimensione: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l
