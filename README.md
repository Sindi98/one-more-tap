# One More Tap

Gioco arcade verticale a un dito, Godot 4.7 / GDScript. Tre modalità infinite (ZIGZAG, TORRE, DINO) e un test di intelligenza (INTRUSO, 24 treni con un QI alla fine), un solo controllo, percorsi generati, game over, record locale per modalità, restart immediato, grafica neon. Ogni giorno una **SFIDA**: lo stesso percorso per tutti, da confrontare con gli amici. In più **AIR HOCKEY**, a squadre, con gli amici sulla stessa Wi-Fi o via Internet, in lobby create da uno di loro. In italiano, inglese, spagnolo, portoghese, tedesco e francese. Gratuito con annunci AdMob e acquisti in-app facoltativi (stili, gettoni, niente annunci), pronto per Google Play e App Store, con una versione web senza annunci per itch.io: i passi per pubblicarlo sono in **[PUBBLICAZIONE.md](PUBBLICAZIONE.md)**.

## Aprire e giocare

1. Installa **Godot 4.7** (versione Standard, non .NET). Il plugin AdMob richiede almeno la 4.5.
2. Project Manager → **Import** → seleziona `project.godot`.
3. Al primo avvio Godot importa i font (qualche secondo). Poi **F5**.

Su desktop: clic sinistro, Spazio, Invio o Freccia su. Su telefono: tap ovunque.

**Pausa**: in partita, in alto a sinistra, c'è il pulsante di pausa (l'unico modo di mettere in pausa apposta su iPhone, che non ha Indietro). Nella pausa RIPRENDI (o un tocco sullo schermo) riparte dopo un 3-2-1 con la partita ferma (in INTRUSO il treno resta nascosto fino al via); TERMINA (TERMINA IL TEST in INTRUSO), toccato due volte, lascia la partita. La pausa arriva anche quando l'app va in background.

