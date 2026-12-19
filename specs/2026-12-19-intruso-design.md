# INTRUSO: progetto della nuova modalità

Stato: **approvato** il 19 dicembre 2026; le modifiche fatte durante la costruzione sono nella storia del file. Dove una scelta l'ha fatta il proprietario del gioco è scritto *(deciso da te)*; dove l'ho fatta io, *(mia scelta)*, con il motivo. Tutto il resto è lasciato a chi costruisce (sezione 10).

## 1. Cos'è e perché

Il proprietario vuole migliorare il gioco con una modalità "di intelligenza", la più vicina a un test del QI, con un punteggio dato come in un test del QI vero *(deciso da te)*.

INTRUSO è un **test di 24 treni** *(deciso da te)*. Dall'alto scende un treno di vagoni neon. Ogni vagone porta una forma, e le forme seguono uno schema nascosto: si alternano, girano, aggiungono un pallino, eccetera. Un solo vagone rompe lo schema: è l'intruso. Lo tocchi quando passa nell'anello. In alcuni treni l'intruso non c'è, e allora la risposta giusta è non toccare. Dopo il treno 24 il gioco dà un **QI** sulla scala dei test veri (100 = media), calcolato da quante risposte sono giuste, con le più difficili che valgono di più.

È ragionamento induttivo, lo stesso delle serie di figure nei test di intelligenza: ricavare una regola dagli esempi e vedere cosa la viola. Resta un gioco *One More Tap*: un dito, un tocco ovunque, partite brevi, grafica neon, sfida del giorno, condivisione.

## 2. Obiettivi, non obiettivi, anti-obiettivi

**Obiettivi**
- Un test di circa 3-4 minuti che sembri un test vero: domande sempre più difficili, puoi sbagliare, alla fine un numero con la sua fascia.
- Un solo tocco ovunque, come le altre modalità. Non toccare è una risposta.
- A decidere deve essere il ragionamento, non i riflessi: tempi generosi, e il QI non dipende mai dalla velocità.
- Quando sbagli capisci subito perché: vedi l'intruso vero e il vagone che doveva esserci.
- La sfida del giorno è uguale per tutti, su ogni telefono e ogni schermo.
- Quasi nessuna parola durante il test: tutto con forme, perché ogni parola costa sei traduzioni.

**Non obiettivi** (per ora)
- Misurare un QI vero. Il numero è tarato a mano sulla scala giusta ed è dichiarato come stima di gioco (sezione 6).
- Classifiche online, account, server.
- Stili del negozio sbloccati dal QI.
- Un test adattivo che cambia domande secondo le risposte.
- Il colore come attributo dei vagoni: il colore del tema cambia durante la partita e con gli stili del negozio, e chi è daltonico deve giocare come gli altri.

**Anti-obiettivi** (fallirebbe anche se funzionasse)
- **Un treno ambiguo**, con due vagoni che potrebbero essere l'intruso o con uno schema diverso che spiega il treno in un altro modo. È il fallimento peggiore: il giocatore si sente trattato in modo ingiusto proprio dove il gioco promette intelligenza.
- Un QI che dipende dal dito: chi ragiona bene ma tocca lento non deve finire "sotto la media".
- Un tocco distratto dopo il treno 24 che butta via il risultato e fa partire un altro test.
- Una sfida del giorno più facile su un telefono più alto o più lento.
- Frasi da negozio come "migliora il tuo cervello" o "misura il tuo QI": promesse non vere, che le autorità hanno già punito in altri giochi di allenamento mentale.

## 3. Approcci considerati

**Com'è fatta una partita**
- A. Infinita come le altre modalità: si va avanti fino al primo errore e il QI viene dal punteggio. Costa meno e lascia uguali CONTINUA, vite e annunci, ma un errore di distrazione al terzo treno darebbe un QI bassissimo: come test non è credibile. Scartata.
- **B. Un test di 24 treni, con gli errori contati ma non fatali, e il QI alla fine.** *(deciso da te)*

**Dentro B: domande fisse o adattive**
- **Fisse e sempre più difficili, uguali per struttura in ogni test** *(mia scelta)*. È il modo dei test a serie di figure: tutti affrontano le stesse 24 domande in ordine di difficoltà e conta quante ne fai giuste. La sfida del giorno resta confrontabile (gli stessi 24 treni per tutti) e il calcolo del QI è semplice da tarare e da provare.
- Adattive, cioè più difficili dopo una risposta giusta e più facili dopo una sbagliata, come i test al computer. Sarebbero più vicine a un test professionale, ma nella sfida del giorno ognuno vedrebbe treni diversi e il calcolo andrebbe tarato su molti dati che non abbiamo. Scartata per ora.

**Dentro B: il treno**
- **Verticale, scende dall'alto verso un anello in basso** *(mia scelta)*. Sta nello schermo verticale, si vedono circa sei vagoni alla volta e usa lo stesso linguaggio di ZIGZAG, TORRE e DINO (la cosa da guardare arriva dall'alto, l'azione è al 72% dello schermo).
- Orizzontale, da destra a sinistra: in 720 pixel di larghezza starebbero solo quattro o cinque vagoni, troppo pochi per leggere uno schema lungo. Scartata, tranne che sulla card da condividere (sezione 7.8).

## 4. Come si gioca: quello che vede il giocatore

