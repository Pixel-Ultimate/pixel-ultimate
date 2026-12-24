extends Collaudo
## Parita' P0 di Posta e notizie con la PWA (09b-posta-notizie.js): decisioni aperte, cosa va nella Posta, titoli corti, gruppi, riepilogo e messaggi da leggere.
## Riferimento: tests/riferimenti/carriera_posta.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "carriera"


func test_posta() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_posta")
	var sv: StatoCarriera = StatoCarriera.da_dizionario({"squad": r["rosa"], "team": "", "season": 3, "round": 4, "sr": "A", "alerts": r["alerts"], "offer": r["offer"]})
	var male: Array[String] = []
	var al: Array = sv.d["alerts"]
	if not Riferimenti.conferma(al.map(func(a: Dictionary) -> bool: return Posta.al_open(sv, a)), r, "aperte"):
		male.append("alOpen")
	if not Riferimenti.conferma(al.map(func(a: Dictionary) -> bool: return Posta.al_posta(a)), r, "posta"):
		male.append("alPosta")
	if not Riferimenti.conferma(al.map(func(a: Dictionary) -> bool: return Posta.al_now(sv, a)), r, "now"):
		male.append("alNow")
	var corti: Array = al.map(func(a: Dictionary) -> String: return Posta.al_short(a))
	for i in corti.size():
		if corti[i] != r["corti"][i]:
			male.append("alShort %d: '%s' invece di '%s'" % [i, corti[i], r["corti"][i]])
	var gr: Array = Posta.al_groups(al)
	if not Riferimenti.conferma(gr.map(func(g: Array) -> Array: return g.map(func(a: Dictionary) -> int: return a["id"])), r, "gruppi"):
		male.append("alGroups")
	var titoli: Array = gr.map(func(g: Array) -> String: return Posta.al_group_title(sv, g))
	for i in titoli.size():
		if titoli[i] != r["titoli"][i]:
			male.append("alGroupTitle %d: '%s' invece di '%s'" % [i, titoli[i], r["titoli"][i]])
	if Posta.news_summary(sv) != r["riassunto"] or Posta.posta_unread(sv) != r["unread"]:
		male.append("riepilogo: '%s' / %d" % [Posta.news_summary(sv), Posta.posta_unread(sv)])
	sv.d["alerts"] = []
	if [Posta.news_summary(sv), Posta.posta_unread(sv)] != r["vuota"]:
		male.append("senza avvisi")
	ok("Posta e notizie identiche alla PWA su %d avvisi" % al.size(), male.is_empty(), "; ".join(male.slice(0, 5)))
