# Nave in avaria — prototipo del livello 1

Livello top-down a griglia in Godot 4. `main.tscn` istanzia `scenes/level.tscn`, la scena dedicata al livello con giocatore e guide spaziali delle stanze visibili nell'editor. La geometria dettagliata e gli oggetti vengono ancora generati da `scripts/level.gd` all'avvio; le guide servono a orientarsi e organizzare il layout nell'editor. La camera mantiene il personaggio al centro con zoom 2×; all'avvio mostra circa metà della sala cryo. L'HUD è su un `CanvasLayer` separato e resta sopra la scena. Il protagonista usa lo spritesheet di guardia proveniente dal progetto Sky Fall; il terminale usa il relativo spritesheet computer. Pavimento e pareti usano le celle della tavola di Sky Fall con `TileMapLayer` e `TileSetAtlasSource`; i dettagli di capsule e arredi restano nel tileset originale `assets/tileset.svg`.

## Avvio

Aprire `project.godot` con Godot 4 e avviare il progetto (F6/F5).

## Controlli

- Movimento: WASD o frecce
- Interazione e chiusura dei messaggi: E o Spazio
- Inventario interattivo: I o Tab; seleziona un oggetto, leggi la descrizione e usa «Usa vicino» oppure trascinalo in un contenitore aperto
- Tastierino: digitare il codice, Invio per confermare, Backspace per cancellare, Esc per uscire

Le azioni di input vengono registrate come azioni Godot all'avvio. Ogni oggetto interagibile ha un sensore `Area2D`; un `RayCast2D` sul personaggio segue l'ultima direzione di movimento e seleziona il bersaglio davanti a lui.

## Spazi e collisioni

- SALA CRYO-214: dodici cryo-bed in due file ravvicinate ma distanziate, in una sala ridotta con corsie di movimento libere; undici occupati e uno guasto. Ogni letto ha collisione e tab interattivo.
- Corridoio: grata di manutenzione accanto alla porta chiusa dell'ascensore.
- SALA MANUTENZIONE: scrivania con due cassetti vuoti e quattro armadietti con tastierino. Letti, scrivania, armadietti, nucleo IA, terminale, pareti e porte hanno collisioni.
- SALA AI CORE: nucleo sferico e terminale acceso. Le porte delle tre stanze hanno lettori di card sui due lati. I cassetti e l’armadietto 04 aprono un’interfaccia contenitore a griglia: inventario da 10 slot, armadietti da 15 slot e cassetti da 5 slot, sempre visibili anche quando vuoti. Gli oggetti si spostano trascinandoli tra contenitore e inventario.

Le descrizioni e le icone degli oggetti sono definite come risorse in `items/`; `scripts/inventory_model.gd` gestisce gli oggetti trasportati e i 10 slot del giocatore.

## Sequenza del prototipo

1. Raccogliere la keycard livello 1 accanto al cryo-bed danneggiato e aprire la porta cryo o quella della manutenzione.
2. Consultare i tab dei cryo-bed; quello guasto conserva il registro di Patrick Norman.
3. Inserire `25012078` nel tastierino dell'armadietto 04 per trovare cacciavite e biglietto.
4. Aprire la grata con il cacciavite e raccogliere la keycard livello 2.
5. Aprire la porta AI Core e attivare il terminale.

La nota corretta è: «Lo sapevo che avresti usato la tua data di nascita. Sei un idiota. Ho nascosto la keycard per la sala IA dove hai perso le chiavi la settimana scorsa, mentre aspettavamo l'ascensore.»

Il progetto si ferma all'attivazione dell'IA. L'ascensore resta inattivo. Keycard e cacciavite sono consultabili e utilizzabili anche dal pannello inventario.
