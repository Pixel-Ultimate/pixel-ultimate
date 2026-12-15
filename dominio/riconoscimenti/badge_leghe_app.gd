class_name BadgeLegheApp
extends RefCounted
## Solo app: i badge dei campionati che la PWA non aveva nei Riconoscimenti (Mixed e Women europei). Prima chi vinceva uno di questi campionati
## non riceveva nulla (`Riconoscimenti.dai` ignora le chiavi sconosciute). Niente grafica nuova: stesse forme e stessa bandiera del campionato
## «cugino» (Women = gemma, come Italia Women; Mixed = coppa o scudo con la M), con la lettera incisa a distinguerli.
## Con `RegolePwa.solo_pwa` non si vedono (i test di parita' confrontano l'elenco della PWA). I testi vanno anche in dati/lingue/app.json.

const LEGHE: Array = [
	{"k": "IM", "name": "Italia Mixed", "rb": ["v", "w", "x"], "hang": "bar", "dopo": "IW", "comps": [
		{"k": "IM.A", "name": "Italia Mixed · Serie A", "short": "Serie A", "txt": "Vinci lo scudetto Mixed in Serie A", "sh": "crown", "ch": "MA"},
		{"k": "IM.B", "name": "Italia Mixed · Serie B", "short": "Serie B", "txt": "Vinci la Serie B Mixed", "sh": "shield", "ch": "MB"}]},
	{"k": "BEW", "name": "Belgio Women", "rb": ["k", "y", "x"], "hang": "bar", "dopo": "BE", "comps": [
		{"k": "BEW.N1", "name": "Belgio Women · N1", "short": "N1", "txt": "Vinci il campionato belga Women (N1)", "sh": "gemCrown", "ch": "1"}]},
	{"k": "FRW", "name": "Francia Women", "rb": ["b", "w", "x"], "dopo": "FR", "comps": [
		{"k": "FRW.N1", "name": "Francia Women · N1", "short": "N1", "txt": "Vinci il campionato francese Women (N1)", "sh": "gemCrown", "ch": "1"}]},
	{"k": "DEW", "name": "Germania Women", "rb": ["k", "x", "y"], "hang": "hbar", "dopo": "DE", "comps": [
		{"k": "DEW.N1", "name": "Germania Women · 1. Liga", "short": "1. Liga", "txt": "Vinci la 1. Liga tedesca Women", "sh": "gemCrown", "ch": "1"}]},
	{"k": "UKW", "name": "Regno Unito Women", "rb": ["n", "w", "x"], "hang": "uj", "dopo": "UK", "comps": [
		{"k": "UKW.N1", "name": "Regno Unito Women · Nationals", "short": "Nationals", "txt": "Vinci i Nationals britannici Women", "sh": "gemCrown", "ch": "N"}]},
	{"k": "UM", "name": "USA Mixed", "rb": ["x", "w", "n"], "hang": "us", "dopo": "UW", "comps": [
		{"k": "UM", "name": "USA Mixed · Nationals", "short": "Nationals", "txt": "Vinci i Nationals USA Mixed", "sh": "star", "ch": "M"}]},
]


## L'elenco dei campionati della PWA con i nuovi messi subito dopo il campionato indicato in «dopo» (il Mixed accanto alle Women, le Women accanto agli Open).
static func con_nuovi(base: Array) -> Array:
	var out: Array = []
	for l: Dictionary in base:
		out.append(l)
		for n: Dictionary in LEGHE:
			if n["dopo"] == l["k"]:
				out.append(n)
	return out


## I badge nuovi come voci piatte di RIC_COMP: la stessa voce con in piu' `lg`, il campionato a cui appartengono.
static func competizioni() -> Array:
	var out: Array = []
	for l: Dictionary in LEGHE:
		for c: Dictionary in l["comps"]:
			var v: Dictionary = c.duplicate()
			v["lg"] = l["k"]
			out.append(v)
	return out
