class_name Sponsor
extends RefCounted
## Gli sponsor della stagione: tre contratti (sicuro, equilibrato, ambizioso) con quota a partita e bonus sull'obiettivo. PWA: SP_NAMES, SP_KIND, spBase, lc1, spBonusTxt, spPayout, spRankTxt, spVariant,
## spOffer, spChoose, spDefault, spTxt (30-carriera/26-economia-partita.js). Il ramo USA e l'imprevisto che apre la scelta (EVT.spons) arrivano con M9 e con gli imprevisti.

const SP_NAMES: Array[String] = ["Cassa Rurale Valli", "Pastificio Moretti", "Energia Verde", "Birrificio del Borgo", "Autotrasporti Riva", "Assicurazioni Ferri", "Tecnomar", "Caffè Aurora", "Officine Bruno", "Gelati Dolcecuore", "Idraulica Neri", "Banca del Lago", "Frutta Fresca Sud", "Studio Legale Conti"]
const SP_KIND: Dictionary = {
	"sic": {"n": "Sicuro", "fix": 1.2, "rw": 0.55, "sh": 2},
	"bal": {"n": "Equilibrato", "fix": 1.0, "rw": 1.0, "sh": 0},
	"amb": {"n": "Ambizioso", "fix": 0.7, "rw": 2.4, "sh": -2},
}

## PWA: SP_KIND[k].d. Cosa significa ogni contratto (il testo della scelta).
const SP_DESCR: Dictionary = {
	"sic": "Più soldi a ogni partita, bonus piccolo per un obiettivo alla portata.",
	"bal": "Soldi a partita nella media, bonus per l’obiettivo che la dirigenza si aspetta.",
	"amb": "Meno soldi a ogni partita, bonus grosso se fai meglio del previsto.",
}


## PWA: spBase(). Quota base a partita: peso economico del campionato e reputazione.
static func sp_base(sv: StatoCarriera, ctx: ContestoCarriera) -> float:
	return EconomiaPartita.eco_k(sv, ctx) * (4.0 + 0.06 * float(int(sv.rep)))


## Quota fissa comune ai tre sponsor nelle serie con ingaggi elevati.
## Si usa il costo delle altre rose già calcolato da eco_k. Più pubblico
## ha il club, meno integrazione serve. Il contratto resta fisso per l'anno.
static func quota_lega(sv: StatoCarriera, ctx: ContestoCarriera) -> int:
	if RegolePwa.solo_pwa or sv.d.get("sr") == null:
		return 0
	EconomiaPartita.eco_k(sv, ctx)
	var costo: float = float(ctx.eco_kc.get("stipendi_rivali", 0.0))
	var quota: float = clampf((costo - 10.0) * 0.56, 0.0, 17.0)
	var fattore: float = clampf((120.0 - Tifosi.fans_of(sv)) / 70.0, 0.35, 1.0)
	return int(Js.arrotonda(quota * fattore))


## PWA: lc1(s). Minuscola solo la prima lettera.
static func lc1(s: String) -> String:
	return s.left(1).to_lower() + s.substr(1)


## PWA: spBonusTxt(o). «bonus 80 crediti per ...».
static func sp_bonus_txt(o: Dictionary) -> String:
	var t: String = "bonus %d crediti per %s" % [o["reward"], lc1(o["txt"])]
	if o.get("titleReward"):
		t += " e %d crediti per il titolo" % o["titleReward"]
	return t


## PWA: spPayout(ok,tit). Quanto paga lo sponsor a fine stagione.
static func sp_payout(sv: StatoCarriera, ok: bool, tit: bool) -> int:
	var o: Variant = sv.d.get("obj")
	var r: int = int(o.get("reward", 0)) if (o is Dictionary and ok) else 0
	var t: int = int(o.get("titleReward", 0)) if (o is Dictionary and tit) else 0
	return r + t


## PWA: spRankTxt(tgt,n).
static func sp_rank_txt(tgt: int, n: int) -> String:
	if tgt <= 1:
		return "Primo posto in classifica"
	if tgt >= n - 1:
		return "Non chiudere ultimi"
	if tgt == n - Campionato.PROMO:
		return "Salvezza (non tra le ultime %d)" % Campionato.PROMO
	return "Prime %d in classifica" % tgt


