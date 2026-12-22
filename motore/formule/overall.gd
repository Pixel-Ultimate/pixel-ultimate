class_name Overall
extends RefCounted
## Le 12 statistiche e l'Overall per ruolo.
## PWA: KEYS e SHOW (10-sim/01-nucleo.js), ROLE_W, rate, roleR, posOf, ovrX, ovr, POS_NAME (10-sim/02-overall-tratti.js).

## lan Lancio, buc Buco, spa Sparo, dif Difesa, sal Salto, sca Scatto, tuf Tuffo, vel Velocita', vis Visione, res Resistenza, pre Presa, agi Agilita'
const KEYS: Array[String] = ["lan", "buc", "spa", "dif", "sal", "sca", "tuf", "vel", "vis", "res", "pre", "agi"]
## ordine di visualizzazione
const SHOW: Array[String] = ["lan", "buc", "spa", "pre", "dif", "sal", "sca", "agi", "tuf", "vel", "res", "vis"]
## Pesi per ruolo (sommano 1). L'ORDINE delle chiavi e' quello della PWA: la somma in virgola mobile si fa nello stesso ordine.
const ROLE_W: Dictionary = {
	"H": {"lan": 0.22, "buc": 0.12, "spa": 0.10, "vis": 0.10, "pre": 0.07, "agi": 0.07, "sca": 0.06, "vel": 0.05, "res": 0.03, "dif": 0.10, "sal": 0.05, "tuf": 0.03},
	"C": {"pre": 0.14, "vel": 0.13, "sca": 0.13, "agi": 0.12, "sal": 0.13, "res": 0.04, "vis": 0.04, "lan": 0.07, "tuf": 0.05, "dif": 0.12, "buc": 0.02, "spa": 0.01},
	"D": {"dif": 0.30, "vel": 0.12, "agi": 0.13, "sal": 0.13, "tuf": 0.09, "sca": 0.10, "res": 0.04, "vis": 0.05, "pre": 0.04},
}
## PWA: LBL (20-ui/01-base-camera.js). I nomi delle dodici statistiche.
const LBL: Dictionary = {"lan": "Lancio", "buc": "Buco", "spa": "Sparo", "pre": "Presa", "dif": "Difesa", "sal": "Salto", "sca": "Scatto", "agi": "Agilità", "tuf": "Tuffo", "vel": "Velocità", "res": "Resistenza", "vis": "Visione"}
const POS_NAME: Dictionary = {"H": "Handler", "C": "Cutter", "D": "Defender"}


const _H: Dictionary = ROLE_W["H"]
const _C: Dictionary = ROLE_W["C"]
const _D: Dictionary = ROLE_W["D"]


## PWA: rate (02-overall-tratti.js)
## La somma e' scritta per esteso, nell'ordine di ROLE_W: i pesi sono costanti note alla compilazione e non si scorre il dizionario a ogni giocatore
## (un mercato d'estate la chiama centinaia di migliaia di volte). Che resti uguale a ROLE_W lo controlla test_overall_veloce.
static func rate(st: Dictionary, r: String) -> float:
	match r:
		"H":
			return _H["lan"] * st["lan"] + _H["buc"] * st["buc"] + _H["spa"] * st["spa"] + _H["vis"] * st["vis"] + _H["pre"] * st["pre"] + _H["agi"] * st["agi"] + _H["sca"] * st["sca"] + _H["vel"] * st["vel"] + _H["res"] * st["res"] + _H["dif"] * st["dif"] + _H["sal"] * st["sal"] + _H["tuf"] * st["tuf"]
		"C":
			return _C["pre"] * st["pre"] + _C["vel"] * st["vel"] + _C["sca"] * st["sca"] + _C["agi"] * st["agi"] + _C["sal"] * st["sal"] + _C["res"] * st["res"] + _C["vis"] * st["vis"] + _C["lan"] * st["lan"] + _C["tuf"] * st["tuf"] + _C["dif"] * st["dif"] + _C["buc"] * st["buc"] + _C["spa"] * st["spa"]
		"D":
			return _D["dif"] * st["dif"] + _D["vel"] * st["vel"] + _D["agi"] * st["agi"] + _D["sal"] * st["sal"] + _D["tuf"] * st["tuf"] + _D["sca"] * st["sca"] + _D["res"] * st["res"] + _D["vis"] * st["vis"] + _D["pre"] * st["pre"]
	push_error("Overall: ruolo sconosciuto: " + r)
	return 0.0


## PWA: roleR = x.role || x.r || 'C'
static func role_r(x: Dictionary) -> String:
	var a: Variant = x.get("role")
	if a != null and str(a) != "":
		return a if a is String else str(a)
	var b: Variant = x.get("r")
	if b != null and str(b) != "":
		return b if b is String else str(b)
	return "C"


## PWA: posOf = x.pos || (rate D >= rate del ruolo + 2 ? 'D' : ruolo). Ruolo in cui rende di piu'.
static func pos_of(x: Dictionary) -> String:
	var p: Variant = x.get("pos")
	if p != null and str(p) != "":
		return str(p)
	var s: Dictionary = x["s"]
	return "D" if rate(s, "D") >= rate(s, role_r(x)) + 2 else role_r(x)


## Valuta anche gli scarti di un profilo: prima dei limiti, uno spostamento
## uguale su tutti gli attributi sposta il risultato dello stesso valore.
static func valuta(st: Dictionary, ruolo: String) -> float:
	return maxf(rate(st, ruolo), rate(st, "D"))


## PWA: ovrX = Overall con i decimali nel ruolo migliore (il proprio o difensore)
static func ovr_x(x: Dictionary) -> float:
	return valuta(x["s"], role_r(x))


## PWA: ovr = Math.round(ovrX)
static func ovr(p: Dictionary) -> int:
	return int(Js.arrotonda(ovr_x(p)))
