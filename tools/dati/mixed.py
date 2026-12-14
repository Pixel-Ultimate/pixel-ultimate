#!/usr/bin/env python3
"""Le rose Mixed: dal foglio del proprietario alle liste in docs/dati/ e da queste a dati/json/mixed.json.

Due passi, come per gli altri dati: le liste CSV sono quelle che si leggono e si correggono a mano (mai il JSON).

  python3 tools/dati/mixed.py importa Pixel_Ultimate_Mixed_vN.xlsx   # foglio -> docs/dati/mixed-*.csv (serve openpyxl; un .ods si converte prima in .xlsx)
  python3 tools/dati/mixed.py genera                                 # docs/dati/mixed-*.csv -> dati/json/mixed.json

Dei giocatori reali entrano solo nome, ruolo, Overall, genere (serve alla regola 4-3 del Mixed) ed eta' quando il gioco
la conosce dal foglio o da un'altra rosa. Le statistiche del foglio non entrano: le ricava il gioco da ruolo e Overall, come per
tutte le altre rose.

Il genere viene dalla colonna «Categoria M/F» del foglio e dalla lista docs/dati/mixed-genere-2026.csv. Nella lista, una
riga con la colonna «verifica» vuota e' confermata da una fonte (il «motivo»: pronome dichiarato nel roster USA Ultimate,
roster di una squadra femminile o maschile) e vale anche sopra il foglio; una riga «da verificare» e' una stima dal nome
e vale solo dove il foglio non dice niente. La colonna «verifica» serve solo a chi corregge i dati: nel gioco non compare.

USA Mixed gioca nel formato USA di Open e Women (8 Conference da 6, Play-in, Nationals):
- docs/dati/mixed-usa-club-2026.csv: i 48 club (i 6 migliori del ranking USA Ultimate 2026 in ogni regione), con Conference,
  ranking, rating e citta'; «potenza» vuota = quella del foglio, altrimenti stimata dal rating (club che il foglio non ha);
- docs/dati/mixed-usa-roster-2026.csv: i roster ufficiali USA Ultimate 2026 (nome e ruolo, se il roster lo dice), in ordine di
  priorita'. Chi non e' gia' nel foglio completa la rosa fino a 28 giocatori, alternando i generi: prende il ruolo e l'Overall dei
  «posti» del foglio, nei club che il foglio non ha quelli di POSTI_TIPO, e oltre i posti quelli della panchina.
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
GENERE_CSV = os.path.join(CARTELLA, "mixed-genere-2026.csv")
USA_CLUB_CSV = os.path.join(CARTELLA, "mixed-usa-club-2026.csv")
USA_ROSTER_CSV = os.path.join(CARTELLA, "mixed-usa-roster-2026.csv")
SQ_MAX = 28   # RosaLinee.SQ_MAX: i giocatori che una rosa Mixed legge
# I posti di un club USA Mixed che il foglio non ha: scarto dalla potenza e ruolo, la media dei club del foglio con 21 posti.
POSTI_TIPO = [(4.0, "H"), (3.4, "C"), (2.6, "C"), (1.9, "H"), (1.3, "D"), (0.7, "C"), (0.0, "D"), (-0.5, "H"), (-1.1, "C"), (-1.9, "C"), (-2.5, "H"),
              (-3.1, "D"), (-3.8, "C"), (-4.5, "D"), (-5.2, "H"), (-5.7, "C"), (-6.3, "C"), (-7.1, "H"), (-7.7, "D"), (-8.5, "C"), (-9.0, "D")]
PANCHINA_RUOLI = ["C", "H", "C", "D"]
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


def _generi():
    """(lega, squadra nel gioco, atleta) -> (genere, verifica) dalla lista dei generi."""
    if not os.path.exists(GENERE_CSV):
        return {}
    return {(r["lega"], r["squadra"], r["atleta"]): (r["genere"], r["verifica"]) for r in _leggi(GENERE_CSV)}


def importa(foglio):
    import openpyxl  # solo per questo passo: pip install openpyxl

    wb = openpyxl.load_workbook(foglio, data_only=True)
    noti = _nomi_noti()
    generi = _generi()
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
            squadra = per_foglio[(lega, d["Squadra"])]
            g = generi.get((lega, squadra, atleta))
            if g and (not genere or not g[1]):   # una fonte vale sopra il foglio, una stima solo dove il foglio tace
                genere, verifica = g
            rose.append({"lega": lega, "squadra": squadra, "cognome": sur, "nome": nm, "ruolo": d["Ruolo"], "ovr": int(d["OVR"]),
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
# USA Mixed non e' qui: gioca nel formato USA (ClubUsa, StagioneUsa) con i club di «us».
DEF = {
    "IM": {"id": "IM", "cc": "Italia Mixed", "de": "italiano Mixed", "name": "Italia · Mixed", "x": True, "eu": 0, "mv": [2],
           "sub": "Campionato italiano Mixed · Serie A e Serie B · 30 squadre",
           "txt": "Club italiani Mixed dei CIU 2026. Serie A: girone unico di sola andata, playoff fra le prime 4. Serie B: girone unico di sola andata, 1ª promossa, 2ª-5ª spareggio per la promozione. Due promosse e due retrocesse.",
           "tiers": [{"id": "A", "name": "Serie A", "k": 1.3, "comps": 1, "pools": 1, "fin": [{"f": 1, "t": 4, "m": "k4"}]},
                     {"id": "B", "name": "Serie B", "k": 1, "comps": 1, "pools": 1, "fin": [{"f": 2, "t": 5, "m": "k4"}]}]},
}


def _stesso(a, b):
    """Stessa persona in due elenchi: stesso nome, oppure stesso cognome e un nome che inizia come l'altro («Matt» e «Matthew»)."""
    ka, kb = _chiave(a).split(), _chiave(b).split()
    if ka == kb:
        return True
    if len(ka) < 2 or len(kb) < 2 or ka[-1] != kb[-1]:
        return False
    na, nb = ka[0], kb[0]
    return len(na) >= 3 and len(nb) >= 3 and (na.startswith(nb) or nb.startswith(na))