## PWA: spVariant(k,b). Il contratto scelto cambia l'obiettivo: ogni variante parte da quello che la dirigenza si aspetta.
static func sp_variant(sv: StatoCarriera, ctx: ContestoCarriera, k: String, b: Variant) -> Variant:
	if b == null:
		return null
	if Mondo.is_us(sv):
		return CarrieraUsa.obj_for(sv, k, int(b["exp"]))
	if b.get("rel"):   # subentrato: la dirigenza chiede la salvezza, i contratti si spostano di un paio di posti
		var S: Dictionary = SP_KIND[k]
		var n: int = (sv.d["mem"][sv.sr] as Array).size()
		var tgt: int = clampi(int(b["tgt"]) + int(S["sh"]), 1, maxi(1, n - 1))
		return {"rel": 1, "tgt": tgt, "txt": sp_rank_txt(tgt, n), "exp": b["exp"], "reward": int(Js.arrotonda(float(36 + (n - tgt) * 4) * EconomiaPartita.eco_k(sv, ctx) * float(S["rw"])))}
	if k == "bal":
		return (b as Dictionary).duplicate()
	return Obiettivi.obj_for(sv, ctx, k, int(b["exp"]))


## PWA: spOffer(). A inizio stagione: tre contratti da scegliere (finche' non scegli vale quello equilibrato).
static func sp_offer(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	var b: Variant = sv.d.get("obj")
	var sp: Variant = sv.d.get("sp")
	if not (b is Dictionary) or (sp is Dictionary and sp.get("y") == sv.season and sp.get("off")):
		return
	var base: float = sp_base(sv, ctx)
	var quota: int = quota_lega(sv, ctx)
	var R: Rng = Rng.new(Js.hash_str("%s|spn|%d" % [Js.stringa(sv.d.get("seed")), sv.season]))
	var pool: Array = SP_NAMES.duplicate()
	var off: Array = []
	var us: bool = Mondo.is_us(sv)
	var top: bool = us or ((StagioneLega.tiers(sv)[0]["id"] == sv.d["ln"]["tier"]) if Mondo.is_ln(sv) else sv.sr == "A")   # spTitleDivision (Italia: Serie A; USA: tutta la lega; leghe europee: il livello piu' alto)
	for k in ["sic", "bal", "amb"]:
		var i: int = int(floorf(R.prossimo() * pool.size()))
		var name: String = pool.pop_at(i)
		var S: Dictionary = SP_KIND[k]
		var obj: Dictionary = sp_variant(sv, ctx, k, b)
		if k == "amb" and top and not obj.get("rel"):
			if obj.get("lvl") != 7 and (us or int(obj["tgt"]) > 1 or obj.get("eu")):
				obj["titleReward"] = int(Js.arrotonda(float(obj["reward"]) * 0.35))
				obj["reward"] -= obj["titleReward"]
			if not us and int(obj["tgt"]) == 1:
				obj["title"] = 1
		off.append({"k": k, "name": name, "fix": quota + maxi(2, int(Js.arrotonda(base * float(S["fix"])))), "obj": obj})
	sv.d["sp"] = {"y": sv.season, "off": off, "k": null, "name": "", "fix": off[1]["fix"]}


## PWA: spChoose(i). Sceglie il contratto i; ritorna il testo (vuoto se non c'e').
static func sp_choose(sv: StatoCarriera, i: int) -> String:
	var sp: Variant = sv.d.get("sp")
	if not (sp is Dictionary) or not (sp.get("off") is Array) or i < 0 or i >= sp["off"].size():
		return ""
	var d: Dictionary = sp["off"][i]
	sv.d["sp"] = {"y": sv.season, "off": null, "k": d["k"], "name": d["name"], "fix": d["fix"]}
	sv.d["obj"] = d["obj"]
	var txt: String = "%s · %d crediti a partita, %s." % [d["name"], d["fix"], sp_bonus_txt(d["obj"])]
	Notizie.news(sv, "Sponsor della stagione · " + txt)
	return txt


## PWA: spDefault(). Partenza da subentrato: un contratto equilibrato gia' firmato.
static func sp_default(sv: StatoCarriera, ctx: ContestoCarriera) -> void:
	if not (sv.d.get("obj") is Dictionary):
		return
	var R: Rng = Rng.new(Js.hash_str("%s|spn|%d" % [Js.stringa(sv.d.get("seed")), sv.season]))
	sv.d["sp"] = {"y": sv.season, "off": null, "k": "bal", "name": SP_NAMES[int(floorf(R.prossimo() * SP_NAMES.size()))], "fix": quota_lega(sv, ctx) + maxi(2, int(Js.arrotonda(sp_base(sv, ctx))))}


## PWA: spTxt().
static func sp_txt(sv: StatoCarriera) -> String:
	var sp: Variant = sv.d.get("sp")
	if sp is Dictionary and sp.get("k"):
		return "%s · %s" % [sp["name"], str(SP_KIND[sp["k"]]["n"]).to_lower()]
	return "Da scegliere"