**Schermata iniziale.** Nella fila delle modalità c'è un quarto pulsante, INTRUSO, dopo DINO. È aperto da subito. Le regole, in tre righe:
- "Trova la forma che rompe lo schema."
- "Toccala quando passa nell'anello."
- "Nessun intruso? Non toccare."

Sotto c'è "RECORD QI 124", oppure "Scopri il tuo QI" se non hai ancora fatto un test. Prima del tocco di partenza non si vede nessun treno.

**Durante il test.** In alto c'è il numero del treno, "7/24", nessun punteggio e nessun record. A circa il 72% dello schermo c'è un anello neon. Il treno scende a velocità costante, compare in dissolvenza da una linea più in alto e passa dentro l'anello un vagone alla volta.
```
           7/24
         · · · ·        ← nebbia: qui compaiono i vagoni
          [ ▲ ]
          [ ▶ ]
          [ ▼ ]
          [ ◀ ]
          [ ▲ ]
        ( [ ▲ ] )       ← anello: qui andava ▶. Tocca ora!
          [ ▼ ]
          [ ◀ ]
```

**Dopo ogni treno**
- **Giusto:** un piccolo scoppio neon nell'anello, la scritta "GIUSTO", una nota che sale a ogni risposta giusta di fila, e il treno che vola via. Dura circa mezzo secondo.
- **Sbagliato:** il treno si ferma per circa un secondo e mezzo. Il vagone toccato (o l'intruso lasciato passare) ha una cornice rossa. L'intruso vero è cerchiato, e accanto c'è il **fantasma** tratteggiato del vagone che doveva esserci al suo posto. Una scritta breve dice cosa è successo (sezione 5.3), con un suono morbido diverso da quello del game over. Poi il treno vola via e arriva il successivo.

**Fine del test.** Dopo il treno 24 c'è una breve pausa ("calcolo") senza caduta, scossa o suono di morte, e poi la schermata del risultato:
```
        IL TUO QI
           118
   70 ▁▂▄▆█▆▄▂▁ 145
            ▲
     SOPRA LA MEDIA
    19 giuste su 24
     NUOVO RECORD
 Stima di gioco, non è un test clinico
  [ RIPROVA ]
  [ MODALITÀ ] [ CONDIVIDI ]
```
Toccare lo schermo qui non fa ripartire niente: solo il pulsante RIPROVA, che si attiva dopo circa un secondo, avvia un nuovo test.

**Sfida del giorno.** Con SFIDA accesa: gli stessi 24 treni per tutti, solo oggi, e **conta solo il primo tentativo** *(mia scelta, già proposta)*. Le prove dopo la prima si possono fare, ma sono "PROVA LIBERA · NON CONTA".

**Condivisione.** Un'immagine con "QI 118 · INTRUSO" e un treno da risolvere ("TROVI L'INTRUSO?"), più il testo con il link al gioco.

## 5. Regole del test

Tutto quello che segue vive nella classe delle regole (`Intruso`, sezione 7.1): logica pura, senza disegno, provabile headless. Le misure sono in unità di progetto (larghezza di progetto 390, come le altre modalità: `unit = larghezza / 390`).

### 5.1 Il treno, l'anello, la nebbia

- Ogni vagone è un riquadro di circa 40 unità con circa 10 unità di spazio tra un vagone e l'altro, quindi un **passo** di 50 unità (circa 92 pixel su 720). Con la nebbia a 360 unità, quando un vagone entra nell'anello se ne vedono interi 6 sopra (7 quando ne esce): abbastanza perché negli schemi di periodo 6 l'intruso possa stare anche nel secondo periodo con due testimoni in vista fin dal primo istante in cui si può toccare.
- L'anello è fisso. Il treno scende a velocità costante durante quel treno.
- **La nebbia rende la sfida uguale su ogni schermo.** I vagoni compaiono a una distanza fissa sopra l'anello, misurata in unità di progetto (360 unità), con una breve dissolvenza, e quelli passati spariscono a una distanza fissa sotto (170 unità). Così il tempo per leggere è lo stesso su uno schermo alto 1280 o 1560 pixel: i telefoni più alti vedono più sfondo, non più treno.
- Le posizioni e i tempi sono calcolati dalle regole in unità, mai dall'altezza dello schermo. È la vista che mette l'anello al 72% dello schermo e la nebbia sopra.

### 5.2 Il tocco

- In ogni momento, mentre il treno passa, **il vagone nell'anello è quello il cui centro è più vicino al centro dell'anello**, entro mezzo passo. Quindi c'è sempre al massimo un vagone nell'anello, e passando si cambia senza vuoti.
- Un tocco sceglie il vagone che è nell'anello in quel momento. **Il primo tocco che sceglie un vagone è la risposta del treno.** Gli altri tocchi su quel treno, i tocchi in contemporanea (due dita) e i tocchi durante il riscontro e la pausa tra due treni sono ignorati.
- Un tocco prima che il primo vagone arrivi all'anello non sceglie niente ed è ignorato, senza penalità.
- **Tolleranza in ritardo:** chi tocca reagisce sempre un po' tardi, e qui deve decidere il ragionamento. Per circa 0,12 secondi dopo che l'intruso ha lasciato l'anello, quando nell'anello c'è già il vagone successivo, un tocco conta ancora come intruso.
- Il tocco con cui parte il test, quello che riprende dalla pausa e i tocchi sul pulsante SUONO non sono mai risposte (oggi funziona già così).

### 5.3 Gli esiti di un treno

| Esito | Quando | Giusto? | Scritta |
|---|---|---|---|
| `hit` | Toccato l'intruso, anche dentro la tolleranza | sì | GIUSTO |
| `pass` | Nessun tocco in un treno senza intruso: giudicato quando l'ultimo vagone lascia l'anello | sì | GIUSTO |
| `early` | Toccato il vagone subito prima dell'intruso | no | TROPPO PRESTO |
| `late` | Toccato il vagone subito dopo l'intruso, dopo la tolleranza | no | TROPPO TARDI |
| `wrong` | Toccato un altro vagone, in un treno con l'intruso | no | NON ERA QUESTO |
| `false_alarm` | Toccato qualsiasi vagone in un treno senza intruso | no | NESSUN INTRUSO |
| `missed` | Nessun tocco finché il vagone dopo l'intruso non è uscito dall'anello. Se l'intruso è l'ultimo vagone: quando è uscito, più la tolleranza | no | È PASSATO |

TROPPO PRESTO e TROPPO TARDI esistono già nei testi (REASON_EARLY / REASON_LATE). Gli esiti sbagliati valgono tutti zero: la scritta serve solo a capire.

### 5.4 Le fasi di un treno

1. **Arrivo e risposta:** il treno scende. Accetta una risposta finché il vagone dopo l'intruso non è uscito dall'anello. Quindi `late` esiste per tutto il passaggio di quel vagone, dopo la tolleranza. Senza tocco, in quel momento il treno è `missed`. In un treno senza intruso la risposta resta aperta fino all'ultimo vagone, e senza tocco il treno è `pass`.
2. **Riscontro:** il treno si ferma dove si trova in quel momento, con l'intruso appena sotto l'anello e ben visibile. Dura circa 0,5 secondi se giusto e circa 1,6 secondi se sbagliato, con il fantasma visibile.
3. **Uscita:** il resto del treno vola via verso il basso in circa 0,3 secondi.
4. **Pausa:** circa 0,5 secondi di schermo vuoto, poi il treno successivo.

Dopo la risposta del treno 24 e il suo riscontro, il test finisce (sezione 7.2).

### 5.5 Gli schemi

**Attributi di un vagone** (mai il colore):
- **forma:** cerchio, quadrato, triangolo, rombo, esagono;
- **direzione:** solo per una forma a freccia, 4 direzioni a passi di 90°. Niente passi di 45°: avrebbero bisogno di treni troppo lunghi e su un telefono piccolo si leggono male *(mia scelta, dopo la revisione)*;
- **pallini:** da 0 a 4 dentro il vagone;
- **riempimento:** pieno o solo contorno.

**Famiglie di schemi**, ognuna con i suoi parametri: su quale attributo agisce, quali valori, che passo. Dentro un periodo i valori possono ripetersi: per esempio pieno, pieno, vuoto è un CICLO di 3 sul riempimento, che ha solo due valori.

| Famiglia | Esempio | Periodo |
|---|---|---|
| COSTANTE | ▲ ▲ ▲ ▲ | 1 |
| ALTERNANZA | ● ■ ● ■ | 2 |
| CICLO | ● ■ ▲ ● ■ ▲ | 3 o 4 |
| CONTEGGIO | 1 2 3 1 2 3 pallini (sale di uno e ricomincia) | 3 o 4 |
| ROTAZIONE | ▲ ▶ ▼ ◀ ▲ ▶ (la freccia gira sempre dello stesso passo, a destra o a sinistra) | 4 |
| RADDOPPIO | A A B B C C, ripetuto | 6 |
| SPECCHIO | A B C C B A, ripetuto | 6 |
| DOPPIO | due attributi ognuno con il suo schema, per esempio la forma fa un ciclo di 3 e il riempimento si alterna | 6 |

**L'intruso**
- Cambia **un solo attributo** rispetto al vagone atteso. Dove lo schema usa due attributi (DOPPIO), ne sbaglia uno solo dei due.
- **Dal treno 7 in poi non deve saltare all'occhio** *(mia scelta, dopo la revisione)*. Il suo valore sbagliato deve comparire anche in altri vagoni del treno, nello stesso attributo: per esempio un ■ fuori posto in un treno dove ■ c'è già. Così lo trovi solo se hai capito la regola, non con un'occhiata. Nei treni 1-6 un intruso che salta all'occhio è permesso, ed è quello che rende facile il primo blocco: in COSTANTE non c'è altro modo.

**Tutti gli schemi si ripetono.** Ogni famiglia della tabella è una sequenza che si ripete con un periodo da 1 a 6: la rotazione torna al punto di partenza dopo 4 vagoni, il conteggio ricomincia. Le regole che seguono valgono quindi allo stesso modo per tutte.

**Testimoni.** In ogni schema, **per ogni posizione del periodo ci sono almeno due vagoni regolari**. Quindi il vagone che doveva esserci al posto dell'intruso è dimostrato da almeno due altri vagoni nella stessa posizione. Con un solo testimone, due vagoni diversi nella stessa posizione sarebbero un pareggio: quale dei due è quello sbagliato? Ne segue anche che lo schema si vede almeno due volte per intero.

**Lo schema si vede.** L'intruso non è mai nei primi 3 vagoni né nel primo periodo dello schema: quando arriva all'anello hai già visto lo schema sotto e lo vedi continuare sopra.

**Intruso unico.**
- Conta come **un'altra lettura** del treno ogni ripetizione con un periodo da 1 a 6 che spiega tutti i vagoni tranne al massimo uno e ha almeno due testimoni per ogni posizione del suo periodo. Può spiegarli tutti, oppure lasciarne fuori uno che differisce in uno o più attributi. Comprende tutte le famiglie della grammatica con qualsiasi parametro, e anche letture che la grammatica non genera (per esempio un periodo di 5): è più severo, e quindi più sicuro.
- Il treno va scartato se un'altra lettura lascia fuori un vagone diverso dall'intruso vero, oppure se un'altra lettura spiega il treno senza lasciare fuori niente.
- Il controllo si fa **su quello che il giocatore ha visto quando decide**. Per ogni vagone, nel momento in cui è nell'anello, si guardano i vagoni dal primo fino a quelli visibili sopra l'anello. Sono circa 5, e il numero esatto viene dalla distanza della nebbia e dal passo.
  - L'intruso: quei vagoni devono indicare lui, e nessun altro.
  - Ogni altro vagone fino a quello dopo l'intruso, e ogni vagone dei treni senza intruso: quei vagoni non devono indicarlo come intruso.
- Il generatore scarta i treni che non vanno e ne genera altri, sempre dallo stesso seed, quindi in modo deterministico.
- Esempio: ▲▲▲▲■▲▲▲▲ resta valido. La lettura "ciclo di 4 (■▲▲▲) con il primo vagone fuori" non conta, perché per quel vagone ci sarebbe un solo testimone.

I vagoni regolari sono uguali al vagone atteso dallo schema, e il fantasma è il vagone atteso al posto dell'intruso.

### 5.6 La difficoltà lungo i 24 treni

**Ogni test ha la stessa struttura** *(mia scelta, dopo la revisione)*. Una tabella fissa di 24 caselle stabilisce, per ogni treno, la famiglia e gli attributi su cui può agire. Il seed sceglie solo i valori, l'attributo tra quelli ammessi, la lunghezza entro i limiti e la posizione dell'intruso. Così due test casuali hanno la stessa difficoltà, il QI di oggi si confronta con quello di ieri e la taratura del 100 vale per tutti i test. La tabella esatta la scrive chi costruisce, rispettando la tabella sotto.

Ordine di difficoltà delle famiglie: COSTANTE, ALTERNANZA, CICLO di 3, CICLO di 4 e CONTEGGIO, ROTAZIONE, ROTAZIONE con un secondo attributo, RADDOPPIO, SPECCHIO, DOPPIO. La difficoltà di una casella è il suo blocco, poi la famiglia: dentro un blocco le famiglie vanno dalla più facile alla più difficile, e nessun blocco comincia con una famiglia più facile di quella con cui comincia il blocco prima. Nell'ultimo blocco le famiglie già viste diventano più difficili, perché agiscono sui pallini o perché l'intruso sbaglia l'attributo meno evidente.

| Treni | Famiglie del blocco | Vagoni per treno | Velocità (unità/s, da tarare) | Peso |
|---|---|---|---|---|
| 1-6 | COSTANTE, ALTERNANZA, CICLO di 3 | 9 | circa 80 | 1 |
| 7-12 | CICLO di 3 e di 4 su forma o riempimento, CONTEGGIO, ROTAZIONE | 12-13 | circa 95 | 2 |
| 13-18 | ROTAZIONE con un secondo attributo che si alterna, RADDOPPIO, SPECCHIO | 16-17 | circa 110 | 3 |
| 19-24 | RADDOPPIO e SPECCHIO sui pallini, DOPPIO (anche con la rotazione) con l'intruso sull'attributo meno evidente | 16-17 | circa 120 | 4 |

- Le lunghezze servono ai testimoni e lasciano all'intruso almeno 6-10 posizioni possibili per treno, così non lo si indovina dalla posizione. Il passo può scendere un po' nei treni lunghi, purché i vagoni restino ben leggibili.
- **Treni senza intruso:** esattamente uno per blocco, in una posizione del blocco scelta dal seed. Nel primo blocco può essere solo il treno 5 o 6. Così chi non tocca mai prende sempre gli stessi punti "gratis", 1 + 2 + 3 + 4 = 10 su 60, con qualsiasi seed. C'è un piccolo vantaggio accettato: chi intuisce la regola sa che l'ultimo treno di un blocco senza ancora un treno vuoto non ha l'intruso. Il gioco non lo dice da nessuna parte.
- **Tempi minimi da rispettare a ogni treno**, controllati dai test:
  - nel treno 1, almeno 5 secondi da quando compare il primo vagone a quando l'intruso arriva all'anello;
  - in nessun treno meno di 3 secondi;
  - almeno 0,4 secondi con l'intruso dentro l'anello, oltre alla tolleranza.
- La difficoltà non scende mai da un treno al successivo: velocità, lunghezza e difficoltà della casella (blocco, poi famiglia) non calano.
- Un test intero dura circa 3-4 minuti (stima: circa 3,5).

### 5.7 Il QI

- Ogni treno ha il **peso** del suo blocco (1, 2, 3, 4), per un totale di 60.
- **Punteggio grezzo** = somma dei pesi dei treni giusti / 60, tra 0 e 1.
- **QI** = una curva crescente, a tratti dritta, fissata da quattro punti, arrotondata all'intero e tenuta tra 70 e 145. I valori sono quelli di partenza, da tarare nelle prove (sezione 9):

| Grezzo | QI |
|---|---|
| 0,25 o meno | 70 (circa il caso: chi non tocca mai prende sempre 10 su 60, cioè 0,17) |
| 0,47 | 100 (chi fa il test per la prima volta, in media: tarato su un giocatore simulato, che sbaglia il 15%, 35%, 55% e 70% dei treni nei blocchi 1-4; da verificare con persone vere) |
| 0,80 | 120 |
| 1,00 | 145 |

- **Fasce:** sotto 85 "sotto la media"; da 85 a 114 "nella media"; da 115 a 129 "sopra la media"; da 130 "molto alto".
- **Il tempo non entra mai nel QI**, né la velocità del tocco né le risposte di fila. Una serie di risposte giuste fa salire la nota, ma non vale punti.
- **Il 100 è tarato su chi fa il test per la prima volta**, come in un test vero *(mia scelta, dopo la revisione)*. Con la pratica il QI sale, e il record (il miglior QI) sale con lui, come i record delle altre modalità: è un gioco. Perché non si arrivi presto a 145 a memoria, l'ultimo blocco deve offrire molta varietà di valori e di attributi.
- **Proprietà da provare:** una risposta giusta in più non abbassa mai il QI, e lo alza se non è già al massimo. Tutte giuste dà 145. Il QI di chi non tocca mai, e quello medio di chi tocca a caso, restano chiaramente sotto 85. Tutti i valori sono tra 70 e 145.

## 6. Onestà sul QI *(mia scelta, già proposta)*

Un QI vero si ottiene confrontando il risultato con migliaia di persone già testate, e noi quei dati non li abbiamo. Il numero di INTRUSO usa la scala dei test veri ed è tarato a mano. Sotto il risultato compare sempre la riga "Stima di gioco, non è un test clinico", e una versione corta va anche sulla card da condividere. Nelle schede degli store: "mettiti alla prova", mai "misura il tuo QI" o "allena il cervello".

## 7. Come entra nel gioco

I punti del codice indicati qui sono stati mappati sul codice attuale. I numeri di riga sono indicativi.

### 7.1 Regole e vista: file nuovi

- **`scripts/intruso.gd`**, `class_name Intruso extends RunRules`. Contiene:
  - le costanti di taratura in cima, come nelle altre modalità;
  - `_init(p_width, p_seed)`, che genera **tutti i 24 treni subito**, in un ordine fisso di estrazioni dal proprio `RandomNumberGenerator` (seed 0 = casuale). Non dipende mai dall'altezza dello schermo, dal tempo o dai tocchi. Gli effetti puramente visivi usano un generatore diverso;
  - le classi interne `Wagon` (attributi) e `Train` (vagoni, indice dell'intruso o -1, vagone atteso/fantasma, famiglia, blocco, peso, velocità, esito, momento del tocco);
  - le fasi della sezione 5.4 dentro `update(delta)`, con fase e tempo esposti per la vista;
  - `tap()`, che restituisce l'esito o `{}`;
  - accessi pubblici per i test (velocità, tempo di lettura e peso per treno);
  - `results`, `correct`, `iq` e una funzione statica pura per il QI;
  - `can_revive()` e `revive()` che rispondono sempre `false`, così CONTINUA non compare mai.
  - `score` è il numero di treni giudicati (da 0 a 24) e cresce durante il test: serve al numero "7/24" e al colore del tema. Il QI sta in un campo a parte (`iq`), calcolato una volta sola alla fine.
  - Segnali nuovi: uno per ogni treno giudicato (esito, indice, se è giusto) e uno di **fine test**. Gli errori non usano mai `died`.
- **`scripts/intruso_view.gd`**, `IntrusoView extends ModeView`:
  - disegna anello, nebbia, vagoni, fantasma e segni d'errore leggendo le regole, con lo stile neon e i bagliori di `world_view.gd` e il colore del tema (`hue`), così gli stili colore del negozio valgono anche qui;
  - non disegna vagoni prima che il test parta, né durante la pausa (serve un campo nuovo, impostato da `game.gd`, per sapere che il gioco è in pausa);
  - ignora lo stile della pallina, come DINO;
  - la camera è ferma. `ball_position()` restituisce l'anello o il vagone giudicato, dove nascono scoppi e scritte;
  - `start_fall()` e `revive()` non fanno niente.

### 7.2 Flusso della partita (`scripts/game.gd`)

- Aggiungere la voce `"intruso"` dappertutto:
  - `MODES` con tutte le chiavi: `theme_every` 4, così il colore cambia ogni 4 treni e non tradisce se una risposta era giusta; `continue_min`, anche se non usato; la musica `"neon"`;
  - un segnale `"test": true`, così i rami nuovi controllano quello e non il nome;
  - il dizionario `best` (letterale), `views`, `_new_run` (un ramo vero: il ramo `_:` costruirebbe in silenzio uno ZIGZAG), `_stats()` (un ramo prima di `run as Track`, che altrimenti si rompe).
- **Fine del test:** un gestore nuovo entra in `DYING` come pausa "calcolo" (circa 0,8 secondi) **senza** `start_fall`, scossa, `sfx.die` e vibrazione lunga, e poi va in `_show_over`. Nessuno stato nuovo, così camera, musica e pausa funzionano come oggi.
- **Esito di un treno:**
  - giusto: scoppio neon, la scritta GIUSTO con `fx.float_text` all'anello, e `sfx.perfect(serie)` con la nota che sale;
  - sbagliato: un suono morbido nuovo (`sfx.wrong()`), una vibrazione breve, nessuna scossa della camera, che disturberebbe la lettura del treno successivo.
- **Risultato:** un aiuto unico per "il valore da confrontare" (il QI per INTRUSO, il punteggio per le altre), da usare per il record, la schermata, il testo condiviso e la card. `best["intruso"]` è il miglior QI: si salva come `best_intruso`, e al caricamento si accetta solo 0 o un valore tra 70 e 145.
- **Dalla schermata del risultato** non si riparte toccando lo schermo. Si riparte solo con RIPROVA, che agisce al rilascio e si attiva dopo circa 1 secondo.
- **Musica** *(mia scelta)*: la playlist `neon`, ma durante il test al volume del menu, più basso, per pensare meglio.
- **Pausa:** come oggi, più la vista che nasconde i vagoni.
- **Annunci** *(mia scelta)*: un test conta come una partita per il ritmo degli interstitial. Per INTRUSO l'interstitial, se tocca, compare **dopo** il risultato, quando il giocatore esce dalla schermata con RIPROVA o MODALITÀ, e non prima: il momento del QI non deve stare dietro una pubblicità.
- **Recensione:** come oggi (solo dopo aver battuto un record precedente), e in più solo con un QI di almeno 100, mai dopo un risultato deludente.
- **Vite:** come oggi, una per test, consumata alla partenza.

### 7.3 Interfaccia (`scripts/hud.gd`, `scripts/ui_kit.gd`)

- **Fila delle modalità:** 4 pulsanti da 160 pixel con il testo a 26, per 682 pixel in tutto (misurato). Serve una costante nuova solo per questa fila: `MODE_BUTTON_W` è usata anche da altri pulsanti e non va cambiata. Va aggiornato `tests/test_ui_press.gd`, che tocca i pulsanti per posizione.
- **Testi per INTRUSO:** voci per `MODE_NAMES`, `RULES` (3 righe sotto i 45 caratteri) e `REASONS` (con una chiave `"late"`, che `show_over` usa come ripiego).
- **In alto durante il test:** "7/24", con un'impostazione di testo nuova (`set_score` accetta solo numeri interi). Durante il test la riga del record è nascosta.
- **Schermata del risultato:** la stessa del game over, con un ramo per la modalità:
  - un titolo neon e non rosso, che va aggiunto al ricolore di `set_hue`;
  - il QI nel posto del punteggio;
  - una barra disegnata nuova (`IqBar`, sul modello di `lives_view.gd`): scala 70-145, zone delle fasce, segno del QI e piccolo segno del record precedente;
  - la fascia, "19 giuste su 24", il record o NUOVO RECORD e la riga di avvertenza;
  - nessun "oppure tocca lo schermo".

  La scatola finisce intorno a 900-930 pixel e c'è spazio (misurato).
- **Sfida del giorno, schermata iniziale:**
  - prima del tentativo: "Stessi 24 treni per tutti, solo oggi. Conta solo la prima prova!";
  - dopo: "QI DI OGGI 118 · le altre prove non contano";
  - se il tentativo è stato interrotto: "Prova di oggi già usata".
- **Simboli:** niente caratteri ✓ ✗ ● ○ □ ◇ come testo, perché i font non li hanno. I segni giusto e sbagliato, e i vagoni, si disegnano nel codice.

### 7.4 Sfida del giorno (`scripts/daily.gd`)

- Il seed c'è già: `Daily.seed_for("intruso", giorno)` è stabile e mai 0 (verificato).
- **Conta solo il primo tentativo**, solo per le modalità in una lista nuova (`FIRST_ONLY = ["intruso"]`). Le altre modalità tengono la regola di oggi, cioè vince il meglio di tutti i tentativi.
- Il tentativo si segna **quando il test parte** (`_start_run`) e si salva subito, anche dove non ci sono vite (desktop, web, senza annunci). Così chiudere l'app a metà non regala un tentativo nuovo dopo aver visto le risposte. Un tentativo interrotto vale come usato, senza QI.
- Si salva il **giorno** dell'ultimo tentativo (per esempio `daily/attempt_intruso = giorno`), non un sì o no che `visit()` cancella. Così spostare la data avanti e poi indietro non lo cancella. Va salvato e caricato anche senza punteggio.
- Il QI del primo tentativo è il risultato di oggi. Se è più alto, **aggiorna anche il record QI** *(mia scelta)*: è un test visto per la prima volta, quindi vale come gli altri.
- Le prove dopo la prima consumano una vita come sempre, non registrano niente e si condividono come test normali, non come "Sfida del giorno".
- Vanno aggiornati l'intestazione di `daily.gd`, il README (oggi dice "si può riprovare quante volte si vuole") e `tests/test_daily.gd`.

### 7.5 Suoni (`scripts/sfx.gd`)

- Un suono nuovo `wrong()`: due note brevi che scendono, morbide, diverse da `die()`.
- Giusto: `perfect(serie)`.
- Fine del test: `record()` se è un nuovo record QI, altrimenti `milestone()`.

### 7.6 Scena (`scenes/main.tscn`)

Un nodo `Intruso` (Node2D, script `intruso_view.gd`, nascosto all'inizio) **prima** di `Fx`, così scoppi e scritte stanno sopra i vagoni.

### 7.7 Testi (`assets/i18n/strings.csv`, 6 lingue)

Chiavi nuove, qui in italiano. Le altre lingue rispettano le larghezze misurate: nome entro circa 132 pixel di testo a Bungee 26, righe delle regole sotto i 45 caratteri, avvertenza a corpo 24 entro circa 600 pixel. In tedesco "SS" e non "ß".
- `MODE_INTRUSO`: INTRUSO. Gli altri nomi, *(mia scelta)* modificabili: en ODD ONE, es INTRUSO, pt INTRUSO, de ANDERS, fr INTRUS.
- `RULES_INTRUSO_1..3`: le tre righe della sezione 4.
- La sigla del QI cambia lingua per lingua: QI (it, fr, pt), IQ (en, de), CI (es).
- Altre chiavi:
  - titolo "IL TUO QI";
  - "RECORD QI %d" e "Scopri il tuo QI";
  - le 4 fasce;
  - l'avvertenza;
  - `STATS_INTRUSO` "%d giuste su %d";
  - le scritte dei riscontri (GIUSTO, NON ERA QUESTO, NESSUN INTRUSO, È PASSATO; TROPPO PRESTO e TROPPO TARDI esistono già);
  - i testi della sfida del giorno (sezione 7.3) e "PROVA LIBERA · NON CONTA";
  - il testo da condividere, normale e della sfida;
  - "TROVI L'INTRUSO?".
- Non riusare SHARE_TEXT, DAILY_SHARE_TEXT, DAILY_ON, DAILY_FIRST e DAILY_NEW_RECORD: parlano di punti, percorso e record del giorno.
- Dopo aver aggiunto chiavi va rifatto l'import (`godot --headless --path . --import`), e così dopo le nuove `class_name`: senza, i test e il gioco headless non le trovano (verificato).

### 7.8 Condivisione (`scripts/share_card.gd`, `scripts/social.gd`)

- **Testo:**
  - normale: "Ho fatto QI %d a INTRUSO su One More Tap (stima di gioco). Trovi l'intruso? %s";
  - sfida: "Sfida del giorno #%d su One More Tap: QI %d a INTRUSO. Riesci a fare meglio? %s".
- **Card:** QI grande, la riga "QI · INTRUSO" (nella sfida "SFIDA #12 · INTRUSO"), la frase "TROVI L'INTRUSO?" al posto della sfida di oggi e l'avvertenza corta.
- **L'indovinello** si disegna **dai dati**, in orizzontale, nel livello della card e non dal mondo, che in quel momento mostra l'ultimo treno. Mostra tutti i vagoni, senza fantasma né soluzione, e deve stare nella fascia chiara della card, tra il 58% e l'80% dell'altezza (circa 110 pixel per vagone su 1080).
- **Quale treno** *(mia scelta, dopo la revisione)*: un treno fatto apposta per la card. Lo genera lo stesso generatore, con le stesse regole e lo stesso controllo di unicità, fatto qui sul treno intero perché chi riceve la card lo vede tutto insieme. Ha al massimo 9 vagoni, uno schema di periodo al massimo 3 e la difficoltà del secondo blocco. I treni difficili del test non entrano in 9 vagoni, e un pezzo tagliato potrebbe diventare ambiguo. Il treno della card viene:
  - nella sfida del giorno, da un seed suo (per esempio `Daily.seed_for("intruso_card", giorno)`), così non regala una risposta della sfida di oggi;
  - in un test normale, da un generatore separato seminato dal seed del test, dopo i 24 treni, così non li cambia.

### 7.9 Cosa non cambia

- Vite, RICARICA, negozio e stili, AIR HOCKEY, DINO bloccata dalla serie di giorni.
- Nessuno stile si sblocca con il QI (`Catalog` non ha voci per INTRUSO).
- La frase del negozio "In tutte le modalità" per i colori resta vera, perché la vista usa il colore del tema.
- La frase "In ZIGZAG e TORRE" per le palline resta vera.

### 7.10 README

Una sezione `### INTRUSO` sotto "Regole":
- la meccanica, i 24 treni, gli esiti con le scritte e il fantasma;
- il QI, le fasce e l'avvertenza;
- il record = miglior QI e niente CONTINUA.

Poi:
- l'introduzione non deve più dire che tutte le modalità sono infinite;
- la sfida del giorno, con l'eccezione del primo tentativo;
- le righe della tabella dei file e il comando del nuovo test;
- le costanti da tarare in "Prossimi passi".

## 8. Test

Nuovo `tests/test_intruso.gd`, con la stessa struttura degli altri (precaricato per percorso, `_check`, "all tests passed"):
- **Treni:** sempre esattamente 24. Stesso seed = stessi treni, con larghezze diverse (320, 390, 720) e con sequenze di tocchi diverse. Seed diversi = treni diversi.
- **Ogni treno, su almeno 20 seed (meglio migliaia di treni):**
  - i vagoni regolari sono uguali all'atteso, il fantasma è uguale all'atteso e l'intruso sbaglia un solo attributo;
  - almeno due vagoni regolari per ogni posizione del periodo (testimoni), come da sezione 5.5;
  - l'intruso non è nei primi 3 vagoni né nel primo periodo;
  - dal treno 7 il valore sbagliato compare anche in altri vagoni;
  - **intruso unico** su quello che si vede quando decidi: per l'intruso e per ogni altro vagone, provato contro tutta la grammatica;
  - le posizioni dell'intruso, su molti seed, coprono almeno 6 posizioni diverse per casella.
- **Struttura:** la stessa tabella di famiglie per ogni seed; un treno senza intruso per blocco, mai tra i treni 1-4, quindi sempre 10 punti su 60 per chi non tocca mai; ogni famiglia compare; la difficoltà non cala lungo i treni; i tempi minimi della sezione 5.6 sono rispettati.
- **Treno della card:** al massimo 9 vagoni, periodo al massimo 3, unico sul treno intero, diverso dai 24 treni. Generarlo non cambia i 24 treni. Nella sfida del giorno è lo stesso per tutti.
- **Bot:**
  - un oracolo che tocca quando l'intruso è nell'anello fa 24 su 24 e QI 145 su ogni seed;
  - chi non tocca mai prende solo i treni senza intruso e resta sotto 85;
  - chi tocca sempre il primo vagone;
  - chi tocca a caso (con il suo seed) resta in media chiaramente sotto 90;
  - un bot per ogni esito (`hit`, `pass`, `early`, `late` oltre la tolleranza, `wrong`, `false_alarm`, `missed`), più un tocco in ritardo **dentro** la tolleranza che conta come giusto.
- **Tocchi:** il secondo tocco sullo stesso treno, i tocchi durante riscontro e pausa e il tocco prima della partenza sono ignorati. Due tocchi nello stesso frame danno una sola risposta. `can_revive()` e `revive()` sono sempre falsi.
- **QI:** entro i limiti, tutte giuste = 145, una giusta in più non lo abbassa mai, deterministico, fasce corrette ai bordi (84/85, 114/115, 129/130).
- **`tests/test_daily.gd`:** `"intruso"` nelle modalità; stessi 24 treni lo stesso giorno e diversi il giorno dopo. Primo tentativo:
  - viene salvato il primo, e un tentativo dopo più alto è ignorato;
  - il segno resta salvato anche senza QI;
  - un giorno nuovo lo libera;
  - la data spostata avanti e indietro non lo libera;
  - le altre modalità tengono la regola di oggi.

  Più il giro di salvataggio e caricamento.
- **`tests/test_ui_press.gd`:** la fila a 4 pulsanti; il pulsante INTRUSO agisce alla pressione e un tocco lo preme una volta sola, come gli altri della fila; RIPROVA del risultato agisce al rilascio, così lo stesso tocco non diventa la prima risposta del test.
- **Prova del gioco intero:** la scena principale headless per 600 frame senza errori, con INTRUSO come modalità salvata, anche senza `save.cfg`: oggi un `best` senza la chiave nuova si rompe all'avvio.

## 9. Taratura e prove

- I tempi, la lunghezza dei treni e i quattro punti della curva del QI sono costanti in cima a `scripts/intruso.gd`.
- **La taratura del "100"** è la parte più incerta. Prima un bot "giocatore medio" simulato (sbaglia gli schemi difficili con una probabilità che cresce con il blocco, e tocca con un ritardo realistico), poi prove vere con qualche persona **al primo test**. L'obiettivo è che chi fa il test per la prima volta stia in media tra 95 e 105 e che al primo test arrivare a 130 sia raro.
- Il gioco limita il frame a 1/30 di secondo (`game.gd`), quindi su un telefono molto lento il tempo di gioco scorre più piano e il test è un po' più facile. È accettato, ma va ricordato confrontando le sfide.

## 10. Lasciato a chi costruisce

- Le misure esatte entro i limiti della sezione 5: dimensioni, passo, velocità, tempi delle fasi, tolleranza.
- Come si disegnano le forme, la freccia, i pallini e il pieno e vuoto, purché ben leggibili su un telefono piccolo.
- Come è scritto il generatore e il controllo di unicità (anche a forza bruta: 24 treni sono pochi).
- Le traduzioni nelle altre 5 lingue, entro le larghezze.
- Il suono `wrong()` e le animazioni di uscita del treno.
- La barra del QI, purché si legga come una scala e non come una barra di caricamento.

## 11. Rischi

- **Ambiguità degli schemi**, il rischio principale. La coprono le regole di unicità e dei testimoni e i test, ma va guardata anche a occhio con molti treni generati: un'immagine con 50 treni per famiglia da sfogliare è un buon controllo.
- **Leggibilità** delle frecce e dei pallini su vagoni in movimento, su schermi piccoli, soprattutto nei treni lunghi con il passo più stretto.
- **Taratura del QI** senza dati veri: un numero tarato male sembra un insulto o un regalo.
- **Durata:** i treni lunghi degli ultimi blocchi, necessari per i testimoni, portano il test verso i 4 minuti. Oltre diventa pesante: se serve, si accorcia la nebbia o si alza un po' la velocità, senza scendere sotto i tempi minimi. Da provare.
- **Un cambio al generatore** cambia tutte le sfide del giorno future, come per le altre modalità (non c'è un numero di versione).
