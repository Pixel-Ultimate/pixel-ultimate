"""Genera assets/fonti/simboli.ttf e simboli_numeri.ttf: stelle, frecce, spunte e gli altri segni che i caratteri del gioco (Jersey 10 e Press Start 2P) non hanno.
Senza questi due file li disegnava il telefono con un suo carattere: diversi da un modello all'altro e, su iPhone, a volte sostituiti da un quadratino con il codice
del segno (il «◦» della Guida). Qui sono pixel sulla stessa griglia dei due caratteri. Uso: python3 tools/grafica/genera-simboli.py  (pip: fonttools).
Un segno nuovo in una scritta: si aggiunge qui sotto e si rilancia lo script (tests/unita/test_caratteri.gd dice quale manca)."""
import os

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

LUCCHETTO = "\ue001"   # Caratteri.LUCCHETTO: il segno vero e' un'emoji, e le emoji Godot le prende sempre dal telefono
RADICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")

# Per le scritte (Jersey 10): maiuscole alte 10 pixel. Il numero e' la riga dell'ultima fila di pixel sopra la linea di base (0 = poggia sulla riga).
TESTO = {
    "★": (0, """
        .....#.....
        .....#.....
        ....###....
        ....###....
        ###########
        .#########.
        ..#######..
        ..#######..
        .####.####.
        .##.....##."""),
    "☆": (0, """
        .....#.....
        ....#.#....
        ....#.#....
        ####...####
        #.........#
        .##.....##.
        ..#.....#..
        ..#.###.#..
        .#.##.##.#.
        .##.....##."""),
    "▲": (1, """
        ....#....
        ....#....
        ...###...
        ...###...
        ..#####..
        .#######.
        #########"""),
    "▼": (1, """
        #########
        .#######.
        ..#####..
        ...###...
        ...###...
        ....#....
        ....#...."""),
    "▴": (2, """
        ...#...
        ..###..
        ..###..
        .#####.
        #######"""),
    "▾": (2, """
        #######
        .#####.
        ..###..
        ..###..
        ...#..."""),
    "▶": (0, """
        #.....
        ##....
        ###...
        ####..
        #####.
        ####..
        ###...
        ##....
        #....."""),
    "▸": (1, """
        #...
        ##..
        ###.
        ####
        ###.
        ##..
        #..."""),
    "◆": (0, """
        ....#....
        ...###...
        ..#####..
        .#######.
        #########
        .#######.
        ..#####..
        ...###...
        ....#...."""),
    "●": (1, """
        ..####..
        .######.
        ########
        ########
        ########
        ########
        .######.
        ..####.."""),
    "○": (1, """
        ..####..
        .#....#.
        #......#
        #......#
        #......#
        #......#
        .#....#.
        ..####.."""),
    "◦": (3, """
        .##.
        #..#
        #..#
        .##."""),
    "✓": (1, """
        .........#
        ........##
        .......##.
        #.....##..
        ##...##...
        .##.##....
        ..###.....
        ...#......"""),
    "✔": (1, """
        ........##
        .......###
        ......###.
        ##...###..
        ###.###...
        .#####....
        ..###.....
        ...#......"""),
    "→": (1, """
        ......#...
        ......##..
        ......###.
        ##########
        ......###.
        ......##..
        ......#..."""),
    "↑": (0, """
        ...#...
        ..###..
        .#####.
        #######
        ...#...
        ...#...
        ...#...
        ...#...
        ...#..."""),
    "⇄": (0, """
        .......#...
        .......##..
        ##########.
        .......##..
        ...#...#...
        ..##.......
        .##########
        ..##.......
        ...#......."""),
    "∞": (2, """
        .###...###.
        #...#.#...#
        #....#....#
        #....#....#
        #...#.#...#
        .###...###."""),
    LUCCHETTO: (0, """
        ..####..
        .#....#.
        .#....#.
        .#....#.
        ########
        ###..###
        ###..###
        ########
        ########
        ########"""),
    "µ": (-2, """
        #....#
        #....#
        #....#
        #....#
        #...##
        ####.#
        #.....
        #....."""),
}

