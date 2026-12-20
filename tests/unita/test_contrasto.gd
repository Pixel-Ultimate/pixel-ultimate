extends Collaudo
## Il contrasto dei colori del testo sui fondi del gioco (WCAG, calcolato qui): il testo normale deve arrivare a 4,5:1 sui pannelli. Il rosso degli errori ha una versione per le scritte (BAD_TESTO) perche' BAD, che resta per barre e punti, non ci arriva.


func area() -> String:
	return "app"


## Luminanza relativa e rapporto di contrasto WCAG 2.
static func _lum(c: Color) -> float:
	var f: Callable = func(x: float) -> float: return x / 12.92 if x <= 0.03928 else pow((x + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func contrasto(a: Color, b: Color) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _testi() -> Dictionary:
	return {"INK": TemaPixel.INK, "MUTE": TemaPixel.MUTE, "ACCENT": TemaPixel.ACCENT, "GOOD": TemaPixel.GOOD, "AVVISO": TemaPixel.AVVISO, "INTESTAZIONE": TemaPixel.INTESTAZIONE, "BAD_TESTO": TemaPixel.BAD_TESTO}


func test_testo_normale_sul_pannello() -> void:
	var testi: Dictionary = _testi()
	for nome in testi:
		var r: float = contrasto(testi[nome], TemaPixel.PANEL)
		ok("%s su PANEL: almeno 4,5:1" % nome, r >= 4.5, "%.2f" % r)


func test_testo_sullo_sfondo_delle_schermate() -> void:
	var testi: Dictionary = _testi()
	for nome in ["INK", "MUTE", "ACCENT", "GOOD"]:
		var r: float = contrasto(testi[nome], TemaPixel.BG)
		ok("%s su BG: almeno 4,5:1" % nome, r >= 4.5, "%.2f" % r)


func test_il_rosso_per_le_scritte() -> void:
	ok("BAD_TESTO su PANEL arriva a 4,5:1", contrasto(TemaPixel.BAD_TESTO, TemaPixel.PANEL) >= 4.5)
	ok("BAD_TESTO e' ancora un rosso (piu' rosso che verde o blu)", TemaPixel.BAD_TESTO.r > TemaPixel.BAD_TESTO.g + 0.3 and TemaPixel.BAD_TESTO.r > TemaPixel.BAD_TESTO.b + 0.3)
	ok("BAD (barre e punti) resta quello di prima", TemaPixel.BAD == Color("#ff6b70"))
	ok("il vecchio BAD su PANEL non arrivava: ecco perche' esiste BAD_TESTO", contrasto(TemaPixel.BAD, TemaPixel.PANEL) < 4.5)
