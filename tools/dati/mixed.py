#!/usr/bin/env python3
"""Le rose Mixed: dal foglio del proprietario alle liste in docs/dati/ e da queste a dati/json/mixed.json.

Due passi, come per gli altri dati: le liste CSV sono quelle che si leggono e si correggono a mano (mai il JSON).

  python3 tools/dati/mixed.py importa Pixel_Ultimate_Mixed_vN.xlsx   # foglio -> docs/dati/mixed-*.csv (serve openpyxl; un .ods si converte prima in .xlsx)
  python3 tools/dati/mixed.py genera                                 # docs/dati/mixed-*.csv -> dati/json/mixed.json

Dei giocatori reali entrano solo nome, ruolo, Overall, genere (serve alla regola 4-3 del Mixed) ed eta' quando il gioco
la conosce gia' da un'altra rosa. Le statistiche del foglio non entrano: le ricava il gioco da ruolo e Overall, come per
tutte le altre rose. Il genere viene dalla colonna «Categoria M/F» del foglio; dove il foglio dice «Da verificare» lo da'
la lista docs/dati/mixed-genere-stime-2026.csv (stime dal nome, su richiesta del proprietario). Nella lista delle rose la
colonna «verifica» ricorda chi va ancora controllato: e' solo per chi corregge i dati, nel gioco non compare.
"""

import csv
import json
import os
import re
import struct
import sys
import unicodedata

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CARTELLA = os.path.join(RADICE, "docs", "dati")
CLUB_CSV = os.path.join(CARTELLA, "mixed-club-2026.csv")
ROSE_CSV = os.path.join(CARTELLA, "mixed-rose-2026.csv")
POSTI_CSV = os.path.join(CARTELLA, "mixed-posti-2026.csv")
STIME_CSV = os.path.join(CARTELLA, "mixed-genere-stime-2026.csv")
USCITA = os.path.join(RADICE, "dati", "json", "mixed.json")

# Le particelle restano attaccate al cognome («De Rieck», «Van Engeland»), come nelle rose del gioco.
PARTICELLE = {"de", "di", "da", "del", "della", "dalla", "dal", "dei", "van", "von", "der", "den", "le", "la", "lo", "mc", "st", "st.", "du", "des", "ter", "ten"}


def _chiave(nome):
    """Come GiocatoriVeri.name_key: minuscole, senza accenti e senza segni."""
    s = unicodedata.normalize("NFD", nome.lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9]+", " ", s).strip()


def _decimale(x):
    """I decimali dei dati viaggiano come «f:<bit>» (dati/dati.gd)."""
    return "f:" + struct.pack(">d", float(x)).hex()


def _nomi_noti():
    """Nome completo -> (cognome, nome, eta') dalle rose che il gioco ha gia': la stessa persona si scrive e invecchia allo stesso modo."""
    noti = {}

    def metti(sur, nm, eta):
        k = _chiave(nm + " " + sur)
        if k and k not in noti:
            noti[k] = (sur, nm, int(eta) if isinstance(eta, int) and eta > 0 else 0)

    def leggi(nome):
        with open(os.path.join(RADICE, "dati", "json", nome + ".json"), encoding="utf-8") as f:
            return json.load(f)["dati"]

    italia = leggi("italia")
    for rosa in italia["real"].values():
        for g in rosa:
            metti(g["sur"], g["nm"], g.get("age", 0))
    leghe = leggi("leghe")
    for lk, club in leghe["pl"].items():
        for righe in club.values():
            for r in righe:
                if isinstance(r[0], str) and len(r) > 1 and isinstance(r[1], str) and lk == "IW":
                    metti(r[0], r[1], r[2])
    usa = leggi("usa")
    for righe in usa["core"].values():
        for r in righe:
            metti(r[0], r[1], r[2])
    return noti


def _dividi(pieno, noti):
    """(cognome, nome, eta'): dal gioco se il giocatore c'e' gia', altrimenti l'ultima parola (con le particelle) e' il cognome."""
    k = _chiave(pieno)
    if k in noti:
        return noti[k]
    parole = pieno.split()
    if len(parole) == 1:
        return (parole[0], "", 0)
    i = len(parole) - 1
    while i > 1 and parole[i - 1].lower() in PARTICELLE:
        i -= 1
    return (" ".join(parole[i:]), " ".join(parole[:i]), 0)


