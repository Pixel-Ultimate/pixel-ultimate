extends Collaudo
## Parita' P0 dei ritratti con la PWA (30-carriera/10c-avatar-retro.js): le chiavi dei nomi (accenti, ordine, maiuscole), l'indice dello sprite dei giocatori veri, la maglia di ogni squadra, i tratti del volto
## (avLook, con le estrazioni casuali nello stesso ordine) e la griglia 32x32 pixel per pixel di 150 persone diverse (uomini e donne, ogni acconciatura, barba, fascia, berretto, occhiali).
## Riferimento: tests/riferimenti/carriera_ritratti.json (tools/parita/genera-carriera.js --solo=ritratti).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_ritratti() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ritratti")
	var chiavi: Array = []
	for s in ["Élodie  Dupont", "Müller, Jörg", "ß ß", "  ", "Zoë-Øster", "Ça va?", null, null, 12]:
		chiavi.append([str(s) if s != null else "null", Ritratti.chiave(s)])
	# i primi sette hanno il testo uguale; i due null del JS sono «null» e «undefined» ma la chiave e' vuota in entrambi
	var ref_chiavi: Array = (r["chiavi"] as Array).duplicate(true)
	for i in chiavi.size():
		chiavi[i][0] = ref_chiavi[i][0]
	var d: String = Riferimenti.prima_differenza(chiavi, ref_chiavi)
	ok("chiavi dei nomi: senza accenti, minuscole, solo lettere e cifre", d == "", d)
	var veri: Array = []
	for v in r["veri"]:
		veri.append({"q": v["q"], "idx": Ritratti.trova(v["q"])})
	d = Riferimenti.differenza(veri, r, "veri")
	ok("sprite dei giocatori veri: per nome, in altro ordine, con maiuscole e spazi; i generati e le donne no (60 ricerche)", d == "", d)
	var club: Array = []
	for c in r["club"]:
		club.append([c[0], Ritratti.maglia(str(c[0]))])
	d = Riferimenti.differenza(club, r, "club")
	ok("maglia di ogni squadra (vera o scelta dal nome)", d == "", d)
	var male: Array[String] = []
	var n: int = 0
	for c in r["casi"]:
		var p: Dictionary = c["p"]
		var L: Dictionary = Ritratti.look(p)
		var dl: String = Riferimenti.differenza(L, c, "look")
		if dl != "":
			male.append("%s: tratti %s" % [p["full"], dl])
			continue
		var g: Array = Ritratti.griglia(L)
		var pal: Array = c["pal"]
		var rows: Array = c["rows"]
		for y in 32:
			for x in 32:
				var col: String = pal[String(rows[y])[x].to_int() if String(rows[y])[x].is_valid_int() else "0123456789abcdefghijklmnopqrstuvwxyz".find(String(rows[y])[x])]
				if g[y][x] != col:
					male.append("%s: pixel %d,%d e' %s invece di %s" % [p["full"], x, y, g[y][x], col])
					break
			if not male.is_empty() and male.back().begins_with(str(p["full"])):
				break
		n += 1
	ok("volto 32x32 identico alla PWA, pixel per pixel, in %d persone" % n, male.is_empty(), "; ".join(male.slice(0, 4)))
	# le texture: lo sprite a mano e' un riquadro del foglio, il volto disegnato un'immagine 32x32
	var vero: Dictionary = {"full": ""}
	var nomi: Array = Dati.ritratti()["names"]
	var pn: PackedStringArray = (nomi[7] as String).split("|")
	vero["full"] = pn[0] + " " + pn[1]
	var tex: Texture2D = Ritratti.texture(vero)
	ok("un giocatore vero e' un riquadro 32x32 del foglio", tex is AtlasTexture and (tex as AtlasTexture).region.size == Vector2(32, 32) and (tex as AtlasTexture).region.position == Vector2(7 * 32 % (48 * 32), 0.0), str(tex))
	var gen: Texture2D = Ritratti.texture({"full": "Mario Inventato", "gen": true, "look": Aspetto.DEF_LOOK})
	ok("un generato e' un'immagine 32x32 disegnata", gen.get_width() == 32 and gen.get_height() == 32)
	ok("la stessa persona da' la stessa immagine", Ritratti.texture({"full": "Mario Inventato", "gen": true, "look": Aspetto.DEF_LOOK}) == gen)