# Per i numeri e i titoli (Press Start 2P): ogni segno sta in 7 righe e in un quadrato di 8 pixel, come le sue lettere.
NUMERI = {
    "★": (0, """
        ...#...
        ...#...
        #######
        .#####.
        ..###..
        .##.##.
        .#...#."""),
    "☆": (0, """
        ...#...
        ..#.#..
        ###.###
        #.....#
        .#...#.
        .#.#.#.
        .##.##."""),
    "▲": (1, """
        ...#...
        ..###..
        .#####.
        #######"""),
    "▼": (1, """
        #######
        .#####.
        ..###..
        ...#..."""),
    "▴": (2, """
        ..#..
        .###.
        #####"""),
    "▾": (2, """
        #####
        .###.
        ..#.."""),
    "▶": (0, """
        #...
        ##..
        ###.
        ####
        ###.
        ##..
        #..."""),
    "▸": (1, """
        #..
        ##.
        ###
        ##.
        #.."""),
    "◆": (0, """
        ...#...
        ..###..
        .#####.
        #######
        .#####.
        ..###..
        ...#..."""),
    "●": (1, """
        .###.
        #####
        #####
        #####
        .###."""),
    "○": (1, """
        .###.
        #...#
        #...#
        #...#
        .###."""),
    "◦": (2, """
        .#.
        #.#
        .#."""),
    "✓": (1, """
        ......#
        .....#.
        #...#..
        .#.#...
        ..#...."""),
    "✔": (1, """
        .....##
        #...##.
        ##.##..
        .###...
        ..#...."""),
    "→": (1, """
        ....#..
        ....##.
        #######
        ....##.
        ....#.."""),
    "↑": (0, """
        ...#...
        ..###..
        .#####.
        ...#...
        ...#...
        ...#...
        ...#..."""),
    "⇄": (0, """
        .....#.
        #######
        .....#.
        .......
        .#.....
        #######
        .#....."""),
    "∞": (1, """
        .##.##.
        #..#..#
        #..#..#
        .##.##."""),
    "−": (3, """
        ######"""),
}


def genera(nome_file, famiglia, segni, em, pixel, sopra, sotto, base, passo_fisso):
    """`base` e' l'altezza, in unita', della linea su cui poggiano le lettere; `passo_fisso` la larghezza uguale per tutti (0 = la misura del segno piu' un pixel)."""
    ordine, mappa, glifi, misure, quanti = [".notdef"], {}, {".notdef": TTGlyphPen(None).glyph()}, {".notdef": (em // 2, 0)}, 0
    for segno, (alza, disegno) in segni.items():
        righe = [r.strip() for r in disegno.strip().splitlines()]
        assert len({len(r) for r in righe}) == 1, "righe di lunghezza diversa in " + segno
        largo = len(righe[0]) * pixel
        rientro = (passo_fisso - pixel - largo) // 2 // pixel * pixel if passo_fisso else 0
        penna = TTGlyphPen(None)
        for i, riga in enumerate(righe):
            y = base + (alza + len(righe) - 1 - i) * pixel
            x = 0
            while x < len(riga):   # ogni fila di pixel vicini e' un solo rettangolo
                if riga[x] != "#":
                    x += 1
                    continue
                fine = x
                while fine < len(riga) and riga[fine] == "#":
                    fine += 1
                a, b = rientro + x * pixel, rientro + fine * pixel
                penna.moveTo((a, y))
                penna.lineTo((a, y + pixel))
                penna.lineTo((b, y + pixel))
                penna.lineTo((b, y))
                penna.closePath()
                x = fine
        nome = "u%04X" % ord(segno)
        ordine.append(nome)
        mappa[ord(segno)] = nome
        glifi[nome] = penna.glyph()
        misure[nome] = (passo_fisso or largo + pixel, rientro + min(r.index("#") for r in righe if "#" in r) * pixel)
        quanti += 1
    fb = FontBuilder(em, isTTF=True)
    fb.setupGlyphOrder(ordine)
    fb.setupCharacterMap(mappa)
    fb.setupGlyf(glifi)
    fb.setupHorizontalMetrics(misure)
    fb.setupHorizontalHeader(ascent=sopra, descent=-sotto)
    fb.setupNameTable({"familyName": famiglia, "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=sopra, sTypoDescender=-sotto, usWinAscent=sopra, usWinDescent=sotto)
    fb.setupPost()
    fb.font["head"].created = fb.font["head"].modified = 0
    fb.font.recalcTimestamp = False
    fb.save(os.path.join(RADICE, "assets", "fonti", nome_file))
    print("assets/fonti/%s: %d segni" % (nome_file, quanti))


genera("simboli.ttf", "Simboli Pixel Ultimate", TESTO, 1400, 75, 1125, 375, 0, 0)
genera("simboli_numeri.ttf", "Simboli Numeri Pixel Ultimate", NUMERI, 1000, 125, 1000, 0, 125, 1000)
