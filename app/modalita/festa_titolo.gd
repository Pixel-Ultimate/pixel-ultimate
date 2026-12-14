class_name FestaTitolo
extends RefCounted
## Prepara la festa del titolo dalla carriera: chi alza la coppa, chi sta dietro, divisa, bandiera, scritte. PWA: openCupScene (50-schermate/32-alza-coppa.js).


## La divisa di sempre del club (PWA: matchLook), o la Oro Nero di chi la indossa.
static func _divisa(team: String) -> Dictionary:
	var kits: Array = Dati.tabella("grafica")["kits"]
	var kit: Dictionary = Stadio.KIT_RESET.duplicate()
	var premio: Dictionary = PremiApp.divisa_campo()
	kit.merge(premio if not premio.is_empty() else kits[0][Js.hash_str("kit|" + team) % (kits[0] as Array).size()], true)
	return kit


static func _aspetto(p: Dictionary) -> Dictionary:
	var look: Variant = p.get("look")
	var out: Dictionary = DisegnoOmini.DEF_LOOK.duplicate()
	if look is Dictionary:
		out.merge(look, true)
	return out


static func _terra(kind: String, team: String) -> String:
	if kind == "us":
		return "US"
	if kind == "eu":
		return "EU"
	var land: String = Mondo.club_lega(team)
	if land == "IW" or land == "IM":
		return "IT"
	if land == "UM":
		return "US"
	var def: Dictionary = Dati.leghe()["def"]
	return land.left(2) if (def.has(land) and FormatiLeghe.donne(land)) else land


## `titolo`: {text, kind, europe?} di PartitaCarriera.career_title_after. Ritorna i dati di ScenaCoppa (piu' `titolo`).
static func prepara(sv: StatoCarriera, titolo: Dictionary) -> Dictionary:
	var kind: String = str(titolo.get("kind", ""))
	if not SquadraCoppa.FESTE.has(kind):
		kind = "eu" if Js.vero(titolo.get("europe")) else "camp"
	var festa: Dictionary = SquadraCoppa.FESTE[kind]
	var per_forza: Callable = func(a: int, b: int) -> float: return Overall.ovr(sv.squad[b]) - Overall.ovr(sv.squad[a])
	var titolari: Array = Js.ordina_stabile(RosaLinee.match_line(sv, "lineO"), per_forza)
	var gruppo: Array = []
	for i in titolari + Js.ordina_stabile(range(sv.squad.size()), per_forza):
		if not gruppo.has(i):
			gruppo.append(i)
	var resto: Array = gruppo.slice(1)
	var portatori: Array = resto.slice(0, 2) if festa["lift"] else []
	var posti: Array = festa["slots"]
	var dietro: Array = resto.slice(portatori.size(), portatori.size() + posti.size())
	var compagni: Array = []
	for i in dietro.size():
		compagni.append({"look": _aspetto(sv.squad[dietro[i]]), "x": int(posti[i][0]), "row": int(posti[i][1])})
	var sp: Variant = sv.d.get("sp")
	return {"kind": kind, "titolo": str(titolo["text"]), "ev": str(titolo["text"]), "team": sv.team, "fem": Mondo.donne_ora(sv), "kit": _divisa(sv.team),
		"cap": _aspetto(sv.squad[gruppo[0]]) if not gruppo.is_empty() else null, "lifters": portatori.map(func(i: int) -> Dictionary: return _aspetto(sv.squad[i])), "mates": compagni,
		"spon": str(sp.get("name", "")) if sp is Dictionary else "", "land": _terra(kind, sv.team)}