def _nomi_club(club_foglio):
    """Il nome del club nel gioco. Il gioco riconosce i club dal nome: chi coincide (anche solo nelle lettere) con un club Open o Women
    prende «Mixed»; il secondo club con lo stesso nome nella stessa lega prende «B»."""
    esistenti = set()
    with open(os.path.join(RADICE, "dati", "json", "italia.json"), encoding="utf-8") as f:
        for serie in json.load(f)["dati"]["serie"].values():
            esistenti |= set(serie)
    with open(os.path.join(RADICE, "dati", "json", "leghe.json"), encoding="utf-8") as f:
        for righe in json.load(f)["dati"]["cl"].values():
            esistenti |= {r[0] for r in righe}
    with open(os.path.join(RADICE, "dati", "json", "usa.json"), encoding="utf-8") as f:
        usa = json.load(f)["dati"]
        for k in ("raw", "w_clubs"):
            v = usa[k]
            esistenti |= set(v.keys()) if isinstance(v, dict) else {r[0] for r in v}
    occupati = {re.sub(r"[^a-z0-9]", "", n.lower()) for n in esistenti}
    usati = set()
    out = {}
    for lega, nome in club_foglio:
        base = re.sub(r"^[AB] · ", "", nome).strip()
        if re.sub(r"[^a-z0-9]", "", base.lower()) in occupati:
            base += " Mixed"
        finale = base
        if (lega, finale) in usati:
            finale = base + " B"
        usati.add((lega, finale))
        out[(lega, nome)] = finale
    return out


def _stime():
    """(lega, squadra del foglio, atleta) -> (genere, verifica) dalla lista delle stime."""
    if not os.path.exists(STIME_CSV):
        return {}
    return {(r["lega"], r["squadra"], r["atleta"]): (r["genere"], r["verifica"]) for r in _leggi(STIME_CSV)}


def importa(foglio):
    import openpyxl  # solo per questo passo: pip install openpyxl

    wb = openpyxl.load_workbook(foglio, data_only=True)
    noti = _nomi_noti()
    stime = _stime()
    club = []
    hc = [x.value for x in wb["Club"][1]]
    for r in wb["Club"].iter_rows(min_row=2, values_only=True):
        if not r[0]:
            continue
        d = dict(zip(hc, r))
        lega = "UM" if d["Serie"] == "USA" else "IM"
        serie = "USA" if lega == "UM" else ("A" if d["Serie"] == "Serie A" else "B")
        potenza = d.get("Potenza v3", d.get("Potenza"))
        club.append({"lega": lega, "serie": serie, "pos": d["Pos."], "foglio": d["Squadra"], "potenza": potenza, "copertura": d["Copertura"]})
    nomi = _nomi_club([(c["lega"], c["foglio"]) for c in club])
    for c in club:
        c["squadra"] = nomi[(c["lega"], c["foglio"])]
    per_foglio = {(c["lega"], c["foglio"]): c["squadra"] for c in club}
    rose = []
    for nome_foglio, lega in (("Italia", "IM"), ("USA", "UM")):
        ws = wb[nome_foglio]
        h = [x.value for x in ws[1]]
        for r in ws.iter_rows(min_row=2, values_only=True):
            d = dict(zip(h, r))
            if not d.get("Squadra") or not d.get("Atleta"):
                continue
            atleta = str(d["Atleta"]).strip()
            sur, nm, eta = _dividi(atleta, noti)
            genere = d.get("Categoria M/F") if d.get("Categoria M/F") in ("M", "F") else ""
            verifica = "da verificare" if d.get("Riscontro M/F") == "Da verificare" else ""
            if not genere and (lega, d["Squadra"], atleta) in stime:
                genere, verifica = stime[(lega, d["Squadra"], atleta)]
            rose.append({"lega": lega, "squadra": per_foglio[(lega, d["Squadra"])], "cognome": sur, "nome": nm, "ruolo": d["Ruolo"], "ovr": int(d["OVR"]),
                         "genere": genere, "eta": eta, "verifica": verifica})
    posti = []
    for r in wb["Posti USA"].iter_rows(min_row=2, values_only=True):
        if r[0]:
            posti.append({"lega": "UM", "squadra": per_foglio[("UM", r[0])], "ruolo": r[2], "ovr": int(r[3])})
    os.makedirs(CARTELLA, exist_ok=True)
    _scrivi(CLUB_CSV, ["lega", "serie", "pos", "squadra", "foglio", "potenza", "copertura"], club)
    _scrivi(ROSE_CSV, ["lega", "squadra", "cognome", "nome", "ruolo", "ovr", "genere", "eta", "verifica"], rose)
    _scrivi(POSTI_CSV, ["lega", "squadra", "ruolo", "ovr"], posti)
    n_ver = sum(1 for r in rose if r["verifica"])
    print("Scritte %d squadre, %d giocatori (%d con il genere da verificare), %d posti in %s" % (len(club), len(rose), n_ver, len(posti), os.path.relpath(CARTELLA, RADICE)))


def _scrivi(percorso, campi, righe):
    with open(percorso, "w", encoding="utf-8", newline="") as f:
        w = csv.DictWriter(f, fieldnames=campi, lineterminator="\n")
        w.writeheader()
        for r in righe:
            w.writerow(r)


