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

## Do file di replica

`replication_paper.do` riunisce le parti dei moduli in `code/` che servono al paper (02, 03, 03b, 03c, 05, 07b, 10a, 18, 18b, 20, 19, 19b, 19e, 19g, 19h, `netinc_program.do`, `m4_programs.do`), con commenti in inglese su cosa fa ogni comando. Il codice delle stime è lo stesso dei moduli.

- Tutte le stime puntuali coincidono con il paper: affordability, ATT, TWFE, DiD classico, SDID con la sua inferenza.
- I numeri ottenuti per permutazione delle date di apertura possono differire di poco dal paper, per errore Monte Carlo: p-value di permutazione, IC esatto, valore critico sup-t, MDE, intervallo del leave-one-out.
  - Nei moduli originali l'ordine dei pareggi nei `sort` dipendeva da `c(sortseed)`, cioè da tutto ciò che era stato eseguito prima nella sessione. Le estrazioni del paper quindi non si possono ripetere identiche.
  - Il do file fissa l'ordine delle righe prima di ogni estrazione, quindi dà sempre gli stessi risultati. Per esempio il p principale è 0,142 contro 0,133 del paper, e l'IC esatto [−9,7%, +2,2%] non cambia.
  - Le conclusioni sono le stesse. La nota è anche nell'intestazione del do file.

- Va impostato solo `global ROOT` all'inizio del file.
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
