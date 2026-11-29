# Paper finale: progetto LaTeX (template PNAS)

Contenuto della cartella:

| File | Cosa contiene |
|---|---|
| `main.tex` | paper completo, struttura IMRaD, classe `pnas-new`, `\templatetype{pnasresearcharticle}` |
| `references.bib` | bibliografia, stile numerico PNAS; le voci incomplete hanno una nota `TO COMPLETE` o `VERIFY` |
| `figures/` | Fig. 1 e 2 (dalla bozza Word del gruppo) e Fig. 3 (event study M4, `output/figures/m4_cs_event_rent_en.png`) |
| `significance_statement_DRAFT.txt` | bozza della Significance Statement richiesta dal template, da approvare |
| `RESOCONTO_MODIFICHE.md` | resoconto delle modifiche e dei punti aperti (non fa parte del paper) |
| `replication_paper.do` | do file unico di replica, da consegnare con il paper: rifà in ordine cronologico tutte le analisi del paper e dell'appendice (vedi sotto) |
| `milano_housing_replication.zip` | pacchetto di replica autonomo (1,3 MB): il do file, solo i dati che legge (`data/raw`, `data/geo`), `code/aux_geo_to_stata.py` e un `README.txt` in inglese. Basta scompattarlo, fare `cd` nella cartella e lanciare il do file. Testato da una copia estratta |

## Do file di replica

`replication_paper.do` riunisce le parti dei moduli in `code/` che servono al paper (02, 03, 07b, 10a, 18, 18b, 19, 19b, 19e, 19g, 19h, `netinc_program.do`, `m4_programs.do`), con commenti in inglese su cosa fa ogni comando. Il codice delle stime è lo stesso dei moduli.

- **L'analisi sull'out-migration della M4 è stata tolta**, come dall'appendice. Dal do file sono stati tolti:
  - i dati sulle partenze (DS1600, DS1956);
  - la composizione dei NIL (DS27, DS1440, DS141, DS1943) e l'istruzione 2011, che servivano solo al matching dei NIL;
  - il pannello NIL;
  - le stime (5)-(6) e le relative varianti, i calcoli di potenza e la stima con riferimento g−2.
- I moduli originali 03b, 03c, 05 e 20 restano in `code/`, ma il do file non li usa più. Senza quei calcoli di potenza, il leave-one-out ora riparte dal seed fisso, come le altre sezioni.

- Tutte le stime puntuali coincidono con il paper: affordability, ATT, TWFE, DiD classico, SDID con la sua inferenza.
- I numeri ottenuti per permutazione delle date di apertura possono differire di poco dal paper, per errore Monte Carlo: p-value di permutazione, IC esatto, valore critico sup-t, MDE, intervallo del leave-one-out.
  - Nei moduli originali l'ordine dei pareggi nei `sort` dipendeva da `c(sortseed)`, cioè da tutto ciò che era stato eseguito prima nella sessione. Le estrazioni del paper quindi non si possono ripetere identiche.
  - Il do file fissa l'ordine delle righe prima di ogni estrazione, quindi dà sempre gli stessi risultati. Per esempio il p principale è 0,142 contro 0,133 del paper, e l'IC esatto [−9,7%, +2,2%] non cambia.
  - Le conclusioni sono le stesse. La nota è anche nell'intestazione del do file.

- **Come lo usa chi riceve il paper:**
  1. Scarica la repository: da GitHub con Code > Download ZIP e poi la scompatta, oppure con `git clone`. Dentro c'è tutto: dati, codice e do file.
  2. In Stata va nella cartella e lancia il file:
     ```
     cd "<cartella della repository>"
     do "output/paper_final/replication_paper.do"
     ```
  - Non deve modificare nulla: `global ROOT` è vuota e il file trova da solo la cartella del progetto, partendo dalla directory di lavoro di Stata o dalle due cartelle sopra. In alternativa si può scrivere il percorso in `global ROOT`.
  - Testato su una copia pulita della repository: girano tutti i passi e le stime puntuali coincidono.
- La repository è privata. Chi deve replicare l'analisi deve avere accesso alla repository (come collaboratore, oppure con la repository resa pubblica) o ricevere lo ZIP della repository insieme al paper.
- Legge `data/raw` e `data/geo` senza modificarli. Scrive tutto in `output/replication/` (`work/`, `tables/`, `figures/`, `replication.log`), quindi non tocca i file della pipeline originale.
- `tables/paper_numbers.csv` elenca ogni numero citato nel testo con il passo del do file che lo produce.
- Requisiti: Stata 16 o successivo e i pacchetti SSC `geoinpoly`, `spmap` e `sdid` (installati se mancano). Con tutte le permutazioni impiega circa 20-25 minuti. Con `global QUICK 1` gira in circa 4 minuti, ma p-value e intervalli cambiano un po'.

## Come compilare su Overleaf

I file di classe ufficiali (`pnas-new.cls`, `pnasresearcharticle.sty`, `pnas-new.bst`, `widetext.sty`, loghi) non sono inclusi: si ottengono solo aprendo il template ufficiale.

1. Apri il template ufficiale PNAS 2025 e clicca "Open as Template":
   https://www.overleaf.com/latex/templates/template-for-preparing-your-research-report-submission-to-pnas-using-overleaf-2025/whbdryzwztnd
2. Nel progetto creato carica `main.tex`, `references.bib` e la cartella `figures/`.
3. Dal menu di Overleaf imposta `main.tex` come file principale (il template usa `Research_report.tex`). Puoi cancellare il vecchio file principale, `pnas-sample.bib` e le immagini della rana.
4. Compila con pdfLaTeX (il default del template).

Il documento non è stato compilato in locale perché su questo computer non c'è una distribuzione LaTeX. Ho controllato la struttura con uno script:
- ambienti e parentesi bilanciati;
- nessun riferimento indefinito;
- tutte le citazioni presenti nel `.bib`;
- figure presenti;
- Abstract e Literature Review identici alla bozza.
