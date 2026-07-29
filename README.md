# FS25 Livestock Yield Boost

**Allevamento Potenziato** — mod per Farming Simulator 25 che moltiplica la produzione di uova, lana, latte, letame e liquame dei tuoi animali.

© 2026 t3rrox96. Tutti i diritti riservati. Vedi [LICENSE](./LICENSE).

## Caratteristiche

- Un moltiplicatore indipendente per ogni prodotto: uova, lana, latte, letame, liquame
- Regolabile da x1 (vanilla) a x100, un valore alla volta, direttamente dal menù impostazioni generali
- Le modifiche si applicano subito, senza dover ricominciare la partita
- Funziona in singleplayer e in multiplayer (se ospiti tu la partita): chi si collega come client vede semplicemente la produzione già aumentata, calcolata dall'host
- Nessun comando da inserire, tutto si gestisce dal menù di gioco
- Disponibile in italiano, inglese, francese e tedesco

## Installazione

1. Scarica lo `.zip` della mod (release più recente).
2. Copialo, senza estrarlo, nella cartella mod di Farming Simulator 25:
   `Documenti\My Games\FarmingSimulator2025\mods\`
3. Avvia il gioco, attiva la mod dal menù mod della partita.
4. Vai su Impostazioni generali per regolare i moltiplicatori.

## Struttura del progetto

```
FS25_LivestockYieldBoost/
├── modDesc.xml
├── icon_LivestockYieldBoost.dds
├── scripts/
│   └── LivestockYieldBoost.lua      -- logica di calcolo e salvataggio impostazioni
├── gui/
│   └── LivestockYieldBoostUI.lua    -- righe aggiunte al menù impostazioni
└── l10n/
    ├── translation_en.xml
    ├── translation_it.xml
    ├── translation_fr.xml
    └── translation_de.xml
```

## Note tecniche

Il motore di calcolo legge e moltiplica le curve di produzione ufficiali del gioco
(`subType.output.pallets/milk/manure/liquidManure`), verificate contro il codice
sorgente ufficiale incluso nell'SDK di GIANTS (`sdk/debugger/gameSource.zip`):
`PlaceableHusbandryMilk.lua`, `PlaceableHusbandryPallets.lua`,
`PlaceableHusbandryLiquidManure.lua`, `PlaceableHusbandryStraw.lua`, `AnimCurve.lua`.

Ogni valore vanilla viene salvato una sola volta (`lyBaseAmount`) al primo utilizzo,
così ogni ricalcolo successivo parte sempre dal vero valore base del gioco, in modo
matematicamente esatto: risultato = valore vanilla × moltiplicatore scelto.

## Licenza

Codice e asset originali sotto copyright dell'autore, vedi [LICENSE](./LICENSE).
Il download e l'uso della mod compilata sono gratuiti, secondo i
[Termini ModHub di GIANTS Software](https://www.farming-simulator.com/termsModHub.php).

## Autore

**t3rrox96**