def _leggi(percorso):
    with open(percorso, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


# I formati dei campionati: stessa forma di LN_DEF (dati/json/leghe.json). Il Mixed non manda squadre all'EUCF (eu 0).
DEF = {
    "IM": {"id": "IM", "cc": "Italia Mixed", "de": "italiano Mixed", "name": "Italia · Mixed", "x": True, "eu": 0, "mv": [2],
           "sub": "Campionato italiano Mixed · Serie A e Serie B · 30 squadre",
           "txt": "Club italiani Mixed dei CIU 2026. Serie A: girone unico di sola andata, playoff fra le prime 4. Serie B: girone unico di sola andata, 1ª promossa, 2ª-5ª spareggio per la promozione. Due promosse e due retrocesse.",
           "tiers": [{"id": "A", "name": "Serie A", "k": 1.3, "comps": 1, "pools": 1, "fin": [{"f": 1, "t": 4, "m": "k4"}]},
                     {"id": "B", "name": "Serie B", "k": 1, "comps": 1, "pools": 1, "fin": [{"f": 2, "t": 5, "m": "k4"}]}]},
    "UM": {"id": "UM", "cc": "USA Mixed", "de": "USA Mixed", "name": "USA · Mixed", "x": True, "eu": 0, "mv": [],
           "sub": "USA Mixed Club · 48 squadre",
           "txt": "Club statunitensi Mixed 2026. Girone unico da 48 squadre: 8 partite a testa, poi quarti di finale fra le prime 8. Niente promozioni né retrocessioni.",
           "tiers": [{"id": "N1", "name": "Mixed Club", "k": 1.65, "comps": 1, "pools": 1, "groupGames": 8, "fin": [{"f": 1, "t": 8, "m": "c8"}]}]},
}


def genera():
    club = _leggi(CLUB_CSV)
    rose = _leggi(ROSE_CSV)
    posti = _leggi(POSTI_CSV)
    # una lega entra solo quando ogni suo giocatore ha il genere: senza, la regola 4-3 non si puo' rispettare
    attesa = {r["lega"] for r in rose if r["genere"] not in ("M", "F")}
    attesa.discard("IM")   # in Italia mancano pochi nomi: la lega entra, quei giocatori aspettano
    club = [c for c in club if c["lega"] not in attesa]
    rose_tutte = rose
    rose = [r for r in rose if r["lega"] not in attesa]
    posti = [p for p in posti if p["lega"] not in attesa]
    cl = {lk: [] for lk in DEF if lk not in attesa}
    for c in club:
        cl[c["lega"]].append([c["squadra"], c["serie"] if c["lega"] == "IM" else "N1", "A", _decimale(c["potenza"])])
    pl = {lk: {} for lk in cl}
    senza = []
    for r in rose:
        if r["genere"] not in ("M", "F"):
            senza.append("%s, %s %s" % (r["squadra"], r["nome"], r["cognome"]))
            continue
        # [cognome, nome, eta' (0 = la stima il gioco), ruolo, Overall, 1 se donna]
        pl[r["lega"]].setdefault(r["squadra"], []).append([r["cognome"], r["nome"], int(r["eta"] or 0), r["ruolo"], int(r["ovr"]), 1 if r["genere"] == "F" else 0])
    po = {}
    for p in posti:
        po.setdefault(p["squadra"], []).append([p["ruolo"], int(p["ovr"])])
    dati = {"def": {lk: json.loads(json.dumps(d)) for lk, d in DEF.items() if lk in cl}, "cl": cl, "pl": pl, "posti": po}
    for d in dati["def"].values():
        for t in d["tiers"]:
            t["k"] = _decimale(t["k"])
    uscita = {"origine": {"generato_da": "tools/dati/mixed.py genera", "sorgenti": ["docs/dati/mixed-club-2026.csv", "docs/dati/mixed-rose-2026.csv", "docs/dati/mixed-posti-2026.csv"],
                          "senza_genere": len(senza), "in_attesa": sorted(attesa)}, "dati": dati}
    with open(USCITA, "w", encoding="utf-8") as f:
        json.dump(uscita, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")
    n = sum(len(v) for lega in pl.values() for v in lega.values())
    print("dati/json/mixed.json: %d squadre, %d giocatori." % (len(club), n))
    for lk in sorted(attesa):
        n_attesa = sum(1 for r in rose_tutte if r["lega"] == lk and r["genere"] not in ("M", "F"))
        print("%s resta fuori: %d giocatori senza genere (colonna «Genere» del foglio o lista %s)." % (DEF[lk]["cc"], n_attesa, os.path.relpath(ROSE_CSV, RADICE)))
    if senza:
        print("Senza genere (non entrano finche' non si scrive M o F in %s): %d" % (os.path.relpath(ROSE_CSV, RADICE), len(senza)))
        for s in senza[:12]:
            print("  " + s)
        if len(senza) > 12:
            print("  ...")


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "importa":
        importa(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] == "genera":
        genera()
    else:
        print(__doc__)
        sys.exit(1)