**Indietro** (il tasto o il gesto di Android, Esc su desktop e web) fa un passo indietro, come i pulsanti sullo schermo: in partita mette in pausa (anche nell'attesa dopo CONTINUA, così il gettone o il video non vanno persi), e premuto di nuovo lascia la partita per la schermata iniziale; dal game over e dal risultato del QI torna alla schermata iniziale, chiude il negozio, in AIR HOCKEY fa come INDIETRO o ESCI (in partita lo chiede due volte). Solo nella schermata iniziale Indietro chiude il gioco (Esc no). Tenuto premuto conta una volta sola.

## Regole

La modalità si sceglie con i pulsanti in basso nella schermata iniziale; dal game over il pulsante MODALITÀ riporta lì. Ogni modalità ha il suo record e il gioco ricorda l'ultima scelta. Sopra le modalità ci sono STILI (il negozio), SFIDA (la sfida del giorno) e AIR HOCKEY.

Il game over indica il **prossimo obiettivo** quando la partita non è un record. Se il record è vicino (mancano al massimo un quinto dei suoi punti), la riga del record dice quanti punti servono per batterlo ("RECORD  30 · ANCORA 5"). Il conto parte dal record che c'era all'inizio della partita, così un record fatto prima di un CONTINUA non diventa l'obiettivo della caduta dopo. Nella sfida del giorno vale lo stesso con il record di oggi. Se il record è lontano, nei percorsi normali la riga degli stili nomina, in grigio, lo stile che quella modalità sblocca ancora ("GHIACCIO A 25: ANCORA 22"). Un NUOVO RECORD resta com'è, senza niente in più. L'immagine da condividere mostra la riga del record senza l'obiettivo.

### ZIGZAG

- La pallina sale da sola in diagonale. Ogni tap la fa girare di 90°.
- Bisogna girare **dentro l'angolo**: prima cade di lato ("Troppo presto"), dopo esce dalla fine della piattaforma ("Troppo tardi").
- Ogni piattaforma raggiunta vale 1 punto. Girare al centro esatto dell'angolo (±16% della larghezza) è un **PERFETTO**: +1 punto, la pallina si riallinea al centro e le combo salgono di nota.
- Piattaforme sempre più strette e pallina sempre più veloce. Il colore cambia ogni 12 punti.
- Quando cadi: anello rosso sull'angolo mancato + freccia nella direzione giusta. Riprova subito col pulsante o con un tap.
- **CONTINUA**: una volta per partita, se hai almeno 5 punti, un breve video (o un gettone, vedi [Acquisti in-app](#acquisti-in-app)) ti rimette sulla piattaforma dove sei caduto, con la pallina rallentata per un attimo.

### TORRE

- La pallina sale da sola lungo una rampa a spirale intorno a una torre che gira. Ogni tap la fa saltare.
- La rampa ha dei buchi: salta prima del bordo e atterra oltre. Troppo presto atterri nel buco ("Troppo presto"), troppo tardi ci cadi dentro ("Troppo tardi"). Un salto lontano dal buco è solo un saltello innocuo.
- Ogni buco superato vale 1 punto. Saltare nell'ultimo 30% della rincorsa utile, vicino al bordo, è un **PERFETTO**: +1 e combo, come in ZIGZAG.
- **Sempre più difficile, senza mai fermarsi**: a ogni buco la pallina accelera, il tempo per staccare si accorcia e la rampa tra un buco e l'altro si riduce. Crescono sempre più piano verso limiti che restano giocabili (430 px/s, 0,065 s per staccare), così la difficoltà non si appiattisce mai. Il salto copre sempre la stessa distanza.
- **Catene**: dal 12° buco possono arrivare due o tre buchi di fila, con appena il tempo di atterrare e risaltare; più sali, più sono frequenti.
- Quando cadi: bordi del buco in rosso, cerchio nel punto giusto di stacco e la traiettoria del salto che avrebbe funzionato.
- **CONTINUA**: riparti dall'inizio del tratto prima del buco mancato.

### DINO

- **Aperta dal primo avvio**, come le altre modalità: chi installa il gioco per DINO la gioca subito, anche la sua sfida del giorno.
- Omaggio al gioco del browser senza internet: il dino corre da solo, ogni tap lo fa saltare. Un tap poco prima di atterrare salta appena tocca terra.
- Salta i cactus (piccoli, grandi, in gruppi) e gli uccelli bassi. Gli uccelli alti volano sopra il dino a terra, con uno spazio sopra la testa, e più in alto di qualsiasi salto: nessun salto passa sopra di loro, si passano sotto, a terra ("Non saltare"). Il primo uccello alto che incontri porta la scritta NON SALTARE, una volta sola.
- Il punteggio è la distanza, a 5 cifre, con un "ding" ogni 100 punti. Gli uccelli arrivano dopo 250 punti, il colore cambia ogni 100.
- **Un inizio che insegna**: i primi 300 punti (circa 28 s) partono con un solo cactus piccolo e un margine per saltare di 0,22 s, che torna alla curva normale poco a poco.
- **Sempre più difficile, senza mai fermarsi**: col punteggio crescono la velocità, la frequenza di uccelli e cactus grandi, e si accorciano il tempo per reagire tra un ostacolo e l'altro e il margine per saltare. Da 300 punti anche il salto si fa più rapido man mano che corri più veloce, alla stessa altezza (0,54 s in aria all'inizio, 0,36 s alla velocità massima), così il tempo per staccare si stringe sempre invece di allargarsi con la velocità. Crescono sempre più piano verso limiti che restano giocabili (620 px/s, 0,22 s per reagire, 0,10 s di margine), così la difficoltà non si appiattisce mai. Da 800 punti possono arrivare quattro cactus insieme. Dai 300 punti in su non è mai più facile di prima.
- **Catene**: da 400 punti un ostacolo può arrivare subito dopo l'atterraggio del salto precedente, fino a tre di fila, da saltare a ritmo (il tap poco prima di atterrare fa risaltare appena il dino tocca terra); più vai avanti, più sono frequenti.
- Quando sbatti: cornice rossa su quello che ti ha preso. "Troppo presto" se ci sei ricaduto sopra, "troppo tardi" se non hai saltato in tempo.
- **CONTINUA** (da 150 punti): riparti piano da dove eri, con la strada libera finché non torni alla velocità piena.

### INTRUSO

- **Un test, non una corsa**: 24 treni, sempre più difficili, poco meno di 4 minuti. Dall'alto scende un treno di vagoni neon: le forme seguono uno schema (si alternano, girano, aggiungono un pallino, si ripetono a specchio...) e un solo vagone lo rompe, l'intruso. Lo tocchi quando passa nell'anello. In un treno per blocco l'intruso non c'è: la risposta giusta è non toccare.
- **Un tocco ovunque**: il primo tocco che sceglie un vagone è la risposta del treno; gli altri non contano. Un tocco fino a 0,12 s dopo che l'intruso ha lasciato l'anello lo prende ancora.
- **Sbagliare non chiude il test**: il treno si ferma un attimo, il vagone toccato (o l'intruso lasciato passare) ha una cornice rossa, l'intruso vero è cerchiato e accanto c'è il **fantasma** tratteggiato del vagone che doveva esserci. Accanto al treno una parola dice cosa è successo: "Troppo presto", "Troppo tardi", "Non era questo", "Nessun intruso", "È passato".
- **Gli schemi sono sempre leali**: ogni treno si ripete con un periodo da 1 a 6, la forma che doveva esserci è dimostrata da almeno due vagoni uguali, e quello che il giocatore ha visto quando decide indica l'intruso e nient'altro. Dal treno 7 l'intruso non salta all'occhio: il suo valore sbagliato c'è anche in altri vagoni. Mai il colore: solo forma, direzione della freccia, pallini, pieno o vuoto (`scripts/intruso_grammar.gd`).
- **Il QI**: ogni risposta giusta vale quanto il suo blocco (1, 2, 3, 4 punti su 60), il tempo non conta mai. I punti diventano un QI da 70 a 145 (100 = la media di chi fa il test per la prima volta) con la fascia: sotto la media (sotto 85), nella media, sopra la media (da 115), molto alto (da 130). **È una stima di gioco, non un test clinico**, e il gioco lo scrive sotto ogni risultato.
- Il record è il **miglior QI**. Niente CONTINUA. Dalla schermata del risultato si riparte solo con RIPROVA, dopo un secondo: un tocco sullo schermo non butta via il QI. L'interstitial, quando tocca, arriva dopo il risultato, uscendo.
- **ERRORI**: nel risultato di un test normale con almeno una risposta sbagliata, accanto a RIPROVA c'è ERRORI con il loro numero ("ERRORI 7"). Apre una pagina con un errore alla volta, nell'ordine del test: "TRENO 14 DI 24 · È PASSATO", il treno intero fermo in righe da 9 vagoni con i segni del test (la cornice rossa, l'intruso cerchiato, il fantasma tratteggiato sotto di lui) e ← 3 / 7 → per scorrerli. INDIETRO, il tasto Indietro ed Esc tornano al risultato com'era: niente nuova attesa, niente suono, niente pubblicità. La pagina vale fino al test dopo e non si salva. Nella sfida del giorno non c'è, né per il tentativo che conta né per le prove libere: i treni di oggi sono gli stessi per tutti fino a mezzanotte.

### SFIDA DEL GIORNO

- Il pulsante **SFIDA** nella schermata iniziale la accende (si riempie e mostra il numero della sfida, per esempio "SFIDA #12") e la spegne. Vale per la modalità scelta: ZIGZAG, TORRE, DINO o INTRUSO.
- **Lo stesso percorso per tutti**, per tutto il giorno: piattaforme, buchi e ostacoli escono da un seed ricavato dalla data e dalla modalità (`scripts/daily.gd`), uguale su ogni telefono e ogni schermo. A mezzanotte (ora del telefono) arriva la sfida nuova, anche con il gioco aperto: il numero avanza, il record di oggi riparte e una partita della sfida usa sempre il percorso del giorno in cui parte.
- **Un puntino su SFIDA** finché la sfida di oggi non è giocata, in nessuna modalità: sparisce quando una partita della sfida finisce (anche a 0 punti, anche lasciata con TERMINA o Indietro) o quando parte il tentativo di INTRUSO.
- **I giorni di fila**: i giorni consecutivi con almeno una sfida giocata, in qualunque modalità (una partita a cavallo della mezzanotte conta per il giorno in cui è partita). Un giorno saltato fa ripartire il conto. Con SFIDA accesa, da 2 giorni, la riga del record lo dice ("OGGI 42 · 4 GIORNI DI FILA"; in INTRUSO, dopo il tentativo, "QI DI OGGI 118 · 4 GIORNI DI FILA"). Non danno premi: niente gettoni né stili.
- Nel game over della sfida, sopra MODALITÀ/CONDIVIDI, una riga dice quando arriva la prossima e i giorni di fila ("Nuova sfida tra 6 h · 4 giorni di fila", "Nuova sfida pronta" dopo mezzanotte). A 3, 7 e 30 giorni la riga festeggia ("7 GIORNI DI FILA!") con il suono del record, al posto del suono della partita; se la partita è lasciata dalla pausa, lo dice la schermata iniziale.
- Si può riprovare quante volte si vuole: conta il **record di oggi** ("OGGI 42"), separato dal record normale. I record della sfida non sbloccano stili e non chiedono recensioni.
- **INTRUSO conta una volta sola**: stessi 24 treni per tutti, e vale solo il primo tentativo del giorno ("QI DI OGGI 118"), perché dopo ogni errore il gioco mostra la risposta. Il tentativo è usato appena parte, anche se l'app viene chiusa a metà; le prove dopo sono "PROVA LIBERA · NON CONTA" e si condividono come test normali. Il QI del primo tentativo vale anche come record. Sulla card c'è un indovinello fatto apposta, non uno dei treni di oggi.
- **Niente CONTINUA**, né con il video né con i gettoni: i punteggi restano confrontabili e nessun acquisto aiuta.
- **CONDIVIDI** manda l'immagine con "SFIDA #12 · ZIGZAG" e il testo "Sfida del giorno #12 su One More Tap: ho fatto 42 a ZIGZAG. Riesci a battermi?" (con "4 giorni di fila." da 2 giorni), con il link alla pagina del gioco. Chi la riceve, quel giorno, gioca lo stesso percorso.
- La sfida #1 è il giorno `FIRST_DAY` in cima a `scripts/daily.gd`: **va messo al giorno del lancio** (vedi [PUBBLICAZIONE.md](PUBBLICAZIONE.md#controllo-finale-prima-di-inviare)).

### AIR HOCKEY

- Si gioca **in squadra**, in due modi, sempre senza account:
  - **WI-FI**: con altri telefoni sulla stessa Wi-Fi (o sull'hotspot di uno di voi). Niente server, non serve Internet.
  - **ONLINE**: con amici ovunque siano, attraverso il [relay](server/README.md), un piccolo server da mettere online una volta (finché non c'è, le build di release mostrano solo WI-FI).
- **Lobby**: uno sceglie **CREA UNA LOBBY → WI-FI** oppure **→ ONLINE** e la ospita. Una lobby WI-FI gli altri la trovano in **LOBBY VICINE** e la toccano, oppure scrivono il suo **codice di 4 caratteri** (serve dove la ricerca automatica è bloccata, per esempio su iPhone). Una lobby ONLINE ha un **codice di 5 caratteri** da scrivere in **ENTRA**: **COPIA**, accanto al codice, prepara un invito da incollare in chat. Le lobby online non sono elencate da nessuna parte, quindi si gioca solo con chi riceve il codice. Il nome si sceglie nella stessa schermata e resta salvato.
- **Squadre**: BLU (porta in basso) contro ROSSI (porta in alto), **1 contro 1** o **2 contro 2**. Chi entra va nella squadra con meno giocatori; CAMBIA SQUADRA passa all'altra se c'è posto. Chi ha creato la lobby sceglie il formato e i gol per vincere (3, 5 o 7) e tocca INIZIA. **I posti vuoti li gioca la CPU**: si può giocare anche da soli contro la CPU, o in due contro due CPU.
- **Partita**: trascina la tua racchetta (quella col pallino bianco) nella tua metà campo. Ognuno vede la propria porta in basso. Dopo un gol il disco va a chi l'ha subito. **Regola dei 7 secondi**, come nel gioco vero: chi tiene il disco nella propria metà per 7 secondi lo cede agli avversari (un arco rosso intorno al disco avvisa). Vince chi arriva prima ai gol scelti; poi si può fare la **RIVINCITA**.
- Se un giocatore esce durante la partita al suo posto gioca la CPU; se esce chi ha creato la lobby, la lobby si chiude per tutti. Per uscire durante la partita ESCI va toccato due volte.
- I bot si possono battere: si spostano più piano di un dito (colpiscono forte solo da vicino), decidono qualche volta al secondo e vedono il disco con un attimo di ritardo. Nelle schermate delle lobby giocano tra loro sul tavolo dietro.
- Niente annunci, vite o record in AIR HOCKEY. Nella versione web c'è solo ONLINE (il browser non apre connessioni in rete locale); senza relay il pulsante rimanda all'app.

**Come funziona la rete** (`scripts/net.gd`): in WI-FI chi crea la lobby apre una partita ENet (porta UDP 47610) e ogni secondo la annuncia in broadcast (porta UDP 47611), così gli altri la vedono nell'elenco. ONLINE tutti si collegano al relay con un WebSocket (`scripts/relay_peer.gd`), che passa i pacchetti tra l'host e gli ospiti: il resto del codice non vede differenze. In entrambi i casi il telefono dell'host fa girare la partita vera e manda 30 aggiornamenti al secondo; gli altri mandano solo dove hanno il dito e intanto simulano la partita da sé, così la propria racchetta e i colpi rispondono subito, e le correzioni dell'host vengono ammorbidite. Prima di ogni altro messaggio i due telefoni si dicono la versione (`AUTH_HELLO` in `net.gd`, con l'autenticazione di `SceneMultiplayer`): chi entra con il codice o online con un'altra versione legge subito "Versione del gioco diversa", anche dopo un aggiornamento che cambia i messaggi. Nell'elenco LOBBY VICINE le lobby di un'altra versione non compaiono. Quando cambia quello che i telefoni si dicono va aumentato `Lobby.PROTOCOL`. Il codice di una lobby WI-FI contiene gli ultimi due numeri dell'indirizzo dell'host e un controllo contro gli errori di battitura; i primi due li aggiunge il telefono di chi entra. Su Android il preset ha già il permesso `CHANGE_WIFI_MULTICAST_STATE`, che serve a ricevere gli annunci; su iPhone vedi [PUBBLICAZIONE.md](PUBBLICAZIONE.md#5-app-store-ios). Dimensioni del tavolo, velocità e bot sono costanti in cima a `scripts/hockey.gd`; l'indirizzo del relay è `RELAY_URL` in cima a `scripts/net.gd` (vuoto: le build di debug usano un relay avviato sul computer con `npm start` in `server/`).

## Acquisti in-app

Si aprono da **STILI** nella schermata iniziale. La rarità indica il prezzo e quanto fa un oggetto, mai la fortuna: si compra sempre esattamente quello che si vede, niente casse a sorpresa. Tutto è estetico o comodità: i record restano confrontabili.

| Cosa | Prezzo | Note |
|---|---|---|
| **Colori** (il neon di tutte le modalità) | Comune gratis · Raro 0,99 € · Epico 1,99 € · Leggendario 3,99 € | NEON di base; GHIACCIO con 25 punti in ZIGZAG, DESERTO con 500 in DINO; TRAMONTO e ACIDO rari, ORO epico (luccica), ARCOBALENO leggendario (i colori scorrono) |
| **Pallina** (ZIGZAG e TORRE) | come sopra | CLASSICA di base; ANELLO con 25 punti in TORRE; DIAMANTE e PIXEL rari, COMETA epica (coda di luce), SUPERNOVA leggendaria (stella, scia di stelle, PERFETTO che esplodono con un suono in più) |
| **Rimuovi annunci** | 2,99 € | Niente più annunci né banner, e l'SDK di AdMob non parte più dall'avvio dopo. Niente vite: si gioca senza limiti. CONTINUA usa i gettoni: 10 in regalo con l'acquisto |
| **Gettoni** | 10 a 0,99 € · 30 a 1,99 € · 100 a 4,99 € | Un gettone = un CONTINUA senza video, per chiunque. Chi ha tolto gli annunci e li finisce, da CONTINUA arriva al negozio |
| **Collezione completa** | 9,99 € | Tutti gli stili a pagamento, anche quelli futuri, più Rimuovi annunci |

- Nel negozio toccare una scheda la prova subito sul gioco dietro, anche se non è tua; il pulsante grande dice cosa fare: USA, ACQUISTA con il prezzo dello store, BLOCCATO con il record che manca.
- I prezzi mostrati sono quelli dello store, nella valuta del giocatore. Quelli in `scripts/catalog.gd` servono solo come fasce da impostare negli store e per gli acquisti finti in editor.
- **RIPRISTINA** recupera gli acquisti fatti su un altro telefono o prima di reinstallare (Apple lo richiede). Gli oggetti comprati una volta tornano anche da soli all'avvio; i gettoni, come in tutti i giochi senza account, sono nel salvataggio del telefono. Su Android il backup automatico di Google copia il salvataggio (record, gettoni, vite), così una reinstallazione o un telefono nuovo ripristinato dal backup li ritrovano (`user_data_backup/allow` nel preset Android). Il backup si fa al massimo una volta al giorno: torna il salvataggio dell'ultimo backup, quindi quello che è cambiato dopo (gettoni comprati o spesi, il tentativo di oggi di INTRUSO) torna com'era allora.
- **Plugin**: [godot-iap](https://github.com/hyodotdev/openiap/tree/main/libraries/godot-iap) 4.2.0 (OpenIAP, licenza MIT) in `addons/godot-iap`, già attivo: Google Play Billing su Android, StoreKit 2 su iOS. Richiede iOS 17. Nell'editor l'Output mostra all'avvio tre righe rosse "No GDExtension library found…": sono normali, il plugin ha codice nativo solo per i telefoni. I prodotti da creare negli store sono in [PUBBLICAZIONE.md](PUBBLICAZIONE.md#7-acquisti-in-app).
- **Dall'editor (F5)** gli acquisti sono finti e vanno sempre a buon fine: si prova tutto il giro senza telefono. Nei test headless e su desktop esportato non c'è niente in vendita.
- Nessun server: un acquisto che lo store dà per pagato viene dato sul telefono. Per oggetti estetici e un salvataggio locale una verifica su server proteggerebbe poco.

## Annunci

Plugin [AdMob di Poing Studios](https://github.com/poingstudios/godot-admob-plugin) v5.1.0 in `addons/admob` (licenza MIT), già attivo.

- **Solo a gioco fermo**: mai durante una partita.
- **Interstitial**: appena finisce una partita, prima del pannello col punteggio. Al massimo uno ogni 3 partite e ogni 90 secondi (`scripts/ad_pacing.gd`). RIPROVA fa sempre ripartire subito.
- **Banner**: solo nella schermata iniziale (la scelta della modalità), in basso, con i pulsanti sollevati sopra di lui; sparisce appena parte la partita.
- **Video con premio**: CONTINUA nel game over (quando non hai gettoni) e RICARICA quando le vite sono finite.
- **Vite** (`scripts/lives.gd`): 5. Ogni partita ne usa una, CONTINUA no. Ne torna una ogni 15 minuti, oppure tutte con un video. Una partita persa nei primi 5 secondi restituisce la sua vita (`REFUND_TIME` in `game.gd`). Se finite le vite non c'è nessun video da guardare da almeno 30 secondi (senza connessione, o nessun annuncio disponibile: `Ads.NO_VIDEO_GRACE`), le vite non bloccano: la partita parte lo stesso, gratis, come promette il gioco offline. Chiudere un video a metà non aggira le vite: il prossimo ha 30 secondi per caricarsi. Esistono solo dove ci sono gli annunci: su desktop, nei test e per chi ha tolto gli annunci si gioca senza limiti.
- **Niente annunci** (né banner, né vite) per chi ha comprato Rimuovi annunci o la Collezione completa.
- **Consenso GDPR** con il modulo di Google (UMP) al primo avvio in UE. I pulsanti PRIVACY e CONSENSO stanno nei menu.
- **ID**: finché `LIVE_IDS` in `scripts/ads.gd` è vuoto, e sempre nelle build di debug, il gioco usa gli annunci di prova di Google.
- **Dove compaiono**: su telefono con il plugin nativo; dall'editor (F5) il plugin mostra annunci finti. Su desktop esportato e nei test headless gli annunci sono spenti e il gioco funziona come prima.

## Lingue

Tutti i testi del gioco stanno in `assets/i18n/strings.csv`: una riga per testo, una colonna per lingua (`en`, `it`, `es`, `pt`, `de`, `fr`). Il gioco usa la lingua del telefono (o del browser) se è una di queste, altrimenti l'inglese. Il portoghese è quello del Brasile, lo spagnolo è neutro (va bene anche per l'America Latina). Le scritte in maiuscolo usano il font Bungee: in tedesco niente `ß`, si scrive `SS`. I pulsanti hanno una larghezza fissa: una traduzione nuova va tenuta lunga circa come quella italiana o inglese.

- **Cambiare un testo**: modifica la cella nel CSV (anche con un foglio di calcolo, salvando in CSV UTF-8). Godot lo reimporta da solo.
- **Aggiungere una lingua**: aggiungi una colonna col codice della lingua (per esempio `es`), poi in *Project → Project Settings → Localization → Translations* aggiungi il file `strings.es.translation` che Godot crea accanto al CSV.
- **Provare l'altra lingua dall'editor**: *Project Settings → Internationalization → Locale → Test*, scrivi `en` o `it`. Vale solo quando avvii il gioco dall'editor.

## Musica

Brani da [Pixabay Music](https://pixabay.com/music/) e [OpenGameArt](https://opengameart.org/) in `assets/music`, uno dopo l'altro: un secondo e mezzo prima della fine il successivo entra in dissolvenza, e cambiando modalità una lista sfuma nell'altra (0,6 s). Una lista lasciata riprende dal brano e dal punto in cui era: DINO, ZIGZAG e di nuovo DINO ritrova lo stesso brano. Il brano successivo si carica in background, non nel fotogramma in cui serve. Anche il primo brano di ogni lista si carica in background all'avvio, e una lista lasciata tiene il suo brano in memoria: cambiare modalità non carica niente nel fotogramma del tocco. ZIGZAG, TORRE e INTRUSO (neon) suonano i brani con i bassi, DINO (pixel art) quelli 8-bit; ogni lista parte da un brano a caso, e passando tra ZIGZAG e TORRE il brano continua. Volume pieno durante la partita (in INTRUSO resta basso: è un test, per pensare), più basso nella schermata iniziale e nei pannelli, in pausa durante gli annunci e quando il gioco va in background. Il pulsante SUONO passa tra SUONO ON, SOLO EFFETTI (la musica no: per chi gioca con la propria musica, e gli effetti che danno il ritmo restano) e SUONO OFF; sotto, nei menu, VIBRA ON/OFF spegne la vibrazione. Le scelte restano salvate (`settings/music`, `settings/sfx`, `settings/vibrate`; un salvataggio vecchio con `muted` apre a suono spento). Musica ed effetti hanno due bus (`default_bus_layout.tres`: Music, SFX, e un limitatore sul Master).

| Brano | Autore | File | Modalità |
|---|---|---|---|
| [Speed Racing Bass Music](https://pixabay.com/music/future-bass-speed-racing-bass-music-561880/) | GR0ZA | `speed_racing_bass.ogg` | ZIGZAG, TORRE, INTRUSO |
| [Bass Heavy Deep Drop](https://pixabay.com/music/future-bass-bass-heavy-deep-drop-573882/) | alex-morgan | `bass_heavy_deep_drop.ogg` | ZIGZAG, TORRE, INTRUSO |
| [Electronic Future Beats](https://pixabay.com/music/future-bass-electronic-future-beats-fadeout-117997/) | QubeSounds | `electronic_future_beats.ogg` | ZIGZAG, TORRE, INTRUSO |
| [Arcade Game](https://pixabay.com/music/electronic-arcade-game-617542/) | AtlasAudio | `arcade_game.ogg` | ZIGZAG, TORRE, INTRUSO |
| [Spaceship. Arcade Shooter Game Background Soundtrack](https://pixabay.com/music/video-games-spaceship-arcade-shooter-game-background-soundtrack-318508/) | Serhii_Kliets | `spaceship_arcade_shooter.ogg` | ZIGZAG, TORRE, INTRUSO |
| [Short 8 bit background music for video mobile game. Old school](https://pixabay.com/music/video-games-short-8-bit-background-music-for-video-mobile-game-old-school-37sec-164704/) | White_Records | `retro_old_school.ogg` | DINO |
| [Background music for mobile casual video game](https://pixabay.com/music/video-games-background-music-for-mobile-casual-video-game-short-8-bit-music-164703/) | White_Records | `retro_casual.ogg` | DINO |
| [Level 1](https://opengameart.org/content/5-chiptunes-action) (5 Chiptunes, Action) | Juhani Junkala (SubspaceAudio), CC0 | `retro_action_level1.ogg` | DINO |
| [Level 2](https://opengameart.org/content/5-chiptunes-action) (5 Chiptunes, Action) | Juhani Junkala (SubspaceAudio), CC0 | `retro_action_level2.ogg` | DINO |
| [Stage 1](https://opengameart.org/content/4-chiptunes-adventure) (Chiptune Adventures) | Juhani Junkala (SubspaceAudio), CC0 | `retro_adventure_stage1.ogg` | DINO |
| [Stage 2](https://opengameart.org/content/4-chiptunes-adventure) (Chiptune Adventures) | Juhani Junkala (SubspaceAudio), CC0 | `retro_adventure_stage2.ogg` | DINO |

- **Licenza**: [Pixabay Content License](https://pixabay.com/service/license-summary/): gratis anche per uso commerciale e dentro un gioco, senza dover citare l'autore. Non si può rivendere o distribuire un brano da solo. I brani di OpenGameArt sono [CC0](https://creativecommons.org/publicdomain/zero/1.0/): pubblico dominio, senza condizioni (l'autore è citato lo stesso).
- **File**: gli MP3 di Pixabay (256 kbps, 22 MB in tutto) convertiti in OGG Vorbis (qualità 2, 8 MB), senza il silenzio all'inizio e alla fine e portati tutti allo stesso volume (-14 LUFS), così passando da un brano all'altro il volume non salta:
  ```
  ffmpeg -i brano.mp3 -map_metadata -1 -af "silenceremove=start_periods=1:start_threshold=-70dB,areverse,silenceremove=start_periods=1:start_threshold=-70dB,areverse,volume=XdB" -ar 44100 -c:a libvorbis -q:a 2 nome.ogg
  ```
  con X = -14 meno la loudness del brano (`ffmpeg -i brano.mp3 -af ebur128 -f null -`, riga "I:").
- **Aggiungere o togliere un brano**: il file in `assets/music` e il suo nome in `PLAYLISTS` in cima a `scripts/music.gd`. Sul web la musica usa la riproduzione *Stream* (impostata nel codice), gli effetti restano *Sample*. Quale lista suona ogni modalità è in `MODES` in `scripts/game.gd`; i volumi sono `RUN_DB` e `MENU_DB` in `scripts/music.gd`.
- **Video promozionali**: alcuni brani di Pixabay sono registrati su Content ID, quindi un trailer su YouTube con la musica del gioco può ricevere una segnalazione di copyright. Si contesta mostrando la licenza Pixabay; nel gioco non succede niente.

## Condivisione, recensioni, versione web

- **CONDIVIDI** (nel game over): crea un'immagine 1080 px della partita (il percorso, il punto dell'errore, la modalità o il numero della sfida del giorno, il punteggio, il record e "Riesci a battermi?") e apre il menu di condivisione del telefono, con un testo e il link alla pagina del gioco (`SITE_URL` in `scripts/social.gd`, cioè `docs/index.html` pubblicata con GitHub Pages). Su telefono usa il plugin [Share](https://github.com/godot-mobile-plugins/godot-share) v6.0 (`addons/SharePlugin`, iOS 16 o successivo), sul web il menu di condivisione del browser. Dove non si può condividere, il pulsante non compare.
- **Recensione**: dopo un nuovo record che batte quello precedente, a gioco fermo, il gioco chiede allo store di mostrare la sua finestra di recensione (plugin [In-App Review](https://github.com/godot-mobile-plugins/godot-inapp-review) v5.3, `addons/InappReviewPlugin`). Solo dopo almeno 15 partite, al massimo 3 volte e a 30 giorni di distanza (`scripts/review_pacing.gd`), mai subito dopo un interstitial e mai se il giocatore ha già ripreso a giocare. Google e Apple decidono poi se mostrarla davvero: la finestra compare solo nelle app scaricate dallo store, non nelle build di prova.
- **Versione web**: preset *Web* in `export_presets.cfg`, senza annunci e senza vite. Il negozio c'è ma non vende: gli stili gratis e quelli dei record si usano anche lì, gli altri rimandano all'app. Al posto del pulsante CONSENSO c'è SCARICA, che porta alla pagina del gioco. Come caricarla su itch.io: [PUBBLICAZIONE.md](PUBBLICAZIONE.md#8-versione-web-su-itchio).

I due plugin (licenza MIT) sono già nel progetto, con i file nativi per Android e iOS, e già attivi. Su desktop e nei test non vengono caricati.

## Prestazioni

- **30 fotogrammi al secondo nelle schermate ferme**: schermata iniziale, game over, risultato e pagina degli errori di INTRUSO, negozio, pausa, attesa delle vite, annunci e lobby di AIR HOCKEY. In partita, nel 3-2-1, in una partita di AIR HOCKEY e mentre il punteggio del game over conta e NUOVO RECORD salta (con le sue scintille), il gioco va alla frequenza dello schermo (fino a 120 Hz sugli iPhone). Si risparmiano batteria e calore. Mai sotto 30: il gioco limita ogni passo a 1/30 di secondo, quindi più in basso rallenterebbero i suoi orologi. I test, senza schermo, non hanno limite (`_frame_cap` in `scripts/game.gd`).
- **Un cambio di colore non ricostruisce i pulsanti**: ogni pulsante tiene i suoi stili e cambia solo i colori, con un solo aggiornamento, e si ricolora solo la schermata in vista; le altre prendono il colore quando si aprono. In partita nessun pulsante viene ridisegnato, anche con ARCOBALENO e ORO, i cui colori si muovono di continuo.
- **INTRUSO costruisce un test in pochi millisecondi**: il controllo che ogni treno sia leale lavora sui vagoni ridotti a numeri e legge ogni vista del treno una volta sola. Le sfide del giorno restano le stesse di prima: `tests/test_intruso.gd` fissa i treni di alcuni seed, quello di oggi compreso, e `tests/test_intruso_grammar.gd` confronta il controllo nuovo con quello vecchio (`tests/fairness_reference.gd`) su migliaia di treni.

## Struttura

| File | Ruolo |
|---|---|
| `scripts/run_rules.gd` | Base comune delle regole: tap, punteggio, caduta con motivo, un "continua" a partita |
| `scripts/track.gd` | Regole pure di ZIGZAG (nessun nodo): generazione, tap, caduta con motivo, punteggio. **Tutte le costanti di difficoltà sono in cima**, come negli altri due file di regole. |
| `scripts/tower.gd` | Regole pure di TORRE: rampa come linea dritta, buchi, salto, perfetti |
| `scripts/runner.gd` | Regole pure di DINO: fisica del salto, ostacoli sempre superabili, distanza |
| `scripts/intruso_grammar.gd` | INTRUSO, la grammatica: vagoni, letture di un treno (periodi da 1 a 6 con al massimo un vagone fuori), controllo che un treno sia leale, generatore |
| `scripts/intruso.gd` | Regole pure di INTRUSO: i 24 treni (stessa struttura in ogni test), tocco, esiti, fasi del treno, QI. **Le costanti da tarare sono in cima** |
| `scripts/hockey.gd` | Regole pure di AIR HOCKEY: tavolo, disco, racchette nella propria metà, gol, servizio, regola dei 7 secondi, bot, snapshot per la rete |
| `scripts/lobby.gd` | Regole pure delle lobby: squadre, posti, CPU nei posti vuoti, impostazioni, codice della lobby, annuncio in rete |
| `scripts/net.gd` | Unico file che apre connessioni: lobby ENet in Wi-Fi, ricerca in broadcast, lobby online sul relay, ingresso col codice, aggiornamenti della partita |
| `scripts/relay_peer.gd` | Il collegamento al relay: un `MultiplayerPeer` su WebSocket, così le lobby online funzionano come quelle in Wi-Fi |
| `scripts/hockey_game.gd` | Flusso di AIR HOCKEY: lobby vicine, lobby, partita, risultato, rivincita, input col dito |
| `scripts/hockey_view.gd` | Disegno di AIR HOCKEY: tavolo neon girato per chi difende la porta in alto, racchette, disco, punteggio |
| `scripts/lobby_panel.gd` | UI delle lobby: elenco, nome, codice, squadre, impostazioni, risultato |
| `scripts/mode_view.gd` | Base comune dei disegni: colore, area visibile, dove guarda la camera |
| `scripts/world_view.gd` | Disegno di ZIGZAG: griglia, percorso neon, pallina, scia, marker dell'errore |
| `scripts/tower_view.gd` | Disegno di TORRE: avvolge la rampa intorno a una torre pseudo-3D che gira |
| `scripts/runner_view.gd` | Disegno di DINO: sprite in pixel art (disegnati per questo gioco), terreno, nuvole |
| `scripts/intruso_view.gd` | Disegno di INTRUSO: nebbia, anello, treno, cornice rossa e fantasma dopo un errore |
| `scripts/wagon_art.gd` | Un vagone di INTRUSO disegnato in codice, uguale nel gioco e sulla card |
| `scripts/fx.gd` | Particelle e scritte che volano, per tutte le modalità |
| `scripts/game.gd` | Flusso: modalità, stati, input, camera, shake, vibrazione, salvataggio, continua, negozio, annunci tra le partite |
| `scripts/hud.gd` | UI costruita in codice: punteggio, combo, start con scelta della modalità, game over, pausa, continua, privacy |
| `scripts/shop_panel.gd` | UI del negozio: schede con rarità e prezzo, prova, acquisto, ripristino |
| `scripts/ui_kit.gd` | Mattoncini comuni della UI: colori, font, scritte, pulsanti (che tengono i loro stili e cambiano solo colore), pannelli; `on_press` per i pulsanti che agiscono alla pressione (su telefono Godot consegna un tocco due volte) |
| `scripts/ball_look.gd` | Disegno degli stili della pallina (scia e pallina), in ZIGZAG, TORRE e nel negozio |
| `scripts/sfx.gd` | Suoni sintetizzati all'avvio, nessun file audio |
| `scripts/music.gd` | Musica di sottofondo: una lista di brani per modalità, piena in partita, più bassa nei menu, in pausa durante gli annunci |
| `scripts/ads.gd` | Quello che il gioco sa degli annunci: ID, "c'è un video pronto?", interstitial quando è il momento, banner del menu |
| `scripts/admob_backend.gd` | Unico file che usa il plugin AdMob: consenso, avvio SDK, caricamento e visualizzazione |
| `scripts/ad_pacing.gd` | Regole pure su quando mostrare un interstitial |
| `scripts/lives.gd` | Regole pure delle vite: una a partita, ritorno col tempo, ricarica |
| `scripts/feel.gd` | La matematica condivisa del "feel": scossa che sfuma (trauma), schiacciamento che torna rotondo, quanto cresce una serie di PERFETTO, il rosso del pericolo che diventa bianco su un tema rosso |
| `scripts/pad_button.gd` | Pulsante che prende i tocchi un po' oltre quello che disegna: un tocco che lo manca di poco, o cade nello spazio tra due pulsanti, lo preme invece di far partire una partita |
| `default_bus_layout.tres` | I bus audio: Music, SFX e un limitatore sul Master |
| `scripts/save_file.gd` | Il salvataggio scritto in modo sicuro: prima un file temporaneo, riletto prima di prendere il posto del vecchio in un colpo solo (con il telefono pieno non tocca niente); il precedente, se è buono, resta come copia (`save.cfg.bak`); se il salvataggio è vuoto o tagliato si legge la copia, e quello rotto si mette da parte (`save.broken.cfg`) |
| `scripts/lives_view.gd` | Cuori disegnati in codice, col tempo che manca alla prossima vita |
| `scripts/iq_bar.gd` | La scala del QI sul risultato di INTRUSO, con le fasce e il record di prima |
| `scripts/riddle_strip.gd` | L'indovinello di INTRUSO sulla card da condividere |
| `scripts/review_strip.gd` | Un treno di INTRUSO fermo, per la pagina degli errori: righe da 9 vagoni, cornice rossa, intruso cerchiato, fantasma sotto |
| `scripts/review_panel.gd` | La pagina degli errori di INTRUSO: un errore alla volta, ← → per scorrerli, INDIETRO al risultato |
| `scripts/social.gd` | Condivisione (telefono e browser), richiesta di recensione, link alla pagina del gioco |
| `scripts/share_card.gd` | L'immagine da condividere: il mondo di gioco ridisegnato fuori schermo con punteggio e sfida |
| `scripts/review_pacing.gd` | Regole pure su quando chiedere una recensione |
| `scripts/goal.gd` | Regole pure del prossimo obiettivo nel game over: quanti punti mancano a un record vicino, lo stile che una modalità sblocca ancora |
| `assets/i18n/strings.csv` | Tutti i testi, in inglese e italiano |
| `scripts/catalog.gd` | Cosa c'è nel negozio: stili con rarità, colori di ogni palette, extra, ID dei prodotti, fasce di prezzo |
| `scripts/inventory.gd` | Regole pure di cosa possiedi e indossi: stili, gettoni, niente annunci, salvataggio |
| `scripts/daily.gd` | Regole pure della sfida del giorno: numero, seed del percorso per modalità e giorno, record di oggi, giorni di fila, numero del giorno e secondi a mezzanotte |
| `scripts/shop.gd` | Quello che il gioco sa degli acquisti: prezzi, compra, ripristina; acquisti finti in editor |
| `scripts/iap_backend.gd` | Unico file che usa il plugin godot-iap: connessione, prezzi, acquisti, ripristino |
| `tests/test_track.gd` | Test headless delle regole di ZIGZAG, compreso il "continua" |
| `tests/test_tower.gd` | Test headless delle regole di TORRE |
| `tests/test_runner.gd` | Test headless delle regole di DINO |
| `tests/test_intruso_grammar.gd` | Test headless della grammatica di INTRUSO: letture, treni leali, generatore, il controllo veloce uguale a quello di prima |
| `tests/fairness_reference.gd` | Il controllo dei treni leali com'era prima di essere velocizzato, solo per confrontarlo nei test |
| `tests/test_intruso.gd` | Test headless delle regole di INTRUSO: i 24 treni, i tocchi, gli esiti, il QI, gli errori di un test, gli stessi treni di sempre per alcuni seed |
| `tests/test_intruso_view.gd` | Test headless del disegno di INTRUSO: anello, posizioni, niente vagoni prima della partenza e in pausa, il treno fermo della pagina degli errori |
| `tests/test_intruso_flow.gd` | Test di INTRUSO nel gioco intero: un test fino al QI, risultato, sfida del giorno, condivisione, la pagina degli errori |
| `tests/test_feel.gd` | Test headless della matematica del feel: scossa liscia che sfuma, schiacciamento, serie, colore del pericolo |
| `tests/test_feel_flow.gd` | Il feel nel gioco intero: la caduta che si ferma un attimo, le serie, gli atterraggi, il pulsante di pausa e il 3-2-1, la fine della partita (suono dopo l'annuncio, record solo battendone uno vero, suoni del QI per fascia), il prossimo obiettivo nel game over |
| `tests/test_sfx.gd` | Test della scala dei PERFETTO: oltre la 13ª nota continua a muoversi, e sale più piano di volume |
| `tests/test_hit_areas.gd` | Le aree di tocco dei pulsanti: almeno 48 dp, mai sovrapposte, su tre forme di schermo; un tocco tra due pulsanti ne preme uno |
| `tests/test_settings.gd` | SUONO a tre stati, VIBRA, il salvataggio e i salvataggi vecchi con `muted` |
| `tests/test_music.gd` | La musica: i file delle liste, la dissolvenza, la ripresa di una lista, gli stati, nessun caricamento al cambio di modalità |
| `tests/test_perf.gd` | Quanto costano le cose, senza cronometro: i pulsanti ricolorati senza ricostruirli, solo la schermata in vista, il limite di fotogrammi per stato |
| `tests/test_game_flow.gd` | Test del gioco intero: il tasto Indietro di Android su ogni schermata, le vite con un finto backend degli annunci (`tests/fake_ads.gd`) |
| `tests/test_hockey.gd` | Test headless delle regole di AIR HOCKEY |
| `tests/test_lobby.gd` | Test headless delle lobby, dei codici e degli annunci in rete |
| `tests/test_relay_peer.gd` | Test headless del collegamento al relay; con il relay avviato, anche la prova completa |
| `tests/test_net.gd` | Due telefoni nello stesso test: la stessa versione entra, un'altra versione (`tests/other_version_net.gd`) sente "versione diversa", in WI-FI e, col relay avviato, online |
| `server/` | Il relay per AIR HOCKEY via Internet (Node.js), con i suoi test, il Dockerfile e la guida per metterlo online |
| `tests/test_ad_pacing.gd` | Test headless della frequenza degli annunci |
| `tests/test_lives.gd` | Test headless delle vite |
| `tests/test_save_file.gd` | Test headless del salvataggio: file vuoto o tagliato letto dalla copia, file rotto messo da parte, salvataggi di prima |
| `tests/test_review_pacing.gd` | Test headless di quando chiedere una recensione |
| `tests/test_shop.gd` | Test headless del negozio: catalogo, possesso, gettoni, salvataggio |
| `tests/test_daily.gd` | Test headless della sfida del giorno |
| `tests/test_goal.gd` | Test headless del prossimo obiettivo: quando un record è abbastanza vicino, il pareggio che non basta, lo stile ancora da sbloccare |
| `tests/test_daily_flow.gd` | Test della sfida del giorno nel gioco intero: il puntino, i giorni di fila, la mezzanotte, la riga del game over, i traguardi e la condivisione |
| `tests/test_iap_backend.gd` | Test headless del collegamento agli store, con un finto plugin (`tests/fake_iap.gd`, `tests/fake_iap_types.gd`) |
| `tests/test_ui_press.gd` | Test headless dei pulsanti che agiscono alla pressione (modalità, SFIDA, SUONO, negozio): un tocco li preme una volta sola |
| `tools/run_tests.sh` | Lancia tutti i test e legge anche i log, per gli errori che Godot non conta |
| `.github/workflows/tests.yml` | Su GitHub, a ogni push e pull request: i test del relay (Node) e tutti i test di Godot, con il relay avviato |
| `tools/make_icons.gd` | Rigenera le icone PNG da `assets/icons/*.svg` |
| `export_presets.cfg` | Preset Android (AAB), iOS e Web |
| `addons/SharePlugin`, `addons/InappReviewPlugin`, `addons/GMPShared`, `ios/plugins` | Plugin di condivisione e recensione (Android e iOS) |
| `docs/` | Pagina del gioco e informativa privacy, da pubblicare con GitHub Pages |
| `store/` | Testi, screenshot (italiano e inglese) e grafiche per le schede degli store |

Renderer **Compatibility** (OpenGL): massima compatibilità con Android economici. Viewport 720×1280 verticale, si estende sui telefoni più lunghi.

## Test

```
godot --headless --path . --script res://tests/test_track.gd
godot --headless --path . --script res://tests/test_tower.gd
godot --headless --path . --script res://tests/test_runner.gd
godot --headless --path . --script res://tests/test_hockey.gd
godot --headless --path . --script res://tests/test_lobby.gd
godot --headless --path . --script res://tests/test_relay_peer.gd
godot --headless --path . --script res://tests/test_net.gd
godot --headless --path . --script res://tests/test_ad_pacing.gd
godot --headless --path . --script res://tests/test_lives.gd
godot --headless --path . --script res://tests/test_save_file.gd
godot --headless --path . --script res://tests/test_review_pacing.gd
godot --headless --path . --script res://tests/test_shop.gd
godot --headless --path . --script res://tests/test_iap_backend.gd
godot --headless --path . --script res://tests/test_daily.gd
godot --headless --path . --script res://tests/test_goal.gd
godot --headless --path . --script res://tests/test_ui_press.gd
godot --headless --path . --script res://tests/test_intruso_grammar.gd
godot --headless --path . --script res://tests/test_intruso.gd
godot --headless --path . --script res://tests/test_intruso_view.gd
godot --headless --path . --script res://tests/test_intruso_flow.gd
godot --headless --path . --script res://tests/test_game_flow.gd
godot --headless --path . --script res://tests/test_feel.gd
godot --headless --path . --script res://tests/test_feel_flow.gd
godot --headless --path . --script res://tests/test_sfx.gd
godot --headless --path . --script res://tests/test_hit_areas.gd
godot --headless --path . --script res://tests/test_settings.gd
godot --headless --path . --script res://tests/test_music.gd
godot --headless --path . --script res://tests/test_perf.gd
```

Oppure tutti insieme: `tools/run_tests.sh` (o `tools/run_tests.sh /percorso/di/godot`). Fallisce anche quando un test scrive `SCRIPT ERROR` o non arriva a scrivere `all tests passed`: Godot esce con 0 dopo un errore di runtime, e l'errore ferma solo la funzione in cui succede, quindi i controlli dopo verrebbero saltati senza dirlo. Un test bloccato viene fermato dopo 5 minuti (`TEST_TIMEOUT` per cambiarli), dove c'è il comando `timeout`. Le parti che un test non ha potuto fare (per esempio le prove online senza il relay avviato) sono scritte sotto il suo `ok`.

Su GitHub gli stessi test partono da soli a ogni push e a ogni pull request (`.github/workflows/tests.yml`, scheda *Actions*): prima `npm test` in `server/`, poi il relay avviato e `tools/run_tests.sh` con Godot 4.7.1, così girano anche le prove online: lì `OMT_RELAY_REQUIRED=1`, e una prova online che non riesce a raggiungere il relay fallisce invece di essere saltata. Se qualcosa fallisce, GitHub lo segna in rosso sul commit e sulla pull request.

Controllano che un giocatore perfetto sopravviva su 60 percorsi diversi per modalità (in DINO fino alla velocità massima), che gli angoli restino sempre nello schermo, che dopo ogni buco ci sia rampa per reagire (anche nelle catene), che in TORRE e in DINO velocità, tempo per reagire e margine per saltare peggiorino sempre senza mai superare i limiti e senza essere mai più facili di prima (in DINO dai 300 punti in su), che un giocatore perfetto regga 400 secondi in entrambe, che ogni gruppo di cactus sia superabile con un margine, che "presto/tardi/non saltare" sia corretto, il conteggio dei perfetti e la rampa di difficoltà. In DINO anche l'inizio che insegna (il primo ostacolo è sempre un cactus piccolo, il margine parte da 0,22 s e torna alla curva normale entro 300 punti), il salto alla stessa altezza a ogni velocità e più rapido da 300 punti, la parabola che non cambia in aria, il salto prenotato e le catene alla velocità massima, la ripartenza dopo CONTINUA, i tempi per staccare per fascia di punteggio, che si stringono e non sono mai più larghi di prima, e l'uccello alto che nessun salto supera. Controllano anche che "continua" valga una volta sola, mantenga il punteggio e riparta piano, che gli interstitial rispettino le pause, che le vite si spendano, tornino col tempo senza superare il massimo e non si possano ottenere spostando l'orologio, e che la recensione si chieda solo dopo un record, non nelle prime partite e di rado. Per il negozio: che ogni prodotto abbia un ID valido e un prezzo, che gli stili si sblocchino coi record giusti, che i gettoni non si contino due volte e non vadano sotto zero, che i 10 gettoni in regalo arrivino una volta sola e che il salvataggio ignori dati strani. Per la sfida del giorno: che ogni modalità e ogni giorno abbiano un seed diverso e mai 0, che due telefoni con schermi diversi ricevano le stesse piattaforme, gli stessi buchi e gli stessi ostacoli (in DINO fino a 2400 punti, uccelli, gruppi da quattro e catene compresi), che il record di oggi salga solo con un punteggio più alto, non conti le partite iniziate ieri e riparta da zero il giorno dopo, i giorni di fila (il giorno dopo, lo stesso giorno, un giorno saltato, l'orologio indietro, una partita iniziata ieri, un salvataggio di prima), i secondi a mezzanotte e il salvataggio. Nel gioco intero (`test_daily_flow.gd`): il puntino (partita a 0 punti, TERMINA e Indietro, INTRUSO alla partenza, partita normale, salvataggio di prima, colore), la mezzanotte (durante una partita, sulla schermata iniziale, in AIR HOCKEY e nel negozio), i giorni di fila sulla riga del record e il loro posto sullo schermo in 6 lingue, la riga del game over (ore, minuti, pronta, sopra i pulsanti e sotto i risultati), i traguardi con un solo suono e la condivisione. Il collegamento agli store è provato contro un finto plugin: prezzi, acquisto, annullato, errore, pagamento approvato dopo, prodotto già posseduto, ripristino. Per AIR HOCKEY: che le racchette non escano dalla propria metà e non vadano più veloci del limite, che un disco a velocità massima non attraversi mai una racchetta, gol, pali e sponde, il servizio a chi ha subito il gol, la regola dei 7 secondi, che i telefoni ospiti lascino gol e servizi all'host, che gli snapshot arrivino interi e quelli rotti siano ignorati, che il bot pari la maggior parte dei tiri forti ma non tutti, e che due bot finiscano sempre una partita senza far uscire il disco dal tavolo. Per le lobby: squadre bilanciate, posti, cambio squadra, CPU nei posti vuoti, dati strani dalla rete scartati, nomi, indirizzo locale, codici (andata e ritorno, errori di battitura) e annunci in rete. Per il collegamento al relay: intestazione dei pacchetti, messaggi del relay, che l'host ascolti solo i suoi ospiti e gli ospiti solo l'host; con il relay avviato (`npm start` in `server/`) anche una prova vera: lobby, ingresso, pacchetti nei due sensi, codice sbagliato, host che esce (gli ospiti vengono lasciati andare subito), ospite che esce (quello che aveva appena mandato se ne va con lui). Il relay accetta al massimo 30 ingressi al minuto dallo stesso indirizzo: lanciando i test molte volte di fila la prova vera viene saltata e si riprova dopo un minuto. Per i pulsanti: che un tocco prema una volta sola SFIDA, SUONO, le modalità e, nel negozio, le schede e gli stili, che un clic del mouse funzioni ancora, e che due tocchi veloci premano due volte anche quando arrivano nello stesso frame. Per INTRUSO: che ogni treno generato sia leale (un solo intruso, dimostrato da due vagoni, indicato da quello che si è visto) su migliaia di treni, che l'intruso non si indovini dalla posizione, che ogni test abbia la stessa struttura e gli stessi punti "gratis" per chi non tocca mai, che i tempi per leggere non scendano sotto i minimi, che un giocatore perfetto faccia 145 e chi non tocca mai 70, che chi tocca a caso resti sotto 85, ogni esito e la tolleranza, che due dita diano una risposta sola, che il QI non scenda mai con una risposta giusta in più, e nel gioco intero che un tocco dopo l'ultimo treno non butti via il risultato, l'app aperta la prima volta su INTRUSO, il ritorno al game over di un'altra modalità, la pausa e la sfida del giorno (primo tentativo, app chiusa a metà, prove libere). Per la pagina degli errori: che siano i treni sbagliati nell'ordine del test (un treno non ancora giudicato non conta), che il treno fermo stia tutto nella sua striscia in righe da 9 senza vagoni sovrapposti, col fantasma sotto l'intruso, e che la striscia abbia sempre la stessa misura, la cornice sul vagone toccato (anche per un falso allarme, senza fantasma), il pulsante ERRORI accanto a RIPROVA e mai con 24 giuste, le pagine con ← →, Indietro ed Esc che tornano al risultato senza nuova attesa, un cambio degli annunci o del negozio con la pagina aperta, il conto di ogni test che è il suo, niente pagina nella sfida del giorno (nemmeno nelle prove libere) e i testi che entrano in 6 lingue. Nel gioco intero anche DINO aperta dal primo avvio (con la sua sfida del giorno, e con un salvataggio di prima a 2 giorni su 3), il NON SALTARE sul primo uccello alto (una volta sola, salvato, e che passa al prossimo se un CONTINUA libera la strada), il tasto Indietro di Android su ogni schermata, le vite quando manca il video (la partita parte gratis, ma chiudere un video a metà non basta) e la vita restituita per una partita persa subito. Per il salvataggio: che un file vuoto o tagliato venga letto dalla copia, che un file nuovo vuoto o senza la fine (il telefono pieno) non prenda mai il posto del salvataggio né della copia, che dopo un recupero la copia buona resti la copia, che un file rotto venga messo da parte senza essere sovrascritto, che i salvataggi di prima si carichino ancora e che il preset Android permetta il backup. Per il prossimo obiettivo (`test_goal.gd`): i punti che mancano a un record (il pareggio non basta), quando un record è abbastanza vicino da mostrarli, lo stile più vicino ancora da sbloccare; nel gioco intero (`test_feel_flow.gd`) l'obiettivo vicino e quello lontano, lo stile in grigio che resta grigio quando cambia il colore, niente sopra un NUOVO RECORD, il conto dopo un CONTINUA che ha fatto un record, la sfida del giorno, il ritorno dal negozio (l'obiettivo una volta sola), l'immagine da condividere senza l'obiettivo e i testi che entrano nello schermo in 6 lingue. Per le prestazioni (`test_perf.gd`), senza cronometro, perché i tempi su una macchina condivisa variano troppo: che un cambio di colore modifichi gli stili di un pulsante senza crearne di nuovi e con un solo aggiornamento, che ricolori solo la schermata in vista e che le altre prendano il colore quando si aprono (anche il game over dopo il negozio e le lobby di AIR HOCKEY), che in partita nessun pulsante si ridisegni, il limite di fotogrammi in ogni stato e nessun limite nei test. Per la musica: che un cambio di modalità non carichi niente nel fotogramma del tocco, che cambi veloci non chiedano due volte lo stesso brano e che all'uscita nessuna richiesta tenga un brano. `test_intruso_flow.gd` e `test_game_flow.gd` mettono da parte `user://save.cfg`, la sua copia e il file temporaneo, e li rimettono alla fine. Durano qualche secondo (AIR HOCKEY e INTRUSO un po' di più: giocano partite e test interi tra bot).

Il relay ha i suoi test, in Node.js: `npm test` in `server/` (stanze, codici, inoltro, rifiuti, limiti).

Per regolare la difficoltà di DINO ci sono due strumenti, fuori dai test: `godot --headless --path . --script res://tools/dino_windows.gd -- 200` stampa i tempi per saltare (le finestre) per fasce di punteggio, dai percorsi generati senza giocatore; `godot --headless --path . --script res://tools/dino_sim.gd -- 40 900 300 900` fa giocare un giocatore simulato (errore di 40 ms, reazione di 300 ms, partite fermate a 900 s) e stampa punteggi, durate e morti per fascia. I numeri sono di un bot, non di persone: legge sempre bene gli uccelli e non soffre la poca strada visibile ad alta velocità.

## Export su telefono

I preset Android (AAB firmato, build Gradle, permessi INTERNET, VIBRATE e CHANGE_WIFI_MULTICAST_STATE per AIR HOCKEY) e iOS (progetto Xcode, solo iPhone, iOS 17+, plugin di condivisione, recensione e acquisti attivi) sono già in `export_presets.cfg`. Strumenti da installare, chiavi di firma e invio agli store: **[PUBBLICAZIONE.md](PUBBLICAZIONE.md)**.

Prova veloce su Android: template di export, JDK 17 e Android SDK installati, *Project → Install Android Build Template*, telefono in debug USB, poi il pulsante Android in alto a destra nell'editor.

## Prossimi passi

1. Playtest su telefono vero: tarare `W_START`, `W_STEP`, `V_START`, `V_STEP`, `PERFECT_FRAC` in `track.gd`, le costanti in cima a `tower.gd` e `runner.gd`, più `REVIVE_SLOW`, la frequenza degli annunci in `ad_pacing.gd` e le vite in `lives.gd` (`MAX`, `REFILL_SECONDS`).
1. INTRUSO con persone vere, alla prima volta: il 100 di `IQ_CURVE` in cima a `intruso.gd` è tarato su un giocatore simulato (sbaglia il 15%, 35%, 55% e 70% dei treni nei blocchi 1-4: QI medio 97, mediana 100); con i risultati veri si sposta il punto 0,47. Da lì anche `SPEEDS`, `FOG`, `PITCH`, `GRACE` e i tempi di riscontro (un test dura in media 224 secondi con un giocatore perfetto).
2. Creare i prodotti negli store e provarli con un account di test ([PUBBLICAZIONE.md](PUBBLICAZIONE.md#7-acquisti-in-app)).
3. Skin del Dino nel negozio.
4. AIR HOCKEY con due o più telefoni veri, in Wi-Fi e online: tarare in cima a `hockey.gd` dimensioni, attrito e bot (`BOT_SPEED`, `BOT_STRIKE`, `BOT_THINK`, `BOT_EYES`).
5. Mettere online il relay e scriverne l'indirizzo in `RELAY_URL` ([server/README.md](server/README.md)).

Font: Bungee e Chakra Petch, licenza SIL Open Font License (file in `assets/fonts`). Musica: brani di Pixabay, licenza Pixabay Content License (elenco in [Musica](#musica)).
