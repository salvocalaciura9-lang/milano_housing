# Slide outline – "Where to better live in Milan: neighbourhood differentiation and the M4 creation case"

Struttura da riorganizzare: ogni slide ha titolo, 3–4 punti e (tra parentesi quadre) il materiale visivo suggerito.
Numeri presi da `output/paper_final/main.tex` (dati di main, indice 2015–2024, M4 a 500 m).
Le slide B1–B4 sono di riserva per le domande.

---

## 1. Where to better live in Milan
- Neighbourhood differentiation in rental affordability, 2015–2024
- The M4 metro line as a case study
- Group members, course, date
[Title slide; optional background: map of NILs]

## 2. Why rental affordability in Milan?
- Rising rents and protests have put housing access at the centre of public debate
- Rents in Milan have grown faster than incomes and wages (Bricocoli & Peverini 2024)
- A new metro line (M4, 2022–2024) opened in the middle of the period
- Question: where can a typical earner still afford to rent, and did the M4 change it?

## 3. Research questions
- RQ1: How has rental affordability evolved across Milan's neighbourhoods (NILs), 2015–2024?
- RQ2: In which neighbourhoods, and from when, does a standard rent exceed 40% of median net income?
- RQ3: Did the opening of the M4 raise rents in newly served areas?

## 4. Literature and contribution
- Rent-to-income ratios: transparent, comparable across space and time (Hulchanski 1995; OECD 2024)
- Closest precedent: Banca d'Italia (2026), OMI rents vs average net income at city level
- Transit and housing: capitalisation of accessibility, effects positive but modest and local (Zheng & Kahn 2013; McMillen & McDonald 2004); Daniele & Romito use OMI zones for Metro C in Rome
- Contribution: neighbourhood-level index over time + staggered DiD evaluation of the M4

## 5. Data
- Rents: OMI quotations (Agenzia delle Entrate), civil dwellings in normal condition, semesters 2014S2–2026S1
- Income: taxpayers by income class (ds531, MEF), tax years up to 2024
- Population and moves: municipal registers by NIL (DS205, ds27, cancellations by reason)
- Metro stations: coordinates and lines (ds535); M4 opening dates by section
[Table: sources × geography × years]

## 6. From OMI zones to neighbourhoods
- OMI zones and NILs do not nest: area weights from a ~28 m grid of points
- NIL rent = area-weighted mean of quoted zones; kept if quoted zones cover ≥ 80% of the NIL
- Zoning consistent from 2014S2 → index from 2015, first full year
- Sample: 75 NILs with rent in every year 2015–2024 (NILs < 500 residents excluded)
[Diagram: grid over two polygons, or small map]

## 7. The affordability index
- A = annual rent of a standard 60 m² flat / median net income of Milanese taxpayers
- Net income simulated from income classes: IRPEF, surcharges, employee credits and bonuses
- Same income in every NIL → describes where a median earner could rent, not residents' burden
- Out of reach if A > 40% (OECD housing cost overburden threshold)
[Formula on slide]

## 8. RQ1 – How many neighbourhoods are out of reach?
- 2015: 16 of 75 NILs (21%), home to 25% of residents
- Stable until 2022, then sharp rise: 2024: 27 NILs (36%), 43% of residents
- Rents +45% vs net income +24% (2015–2024); after 2022: rents +31%, income +9%
[Fig. 1: line chart of shares 2015–2024]

## 9. RQ2 – Where are they?
- Unaffordability concentrated in the centre and its first ring
- The red area spreads outwards between 2015 and 2024
- Periphery still below 40% but moving closer to the threshold
[Fig. 2: maps 2015 vs 2024, green–red]