def _panchina(ultimo, n, forza):
    """n posti di panchina dopo un Overall: uno in meno a ogni posto, mai sotto 16 punti dalla forza del club."""
    return [[PANCHINA_RUOLI[i % len(PANCHINA_RUOLI)], max(int(round(forza)) - 16, ultimo - 1 - i)] for i in range(n)]


def _usa(rose, posti, club_foglio, generi, noti):
    """USA Mixed: i club per Conference e le rose, il foglio completato con i roster ufficiali. Ritorna (us, pl, posti, mancano)."""
    club = _leggi(USA_CLUB_CSV)
    roster = {}
    for r in _leggi(USA_ROSTER_CSV):
        roster.setdefault(r["squadra"], []).append(r)
    us, pl, po, mancano = [], {}, {}, []
    for c in club:
        nome = c["squadra"]
        forza = float(c["potenza"]) if c["potenza"] else float(club_foglio[nome]["potenza"])
        us.append([nome, c["conference"], int(c["rating"]), _decimale(forza), c["citta"]])
        foglio = [r for r in rose if r["lega"] == "UM" and r["squadra"] == nome]
        righe = [[r["cognome"], r["nome"], int(r["eta"] or 0), r["ruolo"], int(r["ovr"]), 1 if r["genere"] == "F" else 0] for r in foglio]
        nuovi = {"F": [], "M": []}
        for r in roster.get(nome, []):
            if any(_stesso(r["atleta"], f["nome"] + " " + f["cognome"]) for f in foglio):
                continue
            g = generi.get(("UM", nome, r["atleta"]))
            if not g or g[0] not in ("M", "F"):
                mancano.append("%s, %s" % (nome, r["atleta"]))
                continue
            nuovi[g[0]].append(r)
        n = min(SQ_MAX, len(righe) + len(nuovi["F"]) + len(nuovi["M"]))
        k = max(0, n - len(righe))
        donne = sum(x[5] for x in righe)
        f = min(len(nuovi["F"]), max(0, n // 2 - donne))
        m = min(len(nuovi["M"]), k - f)
        f = min(len(nuovi["F"]), k - m)
        scelti = []   # alternati, cosi' i due generi si dividono i posti migliori
        for i in range(max(f, m)):
            scelti += [("F", nuovi["F"][i])] if i < f else []
            scelti += [("M", nuovi["M"][i])] if i < m else []
        if nome in club_foglio:
            liberi = sorted(posti.get(nome, []), key=lambda p: -p[1])
        else:
            liberi = [[ruolo, int(round(forza + d))] for d, ruolo in POSTI_TIPO]
        base = len(liberi)
        ultimo = liberi[-1][1] if liberi else (min(x[4] for x in righe) if righe else int(round(forza)))
        liberi = liberi + _panchina(ultimo, max(0, k - base), forza)
        for (g, r), (ruolo, ovr) in zip(scelti, liberi):
            sur, nm, eta = _dividi(r["atleta"], noti)
            righe.append([sur, nm, int(r.get("eta") or eta), r["ruolo"] or ruolo, ovr, 1 if g == "F" else 0])
        pl[nome] = righe
        if len(scelti) < base:   # i posti senza un nome vero restano posti: li riempie il gioco (RoseMixed)
            po[nome] = liberi[len(scelti):base]
    return us, pl, po, mancano


def genera():
    club = _leggi(CLUB_CSV)
    rose = _leggi(ROSE_CSV)
    posti = _leggi(POSTI_CSV)
    senza = ["%s, %s %s" % (r["squadra"], r["nome"], r["cognome"]) for r in rose if r["genere"] not in ("M", "F")]
    cl = {"IM": [[c["squadra"], c["serie"], "A", _decimale(c["potenza"])] for c in club if c["lega"] == "IM"]}
    pl = {"IM": {}}
    for r in rose:
        if r["lega"] == "IM" and r["genere"] in ("M", "F"):
            # [cognome, nome, eta' (0 = la stima il gioco), ruolo, Overall, 1 se donna]
            pl["IM"].setdefault(r["squadra"], []).append([r["cognome"], r["nome"], int(r["eta"] or 0), r["ruolo"], int(r["ovr"]), 1 if r["genere"] == "F" else 0])
    posti_um = {}
    for p in posti:
        if p["lega"] == "UM":
            posti_um.setdefault(p["squadra"], []).append([p["ruolo"], int(p["ovr"])])
    club_um = {c["squadra"]: c for c in club if c["lega"] == "UM"}
    us, pl["UM"], po, mancano = _usa([r for r in rose if r["genere"] in ("M", "F")], posti_um, club_um, _generi(), _nomi_noti())
    dati = {"def": json.loads(json.dumps(DEF)), "cl": cl, "pl": pl, "posti": po, "us": us}
    for d in dati["def"].values():
        for t in d["tiers"]:
            t["k"] = _decimale(t["k"])
    sorgenti = [os.path.relpath(x, RADICE) for x in (CLUB_CSV, ROSE_CSV, POSTI_CSV, GENERE_CSV, USA_CLUB_CSV, USA_ROSTER_CSV)]
    uscita = {"origine": {"generato_da": "tools/dati/mixed.py genera", "sorgenti": sorgenti, "senza_genere": len(senza) + len(mancano)}, "dati": dati}
    with open(USCITA, "w", encoding="utf-8") as f:
        json.dump(uscita, f, ensure_ascii=False, separators=(",", ":"))
        f.write("\n")
    n = sum(len(v) for lega in pl.values() for v in lega.values())
    print("dati/json/mixed.json: %d club italiani, %d club USA, %d giocatori veri, %d posti." % (len(cl["IM"]), len(us), n, sum(len(v) for v in po.values())))
    for titolo, elenco in (("dal foglio", senza), ("dai roster USA Ultimate (manca la riga in %s)" % os.path.relpath(GENERE_CSV, RADICE), mancano)):
        if elenco:
            print("Senza genere, non entrano (%s): %d" % (titolo, len(elenco)))
            for x in elenco[:12]:
                print("  " + x)


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "importa":
        importa(sys.argv[2])
    elif len(sys.argv) == 2 and sys.argv[1] == "genera":
        genera()
    else:
        print(__doc__)
        sys.exit(1)
