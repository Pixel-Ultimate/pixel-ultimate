class_name SchermoPixel
extends RefCounted
## Dimensioni del buffer di gioco: circa 224 pixel di gioco in altezza, ingrandimento sempre intero (pixel nitidi).
## PWA: resize() in 20-ui/01-base-camera.js (PXS, VW, VH). Il buffer si disegna in una SubViewport VW x VH e si ingrandisce di PXS con filtro «nearest».

const ALTEZZA_RIFERIMENTO: float = 224.0
const BARRA_CSS: float = 28.0   # altezza della barra nera in alto in pixel logici (BAR della PWA)
## Solo app: la barra non scende sotto i 17 pixel di gioco, cosi' i numeri grandi del punteggio (16 px, Pittore.FONT_PX["P"]) ci stanno interi.
## Sugli schermi in cui un pixel di gioco e' grande (tablet, telefoni meno allungati) la PWA la faceva di 12 e i numeri si tagliavano sopra e sotto.
const BARRA_MIN: int = 17


## Dato lo schermo in pixel fisici, restituisce {pxs, vw, vh}.
static func calcola(larghezza: int, altezza: int) -> Dictionary:
	var pxs: int = maxi(1, int(Js.arrotonda(altezza / ALTEZZA_RIFERIMENTO)))
	return {"pxs": pxs, "vw": ceili(float(larghezza) / pxs), "vh": ceili(float(altezza) / pxs)}


## Per un riquadro misurato in unita' dell'interfaccia: l'ingrandimento intero si decide sui pixel veri dello schermo (`scala` = pixel veri per unita').
## Restituisce {pxs, vw, vh, k}: `k` e' quante unita' occupa un pixel di gioco (PWA: PXS / DPR).
static func per_riquadro(dimensione: Vector2, scala: float) -> Dictionary:
	var s: float = scala if scala > 0.0 else 1.0
	var dim: Dictionary = calcola(int(Js.arrotonda(dimensione.x * s)), int(Js.arrotonda(dimensione.y * s)))
	dim["k"] = float(dim["pxs"]) / s
	return dim


## PWA: BAR=Math.ceil(28*UIZ*DPR/PXS) in resize(), in pixel di gioco. `k`: unita' dell'interfaccia per pixel di gioco. Nell'app mai sotto BARRA_MIN.
static func altezza_barra(k: float) -> int:
	var barra: int = ceili(BARRA_CSS / k)
	return barra if RegolePwa.solo_pwa else maxi(barra, BARRA_MIN)