## 10. Most and least affordable neighbourhoods (2024)
- Lower quartile (A ≤ 36%): all peripheral – Gratosoglio, Quarto Oggiaro, Baggio, Affori, Adriano…
- Upper quartile (A ≥ 46%): centre and first ring – Duomo (84%), Brera (82%), Guastalla, Porta Venezia, Isola, Navigli
- Even the cheapest quartile worsened: 23–30% in 2015 → 26–36% in 2024
[Table: top/bottom NILs, or highlight 5 + 5]

## 11. What can a median earner afford?
- One income, 60 m²: budget EUR 719/month → up to EUR 11.98/m², affordable in 48 of 75 NILs (59 in 2015)
- One income, 40 m²: up to EUR 17.97/m², excluded only from 4 central NILs
- Two incomes, 60 m²: up to EUR 23.95/m², excluded only from Duomo and Brera
- The problem hits one-income households seeking a family-size home
[Table: three scenarios, 2015 vs 2024]

## 12. RQ3 – The M4: who is treated?
- Three sections: Nov 2022, Jul 2023, Oct 2024 (staggered opening)
- Treated zone: ≥ 20% of its area within 500 m of a new M4 station and > 500 m from other lines
- 5 treated OMI zones (D12 from 2023S1; B13, B20, B21, D24 from 2025S1); section 2 serves no new zone
- Controls: 6 matched never-exposed zones (pre-metro rents, prices, growth, composition)
[Map: M4 over OMI zones coloured by role]

## 13. M4 – Design and inference
- Callaway–Sant'Anna DiD: each opening group compared only with never- or not-yet-treated zones
- Outcome: log OMI rent (= log rent-to-income, since income is common to all zones)
- Few treated zones → randomisation inference: 999 permutations of opening groups
- Identification: parallel trends, no anticipation, no spillovers to controls

## 14. M4 – Results
- Rents in served zones grew 4.6% less than in controls (p = 0.13): no increase
- 95% interval [−9.7%, +2.2%]: increases above ~2% ruled out; small decreases possible
- Event study: relative decline of served zones started before opening → not a causal fall
[Fig. 3: event study]

## 15. M4 – Robustness
- All 20 never-exposed controls: −4.0% (p = 0.24)
- Radius 800/1,000 m, thresholds 10%/30%: estimates between −1% and −6%
- Dropping one zone at a time, alternative timing, synthetic DiD: same conclusion
[Small table of estimates]

## 16. Limitations
- Index: quoted rents for a hypothetical dwelling, simulated individual income, area weights
- Level depends on tax assumptions (2024 share of residents 40–81%), timing and geography do not
- M4: only 5 treated zones, 3–7 post-opening semesters, power for effects of about ±9% only
- Served zones are central, controls peripheral: centre–periphery divergence may confound

## 17. Conclusions
- Affordability deteriorated sharply after 2022: 43% of residents in NILs out of reach in 2024
- Deterioration is citywide, not concentrated around the new M4 stations
- Policy: affordability measures at city level, especially for one-income households
- Next steps: longer post-opening period, contract-level rents, finer spatial data

---

## Backup slides (for questions)

### B1. Why a 500 m catchment?
- Close to median M4 inter-station distance (469 m), standard walking catchment
- With 800 m, fewer newly served zones and minimum detectable effect doubles (18% vs 9%)
- Results at 800 and 1,000 m reported: same conclusions

### B2. Why exclude NILs with fewer than 500 residents?
- Eight parks/non-residential NILs, 0.1% of the population
- Below 500 residents, per-1,000 rates are mostly noise
- Not binding for the affordability panel; threshold 1,000 gives virtually the same results

### B3. Why a 28 m grid?
- Fine relative to zones and NILs (≥ 250 points per NIL), tractable in Stata
- Reproduces official NIL areas: median error 0.0%, 76 of 88 NILs within ±1%

### B4. Alternative tax assumptions
- Employee (baseline), pensioner, self-employed, no credits, calibrated to taxes actually paid
- Calibrated scenario almost coincides with the baseline
- All scenarios: stable until 2022, sharp rise in 2023–2024
