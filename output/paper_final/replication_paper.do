*==============================================================================*
*  REPLICATION FILE
*  "Where to better live in Milan: neighbourhood differentiation and the M4
*   creation case"
*  S. Calaciura, M. Colombo, F. Leaci, S. Pangher, Y. Yildiz
*
*  This single do-file reproduces, step by step and in the order of the
*  analysis, every number, table and figure reported in the paper and in its
*  Appendix (Supporting Information). It is assembled from the modules used
*  during the project (code/02, 03, 03b, 03c, 05, 07b, 10a, 18, 18b, 20, 19,
*  19b, 19e, 19g, 19h and the program files netinc_program.do and
*  m4_programs.do), keeping only the parts that feed the paper. The estimation
*  code is the same as in those modules. Permutation draws are made fully
*  reproducible here (fixed seed and fixed row order before every draw, see
*  C0), so running this file always gives the same p-values and intervals.
*
*  NOTE ON PERMUTATION-BASED NUMBERS
*  All point estimates (affordability index, ATTs, TWFE, classic DiD, SDID
*  and its bootstrap/placebo inference) are identical to the paper. The
*  numbers obtained by random permutation of station opening dates (C2-C7:
*  permutation p-values, exact CI by inversion, sup-t critical value, MDE,
*  leave-one-out range) are Monte Carlo quantities. In the project modules
*  Stata broke sort ties with c(sortseed), which depends on every sort run
*  earlier in the session, so the draws behind the paper cannot be repeated
*  exactly. This file fixes the row order before each draw: it reproduces
*  the paper's numbers up to Monte Carlo error (e.g. main p = 0.142 here vs
*  0.133 in the paper; the exact CI [-9.7%, +2.2%] is unchanged) and every
*  conclusion is the same. tables/paper_numbers.csv lists the values this
*  file produces.
*
*  HOW TO RUN
*   1. Download the repository (GitHub: Code > Download ZIP, then unzip; or
*      git clone). Everything needed is inside: data/, code/ and this file.
*   2. In Stata, move to the repository folder and run the file:
*        cd "<path of the repository>"
*        do "output/paper_final/replication_paper.do"
*      ROOT is then detected automatically (see 0.1); alternatively write the
*      path in global ROOT below.
*   Requirements: Stata 16 or later (frames); SSC packages geoinpoly, spmap
*   and sdid (installed below if missing). Tested with StataNow 19.5 SE and
*   sdid 2.0.6. Running time with the full number of permutations: about
*   20-25 minutes (set QUICK = 1 below for a 4-minute check with fewer
*   permutations; p-values and intervals then differ slightly).
*
*  INPUTS (never modified)
*   data/raw  Comune di Milano open data and OMI quotations (CSV)
*   data/geo  boundaries: CAP polygons (shapefile, used only as the municipal
*             boundary for the point grid), OMI zones 2025, NILs (current and
*             2012) converted from GeoJSON to CSV by code/aux_geo_to_stata.py
*  OUTPUTS (all in output/replication)
*   work/     intermediate .dta files
*   tables/   one CSV per table of the paper, plus paper_numbers.csv with all
*             the numbers quoted in the text and where they come from
*   figures/  Figs. 1-3
*   replication.log
*
*  CONTENTS (chronological order of the analysis)
*   0. Setup: paths, parameters, packages, general helper programs
*   PART A - DATA
*    A1. OMI quotations (rents and sale prices by zone and semester)
*    A2. Population registry by NIL (DS205)
*    A3. Registered departures by reason (DS1600, DS1956, DS1596, DS1954)
*    A4. Resident composition by NIL (DS27, DS1440, DS141, DS1943)
*    A5. Geography: regular grid of points (~28 m) assigned to polygons
*    A6. Education 2011 brought to current NIL boundaries
*   PART B - AFFORDABILITY INDEX (Methods: Eqs. 1-3; Results; Appendix)
*    B1. Median gross and net income of Milanese taxpayers (Eq. 2)
*    B2. OMI rents mapped to NILs with grid weights (Eq. 1)
*    B3. Affordability index by NIL and year (Eq. 3)
*    B4. Results: Fig. 1, Fig. 2, Table 1, Table S (first and last decile)
*    B5. Alternative tax assumptions (Appendix table on tax assumptions)
*   PART C - M4 DIFFERENCE-IN-DIFFERENCES (Eqs. 4-8; Results; Appendix)
*    C0. Estimation programs (Callaway-Sant'Anna, permutations, power, SDID)
*    C1. Treatment, matched controls and panels (zones and NILs)
*    C2. Main estimates: control groups, TWFE, other outcomes
*    C3. Event study, permutation bands, exact CI (Fig. 3)
*    C4. Statistical power (minimum detectable effect, Eq. 8)
*    C5. Leave one treated zone out
*    C6. Treatment definition: catchment 800/1,000 m, threshold 10%/30%
*    C7. Reference period g-2 and treatment from the opening semester
*    C8. Synthetic difference-in-differences
*    C9. Opening dates and treated zones (Appendix timing table)
*   D. Summary of the numbers quoted in the paper
*==============================================================================*

version 16
clear all
set more off
set varabbrev off
set linesize 160

*------------------------------------------------------------------------------*
* 0. SETUP
*------------------------------------------------------------------------------*
* --- 0.1 Paths ---
* ROOT is the local copy of the project repository (the folder that contains
* data/ and code/). Left empty, it is found automatically: the file looks for
* data/raw in the current working directory and in the two folders above it,
* so it works when Stata's working directory is the repository folder or
* output/paper_final. Otherwise write the path here, e.g.
*   global ROOT "C:/Users/you/Downloads/milano_housing"
global ROOT ""

if `"$ROOT"' == "" {
    local start `"`c(pwd)'"'
    foreach cand in "." ".." "../.." {
        if `"$ROOT"' == "" {
            capture confirm file "`cand'/data/raw/ds205_dati_quartieri_2011_2024_.csv"
            if !_rc {
                quietly cd "`cand'"
                global ROOT = subinstr(c(pwd), "\", "/", .)
            }
        }
    }
    quietly cd `"`start'"'
    if `"$ROOT"' == "" {
        di as err "Project folder not found from the working directory `start'."
        di as err "Run  cd <path of the repository>  first, or set global ROOT above."
        exit 601
    }
}
capture confirm file "$ROOT/data/raw/ds205_dati_quartieri_2011_2024_.csv"
if _rc {
    di as err "ROOT = $ROOT does not contain data/raw: check the path."
    exit 601
}
di as txt "Project folder (ROOT): $ROOT"

global CODE "$ROOT/code"                 // only for code/aux_geo_to_stata.py
global RAW  "$ROOT/data/raw"             // original CSV files
global GEO  "$ROOT/data/geo"             // boundaries
global OUT  "$ROOT/output/replication"   // everything produced by this file
global WORK "$OUT/work"
global TAB  "$OUT/tables"
global FIG  "$OUT/figures"
foreach d in "$ROOT/output" "$OUT" "$WORK" "$TAB" "$FIG" {
    capture mkdir "`d'"
}

* --- 0.2 Parameters (fixed before looking at the results) ---
global SEED      20261119  // seed of all permutation tests
global SMALL_NIL 500       // NILs with fewer residents in 2019 are excluded
global COV       0.80      // minimum share of a NIL/zone covered by quoted OMI zones
global THR       0.40      // OECD overburden threshold (rent > 40% of net income)
global Y0        2015      // first year of the index (first full year of the current OMI zoning)
global Y1        2024      // last tax year with income data
global M4_RADIUS 500       // walking catchment around M4 stations (m)
global M4_TREAT  0.20      // exposure threshold: share of the zone newly served
global M4_TLAST  2026      // last OMI semester (2026 = 2026S1)
global QUICK     0         // 1 = fast check with few permutations (results differ from the paper)

if $QUICK {
    global P_MAIN  99      // permutations, main specifications
    global P_VAR   99      // permutations, catchment and threshold variants
    global SD_REPS 50      // placebo replications of synthetic DiD
}
else {
    global P_MAIN  999
    global P_VAR   499
    global SD_REPS 500
}

* --- 0.3 Packages ---
foreach p in geoinpoly spmap sdid {
    capture which `p'
    if _rc {
        di as txt "Installing `p' from SSC..."
        ssc install `p', replace
    }
}

capture log close _all
log using "$OUT/replication.log", replace text name(repl)
di as txt "Start: `c(current_date)' `c(current_time)' - Stata `c(stata_version)'"

* --- 0.4 General helper programs ---
* imp_csv: imports a CSV with all columns as text (tries ";" and then ",")
capture program drop imp_csv
program define imp_csv
    syntax using/
    import delimited using `"`using'"', delimiters(";") varnames(1) ///
        stringcols(_all) encoding("utf-8") bindquote(strict) clear
    if c(k) <= 1 {
        import delimited using `"`using'"', delimiters(",") varnames(1) ///
            stringcols(_all) encoding("utf-8") bindquote(strict) clear
    }
    di as txt "  imported " as res `"`using'"' as txt ": " c(N) " rows, " c(k) " columns"
end

* tonum: converts text to numbers (decimal comma, thousands separators, N.D.)
capture program drop tonum
program define tonum
    syntax varlist
    foreach v of local varlist {
        capture confirm string variable `v'
        if _rc continue
        quietly {
            replace `v' = ustrtrim(`v')
            replace `v' = "" if inlist(upper(`v'), "N.D.", "N.D", "ND", "NA", "N/A", "-", ".", "NULL", "NAN")
            replace `v' = subinstr(`v', " ", "", .)
            * with a decimal comma, dots are thousands separators
            replace `v' = subinstr(`v', ".", "", .) if strpos(`v', ",") > 0
            replace `v' = subinstr(`v', ",", ".", .)
            * more than one dot and no comma: thousands separators
            replace `v' = subinstr(`v', ".", "", .) if length(`v') - length(subinstr(`v', ".", "", .)) > 1
        }
        tempvar x
        quietly gen double `x' = real(`v')
        quietly count if missing(`x') & `v' != ""
        if r(N) > 0 di as error "  tonum: `v' has " r(N) " non-numeric values, set to missing"
        local lab : variable label `v'
        order `x', after(`v')
        drop `v'
        rename `x' `v'
        label variable `v' `"`lab'"'
    }
end

* getvar: finds the ONE column whose name or original header (kept by import
* delimited as variable label) matches a regular expression, and renames it
capture program drop getvar
program define getvar
    syntax anything(name=canon), Pattern(string) [EXclude(string) OPTional]
    local hits
    foreach v of varlist _all {
        local lab : variable label `v'
        local s = ustrlower(`"`v' `lab'"')
        if ustrregexm(`"`s'"', `"`pattern'"') {
            if `"`exclude'"' == "" local hits `hits' `v'
            else if !ustrregexm(`"`s'"', `"`exclude'"') local hits `hits' `v'
        }
    }
    local n : word count `hits'
    if `n' == 0 & "`optional'" != "" exit
    if `n' != 1 {
        di as error "getvar: pattern [`pattern'] matches `n' columns: `hits'"
        exit 111
    }
    if "`hits'" != "`canon'" rename `hits' `canon'
end

* rq7: quantile with linear interpolation, h = (n-1)p + 1 (R type 7)
capture mata mata drop _rq7()
mata:
void _rq7(string scalar v, string scalar touse, real scalar p)
{
    real colvector x
    real scalar n, h, lo, hi
    x = st_data(., v, touse)
    x = sort(select(x, x :< .), 1)
    n = rows(x)
    h = (n - 1) * p + 1
    lo = floor(h)
    hi = ceil(h)
    st_numscalar("__rq7q", x[lo] + (h - lo) * (x[hi] - x[lo]))
}
end
capture program drop rq7
program define rq7, rclass
    syntax varname(numeric) [if] [in], P(real)
    marksample touse
    mata: _rq7("`varlist'", "`touse'", `p')
    return scalar q = scalar(__rq7q)
    scalar drop __rq7q
end

* pnum: stores a number quoted in the paper in the frame "pn" (section D)
capture frame drop pn
frame create pn str8 step str120 item double value
capture program drop pnum
program define pnum
    gettoken step 0 : 0
    gettoken item 0 : 0
    frame post pn ("`step'") (`"`item'"') (`0')     // the rest of the line is the value
end


*==============================================================================*
* PART A - DATA
*==============================================================================*

*------------------------------------------------------------------------------*
* A1. OMI QUOTATIONS
*     Semi-annual quotations of the Osservatorio del Mercato Immobiliare by
*     OMI zone (DS1996, 2004-2025), plus the first half of 2026 downloaded
*     from the Agenzia delle Entrate. We keep ordinary dwellings (abitazioni
*     civili, Cod_Tip 20) in normal condition and use the midpoint of the
*     minimum-maximum interval: rent in EUR/m2/month, price in EUR/m2.
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "A1 - OMI QUOTATIONS" _n "{hline 78}"
imp_csv using "$RAW/ds1996_quotazioni_omi_compravendita_e_locazione_riepilogo.csv"
capture confirm variable anno
if _rc getvar anno, pattern("anno( |$)")          // header with byte-order mark
foreach v in anno periodo zona linkzona cod_tip descr_tipologia stato compr_min compr_max ///
    sup_nl_compr loc_min loc_max sup_nl_loc {
    confirm variable `v'
}
tonum anno cod_tip compr_min compr_max loc_min loc_max
capture confirm variable comune_descrizione
if !_rc keep if upper(ustrtrim(comune_descrizione)) == "MILANO"
foreach v in zona linkzona stato descr_tipologia sup_nl_compr sup_nl_loc fascia {
    capture confirm string variable `v'
    if !_rc quietly replace `v' = upper(ustrtrim(`v'))
}
* semesters released after DS1996: Agenzia delle Entrate files
* "omi_agenzia_YYYYsS_valori.csv" (one title row, decimal comma)
local agz : dir "$RAW" files "omi_agenzia_*_valori.csv"
capture confirm string variable periodo
if _rc tostring periodo, replace
foreach f of local agz {
    if !regexm("`f'", "omi_agenzia_([0-9][0-9][0-9][0-9])s([12])_valori") continue
    local ya = regexs(1)
    local sa = regexs(2)
    quietly count if anno == `ya' & ustrtrim(periodo) == "`sa'"
    if r(N) > 0 continue                           // semester already in DS1996
    preserve
    import delimited using "$RAW/`f'", clear delimiter(";") varnames(2) rowrange(3) ///
        stringcols(_all) encoding("latin1")
    rename *, lower
    keep if upper(ustrtrim(comune_descrizione)) == "MILANO"
    foreach v in cod_tip compr_min compr_max loc_min loc_max {
        replace `v' = subinstr(ustrtrim(`v'), ",", ".", .)
        destring `v', replace
    }
    foreach v in zona linkzona stato descr_tipologia sup_nl_compr sup_nl_loc fascia {
        capture confirm string variable `v'
        if !_rc replace `v' = upper(ustrtrim(`v'))
    }
    gen anno = `ya'
    gen str2 periodo = "`sa'"
    keep anno periodo zona linkzona fascia cod_tip descr_tipologia stato compr_min compr_max ///
        sup_nl_compr loc_min loc_max sup_nl_loc comune_descrizione
    tempfile agz1
    save `agz1'
    restore
    append using `agz1'
    di as txt "  added semester `ya'S`sa' from `f'"
}
gen byte sem = real(substr(ustrtrim(periodo), 1, 1))
assert inlist(sem, 1, 2)
* midpoints of the quotation intervals
gen double R_mid = (loc_min + loc_max)/2
gen double P_mid = (compr_min + compr_max)/2
* ordinary dwellings in normal condition: one row per zone and semester
keep if cod_tip == 20 & stato == "NORMALE"
isid zona anno sem
keep anno sem zona R_mid P_mid
sort zona anno sem
save "$WORK/omi_civ_sem.dta", replace

* zone descriptions (only used to label the zones in the output)
imp_csv using "$RAW/zone_omi_2021_2.csv"
getvar zona, pattern("(^| )zona( |$)")
getvar zona_descr, pattern("^zona_?descr") optional
capture confirm variable zona_descr
if _rc gen zona_descr = ""
keep zona zona_descr
replace zona = upper(ustrtrim(zona))
duplicates drop zona, force
save "$WORK/omi_zone_dict.dta", replace

*------------------------------------------------------------------------------*
* A2. POPULATION REGISTRY BY NIL (DS205, 2011-2024)
*     Residents, foreigners, residents aged 65+, households and single-person
*     households for the 88 current NILs.
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "A2 - POPULATION REGISTRY (DS205)" _n "{hline 78}"
imp_csv using "$RAW/ds205_dati_quartieri_2011_2024_.csv"
getvar year,    pattern("anno( |$)")
getvar name,    pattern("quartiere")
getvar nil,     pattern("(^| )nil( |$)")
getvar pop,     pattern("(^| )totale( |$)")
getvar foreign, pattern("(^| )stranieri( |$)")
getvar fam,     pattern("famiglie ?registrate ?in ?anagrafe") exclude("unipersonali|soli")
getvar fam1,    pattern("unipersonali")
getvar emig,    pattern("(^| )emigrati( |$)")
getvar pop65,   pattern("65 ?e ?\+|(^|[^0-9])65e")
keep year name nil pop foreign fam fam1 emig pop65
tonum year nil pop foreign fam fam1 emig pop65
replace name = ustrtrim(name)
* rows without a NIL code (N.D.) are dropped
drop if missing(nil) | upper(name) == "N.D."
isid nil year
xtset nil year
gen double pop_lag    = L.pop                                     // residents in t-1
gen double sh_a65     = pop65/pop   if pop > 0 & !missing(pop)    // share aged 65+
gen double sh_foreign = foreign/pop if pop > 0 & !missing(pop)    // share of foreign citizens
gen double sh_fam1    = fam1/fam    if fam > 0 & !missing(fam)    // share of single-person households
sort nil year
save "$WORK/ds205_nil_year.dta", replace

*------------------------------------------------------------------------------*
* A3. REGISTERED DEPARTURES BY REASON (outcome of the out-migration analysis)
*     Departures (cancellazioni) 2004-2019 (DS1600) and 2020-2024 (DS1956);
*     arrivals (iscrizioni) DS1596 and DS1954. The files only report the NIL
*     name: the code is recovered from the DS205 names. Outcome:
*       r_ac = 1000 x departures to other Italian municipalities / residents t-1
*     (moves abroad and administrative removals are excluded).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "A3 - DEPARTURES BY REASON" _n "{hline 78}"
* name key: lower case, letters and digits only
capture program drop namekey
program define namekey
    args src dst
    gen `dst' = ustrlower(ustrtrim(`src'))
    replace `dst' = ustrregexra(`dst', "[^a-z0-9]", "")
end
use "$WORK/ds205_nil_year.dta", clear
keep nil name
namekey name k
keep nil k
duplicates drop
duplicates drop k, force
tempfile names
save `names'

local fc1 "$RAW/ds1600-popolazione-cancellazioni-evento-quartiere.csv"
local fc2 "$RAW/ds1956_popolazione_cancellazioni_evento_quartiere.csv"
local first 1
tempfile acc
foreach f in fc1 fc2 {
    import delimited using "``f''", delimiters(";") varnames(1) stringcols(_all) ///
        encoding("utf-8") clear
    rename (*) (anno quartiere motivo genere cittadinanza n)
    destring anno n, replace
    if !`first' append using `acc'
    save `acc', replace
    local first 0
}
use `acc', clear
* reason of departure: other Italian municipality / abroad / other (removals)
gen str4 m = ""
replace m = "ac"  if ustrregexm(ustrlower(motivo), "altro comune")
replace m = "es"  if ustrregexm(ustrlower(motivo), "estero")
replace m = "alt" if ustrlower(ustrtrim(motivo)) == "altro"
assert m != ""
namekey quartiere k
merge m:1 k using `names', keep(match) nogen     // rows without a NIL (N.D.) are dropped
* departures to other municipalities (0 if a NIL-year has only other reasons)
gen double n_ac = n*(m == "ac")
collapse (sum) canc_ac = n_ac, by(nil anno)
rename anno year
tempfile canc
save `canc'
use "$WORK/ds205_nil_year.dta", clear
merge 1:1 nil year using `canc', keep(master match) nogen
xtset nil year
gen double r_ac = 1000*canc_ac/L.pop if L.pop > 0 & !missing(L.pop, canc_ac)
label variable r_ac "Departures to other Italian municipalities per 1,000 residents t-1"
sort nil year
save "$WORK/ds205_nil_year.dta", replace

*------------------------------------------------------------------------------*
* A4. RESIDENT COMPOSITION BY NIL (used to match NILs in the M4 analysis)
*     DS27: residents by NIL, age, citizenship (1999-2025)
*     DS1440: households by NIL, age of the head and size
*     DS141 + DS1943: births by NIL (2003-2020, 2021-2024)
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "A4 - RESIDENT COMPOSITION (DS27, DS1440, BIRTHS)" _n "{hline 78}"
* the DS27 CSV (157 MB) is above the GitHub limit, so the repository has only
* the zip: if the CSV is not in data/raw, extract it into work/ (data/raw is
* left untouched)
global DS27 "$RAW/ds27_pop_sto_quartiere.csv"
capture confirm file "$DS27"
if _rc {
    local here `"`c(pwd)'"'
    quietly cd "$WORK"
    unzipfile "$RAW/ds27_pop_sto_quartiere.zip", replace
    quietly cd `"`here'"'
    global DS27 "$WORK/ds27_pop_sto_quartiere.csv"
}
import delimited using "$DS27", clear delimiter(";") ///
    varnames(1) encoding("utf-8")
rename nil nilname
rename (anno idnil residenti) (year nil n)
gen int age = real(ustrregexs(0)) if ustrregexm(eta, "^[0-9]+")
assert !missing(age)
replace cittadinanza = ustrtrim(cittadinanza)
gen byte ita = cittadinanza == "Italia"
* foreign citizens from high-income countries (EU-15, UK, Switzerland, Norway,
* Iceland, North America, Japan, South Korea, Oceania, Israel, Singapore)
gen byte hi = inlist(cittadinanza, "Francia", "Regno Unito", "Spagna", "Germania", "Paesi Bassi", ///
        "Belgio", "Austria", "Svezia", "Danimarca") | ///
    inlist(cittadinanza, "Finlandia", "Irlanda", "Portogallo", "Lussemburgo", "Grecia", ///
        "Svizzera", "Norvegia", "Islanda") | ///
    inlist(cittadinanza, "Stati Uniti D'America", "Canada", "Giappone", "Corea del Sud, Rep.", ///
        "Australia", "Nuova Zelanda", "Israele", "Singapore")
gen byte g0014 = age <= 14
gen byte g2539 = inrange(age, 25, 39)
gen byte g65 = age >= 65
foreach g in g0014 g2539 g65 {
    gen double n_`g' = n*`g'
}
gen double n_for = n*!ita
gen double n_hi = n*hi
collapse (sum) pop27 = n n_g0014 n_g2539 n_g65 n_for n_hi, by(nil year)
foreach g in g0014 g2539 g65 {
    gen double sh_`g' = n_`g'/pop27        // shares of residents aged 0-14, 25-39, 65+
}
gen double sh_for27 = n_for/pop27          // share of foreign citizens
gen double sh_hi = n_hi/pop27              // share of high-income-country citizens
drop n_*
tempfile comp
save `comp'

* households: share single-person, share with head under 35
import delimited using "$RAW/ds1440_popolazione_residenti_famiglie_quartiere.csv", clear ///
    delimiter(";") varnames(1) encoding("utf-8")
rename anno year
gen int nil = real(ustrregexs(1)) if ustrregexm(quartiere, "\(([0-9]+)\)")
assert !missing(nil)
gen int k = real(ustrregexs(0)) if ustrregexm(numero_componenti, "^[0-9]")
gen byte young = ustrregexm(classe_eta_capofamiglia, "Meno di 35")
gen double f1 = famiglie*(k == 1)
gen double fy = famiglie*young
collapse (sum) fam = famiglie f1 fy, by(nil year)
gen double sh_fam1_h = f1/fam
gen double sh_head35 = fy/fam
keep nil year sh_fam1_h sh_head35
merge 1:1 nil year using `comp', nogen
save `comp', replace

* births per 1,000 residents: NIL names matched to DS205 and DS27 names
use "$WORK/ds205_nil_year.dta", clear
keep nil name
duplicates drop
gen str80 key = ustrupper(ustrtrim(name))
tempfile k205
save `k205'
import delimited using "$DS27", clear delimiter(";") varnames(1) ///
    encoding("utf-8") colrange(2:3)
duplicates drop
rename (idnil nil) (nilcode nilname)
gen str80 key = ustrupper(ustrtrim(nilname))
rename nilcode nil
keep nil key
append using `k205'
keep nil key
duplicates drop
* normalised keys: no accents, apostrophes or punctuation
replace key = ustrregexra(ustrto(ustrnormalize(key, "nfd"), "ascii", 2), "[^A-Z0-9]", "")
duplicates drop key, force
tempfile keys
save `keys'
clear
tempfile b
foreach f in "ds141-popolazione-nascite-quartiere.csv" "ds1943_popolazione-nascite-residenti-quartiere.csv" {
    import delimited using "$RAW/`f'", clear delimiter(";") varnames(1) encoding("utf-8")
    capture rename numerosit* nb
    capture rename numerosita nb
    rename anno_evento year
    keep year quartiere nb
    capture append using `b'
    save `b', replace
}
gen str80 key = ustrregexra(ustrto(ustrnormalize(ustrupper(ustrtrim(quartiere)), "nfd"), "ascii", 2), "[^A-Z0-9]", "")
merge m:1 key using `keys', keep(match) nogen
collapse (sum) births27 = nb, by(nil year)
merge 1:1 nil year using `comp', nogen
gen double birth_rate = 1000*births27/pop27
order nil year pop27
sort nil year
compress
save "$WORK/nil_composition_year.dta", replace

*------------------------------------------------------------------------------*
* A5. GEOGRAPHY: REGULAR GRID OF POINTS
*     Intersection areas between NILs and OMI zones are approximated by a
*     regular grid of points (0.00035 x 0.00025 degrees, ~27 x 28 m) covering
*     the municipality. Each point is assigned (geoinpoly) to the CAP polygon
*     (used only to delimit the city), the current NIL, the 2012 NIL and the
*     2025 OMI zone that contain it. Counting points gives area weights.
*     The OMI revision of 2024S2 (D15 -> D37+D38, D30 -> D39+D40) is mapped
*     back to the original codes.
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "A5 - GRID OF POINTS AND POLYGONS" _n "{hline 78}"
* polygons converted from GeoJSON by code/aux_geo_to_stata.py (standard
* library only); run it from Stata if the CSV files are missing
local miss 0
foreach f in omi2025_coords omi2025_attr nilnew_coords nilnew_attr nilold_coords nilold_attr {
    capture confirm file "$GEO/`f'.csv"
    if _rc local miss 1
}
if `miss' {
    di as txt "  converting GeoJSON boundaries with code/aux_geo_to_stata.py"
    python script "$CODE/aux_geo_to_stata.py"
}
* CAP polygons (shapefile) -> Stata format, written in work/
local here "`c(pwd)'"
quietly cd "$WORK"
spshape2dta "$GEO/CAPZONE_Milano", replace saving(cap_poste)
quietly cd "`here'"
use "$WORK/cap_poste.dta", clear
gen long cap = real(CAP)
keep _ID cap
save "$WORK/xwa_cap_ids.dta", replace
foreach s in omi2025 nilnew nilold {
    import delimited using "$GEO/`s'_coords.csv", varnames(1) case(preserve) clear
    gen long shape_order = _n
    save "$WORK/xwa_`s'_shp.dta", replace
    import delimited using "$GEO/`s'_attr.csv", varnames(1) case(preserve) stringcols(2 3) clear
    save "$WORK/xwa_`s'_ids.dta", replace
}

* grid over the extent of the city
use "$WORK/cap_poste_shp.dta", clear
quietly summarize _X
local x0 = r(min)
local x1 = r(max)
quietly summarize _Y
local y0 = r(min)
local y1 = r(max)
local dx = 0.00035     // ~27 m in longitude at 45.5 degrees N
local dy = 0.00025     // ~28 m in latitude
local nx = ceil((`x1' - `x0')/`dx')
local ny = ceil((`y1' - `y0')/`dy')
clear
set obs `=`nx'*`ny''
gen long pid = _n
gen double lon = `x0' + `dx'*(mod(pid - 1, `nx') + 0.5)
gen double lat = `y0' + `dy'*(floor((pid - 1)/`nx') + 0.5)
di as txt "  grid: `nx' x `ny' = " _N " points"

* xwa_assign: assigns each point to the polygon containing it (the first one
* if the point lies on a shared border)
capture program drop xwa_assign
program define xwa_assign
    args shp ids codevar newvar
    geoinpoly lat lon using "`shp'"
    bysort pid (_ID): keep if _n == 1
    merge m:1 _ID using "`ids'", keep(master match) nogen keepusing(`codevar')
    rename `codevar' `newvar'
    drop _ID
end
xwa_assign "$WORK/cap_poste_shp.dta" "$WORK/xwa_cap_ids.dta" cap cap
keep if !missing(cap)                       // points inside the municipality
xwa_assign "$WORK/xwa_nilnew_shp.dta" "$WORK/xwa_nilnew_ids.dta" code nil
destring nil, replace
xwa_assign "$WORK/xwa_nilold_shp.dta" "$WORK/xwa_nilold_ids.dta" code nil_old
destring nil_old, replace
xwa_assign "$WORK/xwa_omi2025_shp.dta" "$WORK/xwa_omi2025_ids.dta" code zona25
* 2024 revision of the zones: back to the 2014-2024 codes
gen str8 zona = zona25
replace zona = "D15" if inlist(zona25, "D37", "D38")
replace zona = "D30" if inlist(zona25, "D39", "D40")
compress
di as txt "  points inside the city: " _N
save "$WORK/xwa_grid.dta", replace

* NIL polygons sorted for the maps (spmap)
use "$WORK/xwa_nilnew_shp.dta", clear
sort _ID shape_order
save "$WORK/nil_shp_sorted.dta", replace

*------------------------------------------------------------------------------*
* A6. EDUCATION 2011 ON CURRENT NIL BOUNDARIES (matching variable for NILs)
*     The census education indicator (2011) comes from the neighbourhood index
*     file (finaldataset_export_good.csv), on the 2012 NIL boundaries. It is
*     brought to the current NILs as an area-weighted average:
*        x_new = sum_old w x_old / sum_old w,  w = share of the current NIL in
*        each 2012 NIL (grid points); zeros are treated as missing and the
*        value is missing if valid 2012 NILs cover less than 80% of the area.
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "A6 - EDUCATION 2011 ON CURRENT NILS" _n "{hline 78}"
imp_csv using "$RAW/finaldataset_export_good.csv"
keep id_nil census_edu11x
rename (id_nil census_edu11x) (nil_old edu2011)
tonum nil_old edu2011
replace edu2011 = . if edu2011 == 0
isid nil_old
tempfile edu_old
save `edu_old'
use "$WORK/xwa_grid.dta", clear
drop if missing(nil) | missing(nil_old)
contract nil_old nil, freq(n)
bysort nil: egen double tot = total(n)
gen double w = n/tot
merge m:1 nil_old using `edu_old', keep(master match) nogen
gen double num = w*edu2011
gen double den = w if !missing(edu2011)
collapse (sum) num den, by(nil)
gen double edu2011 = num/den if den >= $COV
keep nil edu2011
save "$WORK/nil_edu2011.dta", replace


*==============================================================================*
* PART B - AFFORDABILITY INDEX
*==============================================================================*

*------------------------------------------------------------------------------*
* B1. MEDIAN GROSS AND NET INCOME OF MILANESE TAXPAYERS (Eq. 2)
*     DS531: taxpayers and total income by class of total (gross) income.
*     The median is located in the class containing taxpayer N/2 and
*     interpolated linearly, assuming taxpayers are uniform within the class.
*     Net income rises monotonically with gross income, so the median net
*     income is obtained by converting the class endpoints into net values
*     (program netinc) and interpolating in the same way:
*        Y~_t = f_t(L_t) + (N_t/2 - B_t)/n_t x [f_t(U_t) - f_t(L_t)]
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "B1 - MEDIAN GROSS AND NET INCOME" _n "{hline 78}"

* netinc: net income of a total income R for tax year y and type of tax credit
*   net = R - personal income tax (IRPEF, net of tax credits)
*         - regional surcharge (Lombardy) - municipal surcharge (Milan)
*         + in-work bonus (80 EUR bonus / trattamento integrativo)
*   type: dip = employee tax credits (baseline), pen = pension, aut =
*   self-employment, nod = no tax credit (upper bound of taxes).
*   Rules (tax year): IRPEF 2008-2021 23/27/38/41/43% (15/28/55/75 thousand),
*   2022-2023 23/25/35/43% (15/28/50), 2024 23/35/43% (28/50); tax credits of
*   art. 13 TUIR in the 2008-2013, 2014-2021, 2022-2023 and 2024 versions;
*   80 EUR bonus (DL 66/2014) and trattamento integrativo (DL 3/2020);
*   regional surcharge 1.23/1.58/1.72/1.73/1.74% (2011-2022) and
*   1.23/1.58/1.72/1.73% (2023-2024); municipal surcharge 0.8% above the
*   exemption threshold (21,000 EUR in 2013-2019, 23,000 EUR from 2020).
*   Surcharges are due only if net IRPEF is positive. 2004-2007 rules are
*   included for completeness but not used in the paper.
capture program drop netinc
program define netinc
    syntax varname(numeric), Year(varname numeric) Type(string) GENerate(name) ///
        [IRPout(name) REGout(name) COMout(name)]
    local R `varlist'
    local y `year'
    tempvar r g d irp bon areg acom
    quietly {
    gen double `r' = max(`R', 0)
    * gross IRPEF
    gen double `g' = .23*min(`r',15000) + .27*max(min(`r',28000)-15000,0) + ///
        .38*max(min(`r',55000)-28000,0) + .41*max(min(`r',75000)-55000,0) + ///
        .43*max(`r'-75000,0) if `y' <= 2021
    replace `g' = .23*min(`r',15000) + .25*max(min(`r',28000)-15000,0) + ///
        .35*max(min(`r',50000)-28000,0) + .43*max(`r'-50000,0) if inrange(`y',2022,2023)
    replace `g' = .23*min(`r',28000) + .35*max(min(`r',50000)-28000,0) + ///
        .43*max(`r'-50000,0) if `y' >= 2024
    * tax credits by type of income
    gen double `d' = 0
    if "`type'" == "dip" {
        replace `d' = cond(`r'<=8000, 1840, cond(`r'<=15000, 1338+502*(15000-`r')/7000, ///
            cond(`r'<=55000, 1338*(55000-`r')/40000, 0))) if `y' <= 2013
        replace `d' = `d' + 10*(`r'>23000 & `r'<=24000) + 20*(`r'>24000 & `r'<=25000) + ///
            30*(`r'>25000 & `r'<=26000) + 40*(`r'>26000 & `r'<=27700) + ///
            25*(`r'>27700 & `r'<=28000) if `y' <= 2013
        replace `d' = cond(`r'<=8000, 1880, cond(`r'<=28000, 978+902*(28000-`r')/20000, ///
            cond(`r'<=55000, 978*(55000-`r')/27000, 0))) if inrange(`y',2014,2021)
        replace `d' = cond(`r'<=15000, cond(`y'>=2024,1955,1880), ///
            cond(`r'<=28000, 1910+1190*(28000-`r')/13000, ///
            cond(`r'<=50000, 1910*(50000-`r')/22000, 0))) + ///
            65*(`r'>25000 & `r'<=35000) if `y' >= 2022
    }
    if "`type'" == "pen" {
        replace `d' = cond(`r'<=7500, 1725, cond(`r'<=15000, 1255+470*(15000-`r')/7500, ///
            cond(`r'<=55000, 1255*(55000-`r')/40000, 0))) if `y' <= 2015
        replace `d' = cond(`r'<=7750, 1783, cond(`r'<=15000, 1255+528*(15000-`r')/7250, ///
            cond(`r'<=55000, 1255*(55000-`r')/40000, 0))) if `y' == 2016
        replace `d' = cond(`r'<=8000, 1880, cond(`r'<=15000, 1297+583*(15000-`r')/7000, ///
            cond(`r'<=55000, 1297*(55000-`r')/40000, 0))) if inrange(`y',2017,2021)
        replace `d' = cond(`r'<=8500, 1955, cond(`r'<=28000, 700+1255*(28000-`r')/19500, ///
            cond(`r'<=50000, 700*(50000-`r')/22000, 0))) + ///
            50*(`r'>25000 & `r'<=29000) if `y' >= 2022
    }
    if "`type'" == "aut" {
        replace `d' = cond(`r'<=4800, 1104, cond(`r'<=55000, 1104*(55000-`r')/50200, 0)) if `y' <= 2021
        replace `d' = cond(`r'<=5500, 1265, cond(`r'<=28000, 500+765*(28000-`r')/22500, ///
            cond(`r'<=50000, 500*(50000-`r')/22000, 0))) + ///
            50*(`r'>11000 & `r'<=17000) if `y' >= 2022
    }
    * 2004-2006 (not used in the paper): deduction D x (26,000 + D - R)/26,000
    tempvar ded b
    local D 0
    if "`type'" == "dip" local D 7500
    if "`type'" == "pen" local D 7000
    if "`type'" == "aut" local D 4500
    gen double `ded' = cond(`y' < 2007, `D'*min(max((26000 + `D' - `r')/26000, 0), 1), 0)
    gen double `b' = max(`r' - `ded', 0)
    replace `g' = .23*min(`b',15000) + .29*max(min(`b',29000)-15000,0) + ///
        .31*max(min(`b',32600)-29000,0) + .39*max(min(`b',70000)-32600,0) + ///
        .45*max(`b'-70000,0) if `y' <= 2004
    replace `g' = .23*min(`b',26000) + .33*max(min(`b',33500)-26000,0) + ///
        .39*max(min(`b',100000)-33500,0) + .43*max(`b'-100000,0) if inrange(`y',2005,2006)
    replace `d' = 0 if `y' < 2007
    * net IRPEF
    gen double `irp' = max(`g' - `d', 0)
    * in-work bonus (employees only, if gross tax exceeds the tax credit)
    gen double `bon' = 0
    if "`type'" == "dip" {
        local cap (`g' > `d')
        replace `bon' = `cap'*cond(`r'<=24000, 640, cond(`r'<=26000, 640*(26000-`r')/2000, 0)) if `y' == 2014
        replace `bon' = `cap'*cond(`r'<=24000, 960, cond(`r'<=26000, 960*(26000-`r')/2000, 0)) if inrange(`y',2015,2017)
        replace `bon' = `cap'*cond(`r'<=24600, 960, cond(`r'<=26600, 960*(26600-`r')/2000, 0)) if inrange(`y',2018,2019)
        * 2020: 80 EUR bonus January-June, trattamento integrativo July-December
        replace `bon' = `cap'*cond(`r'<=24600, 480, cond(`r'<=26600, 480*(26600-`r')/2000, 0)) + ///
            `cap'*600*(`r'<=28000) + ///
            cond(`r'>28000 & `r'<=35000, 480+120*(35000-`r')/7000, ///
            cond(`r'>35000 & `r'<=40000, 480*(40000-`r')/5000, 0)) if `y' == 2020
        replace `bon' = `cap'*1200*(`r'<=28000) + ///
            cond(`r'>28000 & `r'<=35000, 960+240*(35000-`r')/7000, ///
            cond(`r'>35000 & `r'<=40000, 960*(40000-`r')/5000, 0)) if `y' == 2021
        replace `bon' = `cap'*1200*(`r'<=15000) if `y' >= 2022
    }
    * regional surcharge (Lombardy)
    gen double `areg' = .009*min(`r',15493.71) + .013*max(min(`r',30987.41)-15493.71,0) + ///
        .014*max(`r'-30987.41,0) if `y' <= 2010
    replace `areg' = .0123*min(`r',15000) + .0158*max(min(`r',28000)-15000,0) + ///
        .0172*max(min(`r',55000)-28000,0) + .0173*max(min(`r',75000)-55000,0) + ///
        .0174*max(`r'-75000,0) if inrange(`y',2011,2022)
    replace `areg' = .0123*min(`r',15000) + .0158*max(min(`r',28000)-15000,0) + ///
        .0172*max(min(`r',50000)-28000,0) + .0173*max(`r'-50000,0) if `y' >= 2023
    * municipal surcharge (Milan): above the exemption threshold, on all income
    gen double `acom' = 0
    replace `acom' = .002*`r'*(`r'>33500) if `y' == 2011
    replace `acom' = (.002*min(`r',15000) + .003*max(min(`r',28000)-15000,0) + ///
        .004*max(min(`r',55000)-28000,0) + .006*max(min(`r',75000)-55000,0) + ///
        .008*max(`r'-75000,0))*(`r'>33500) if `y' == 2012
    replace `acom' = .008*`r'*(`r'>21000) if inrange(`y',2013,2019)
    replace `acom' = .008*`r'*(`r'>23000) if `y' >= 2020
    * surcharges are not due if net IRPEF is zero
    replace `areg' = 0 if `irp' <= 0
    replace `acom' = 0 if `irp' <= 0
    gen double `generate' = `R' - `irp' - `areg' - `acom' + `bon'
    replace `generate' = . if `y' < 2004
    if "`irpout'" != "" gen double `irpout' = `irp' if `y' >= 2004
    if "`regout'" != "" gen double `regout' = `areg' if `y' >= 2004
    if "`comout'" != "" gen double `comout' = `acom' if `y' >= 2004
    }
end

* DS531: taxpayers (n) and total income (amt) by income class and tax year
import delimited using "$RAW/ds531_classi_reddito_complessivo.csv", clear ///
    delimiter(";") varnames(1) encoding("utf-8") stringcols(2)
rename (anno classidiredditocomplessivoineuro frequenzapersonefisiche ammontareineuro) ///
       (year cls n amt)
keep if inrange(year, $Y0, $Y1)
replace cls = ustrtrim(cls)
* class endpoints L (lo) and U (hi)
gen double lo = .
gen double hi = .
replace lo = -1e9   if strpos(cls, "minore")
replace hi = 0      if strpos(cls, "minore")
replace lo = 0      if cls == "da 0 a 10.000"
replace hi = 10000  if cls == "da 0 a 10.000"
replace lo = 10000  if cls == "da 10.000 a 15.000"
replace hi = 15000  if cls == "da 10.000 a 15.000"
replace lo = 15000  if cls == "da 15.000 a 26.000"
replace hi = 26000  if cls == "da 15.000 a 26.000"
replace lo = 26000  if cls == "da 26.000 a 55.000"
replace hi = 55000  if cls == "da 26.000 a 55.000"
replace lo = 55000  if cls == "da 55.000 a 75.000"
replace hi = 75000  if cls == "da 55.000 a 75.000"
replace lo = 75000  if cls == "da 75.000 a 120.000"
replace hi = 120000 if cls == "da 75.000 a 120.000"
replace lo = 120000 if strpos(cls, "oltre")
replace hi = .      if strpos(cls, "oltre")
assert !missing(lo)
drop if n == 0
sort year lo
* cumulated taxpayers: B_t = taxpayers below the class (cum0), N_t = total
by year: gen double cum = sum(n)
by year: egen double ntot = total(n)
gen double cum0 = cum - n
* median class: contains taxpayer N/2
gen byte inmed = cum0 < ntot/2 & cum >= ntot/2
gen double med = lo + (ntot/2 - cum0)/n*(hi - lo) if inmed     // gross median
assert !(inmed & missing(hi))
keep year lo hi n amt cum ntot cum0 inmed med
save "$WORK/milano_income_classes.dta", replace
* net income at the class endpoints (employee tax credits), then Eq. 2
netinc lo, year(year) type(dip) gen(nlo)
netinc hi, year(year) type(dip) gen(nhi)
replace nlo = lo if lo < 0
gen double med_net = nlo + (ntot/2 - cum0)/n*(nhi - nlo) if inmed
collapse (max) y_med = med y_med_net = med_net, by(year)
label variable y_med     "Median total (gross) income of taxpayers, Milan (EUR)"
label variable y_med_net "Median net income, employee tax credits (EUR)"
format y_med y_med_net %9.0fc
list year y_med y_med_net, noobs sep(0)
save "$WORK/milano_income.dta", replace

*------------------------------------------------------------------------------*
* B2. OMI RENTS MAPPED TO NILs (Eq. 1)
*        R_is = sum_{z in Q_s} n_izs R_zs / sum_{z in Q_s} n_izs
*        C_is = sum_{z in Q_s} n_izs / N_i
*     n_izs = grid points of NIL i in OMI zone z (zoning in force in semester
*     s), Q_s = zones with a quotation in s, N_i = all grid points of NIL i.
*     A NIL-semester is kept if C_is >= 0.80; the annual rent averages the two
*     semesters. The same procedure on the 2014-2024 OMI zones gives the zone
*     rents and prices by semester used in the M4 analysis.
*     Only semesters from 2014S2 (first semester with the current zoning).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "B2 - OMI RENTS ON NILS AND ZONES (GRID WEIGHTS)" _n "{hline 78}"
use "$WORK/omi_civ_sem.dta", clear
drop if anno < 2014 | (anno == 2014 & sem == 1)
* zoning in force: 2014S2-2024S1 (21) or from 2024S2 with D37-D40 (25)
bysort anno sem: egen byte z25 = max(inlist(zona, "D37", "D38", "D39", "D40"))
gen byte scheme = cond(z25, 25, 21)
drop z25
rename zona z
tempfile sem
save `sem'

* omi_weights: grid points by (target area, zoning, OMI zone)
capture program drop omi_weights
program define omi_weights
    args target out
    use "$WORK/xwa_grid.dta", clear
    if "`target'" == "nil" keep if !missing(nil)
    if "`target'" == "zona" keep if zona != ""
    rename zona zona21
    bysort `=cond("`target'"=="zona","zona21","nil")': gen long tot = _N
    tempfile gt
    save `gt'
    clear
    tempfile acc
    local first 1
    foreach s in 21 25 {
        use `gt', clear
        local tv = cond("`target'" == "zona", "zona21", "nil")
        gen str3 z = zona`s'
        contract `tv' z tot, freq(npt)
        gen int scheme = `s'
        if `first' == 0 append using `acc'
        save `acc', replace
        local first 0
    }
    if "`target'" == "zona" rename zona21 zona
    save `out', replace
end

foreach T in nil zona {
    tempfile w_`T'
    omi_weights `T' `w_`T''
    use `sem', clear
    if "`T'" == "nil" {
        * Zone C14 (Porta Nuova), carved out of C12, is quoted only from 2018S2:
        * until 2018S1 its area receives the C12 quotation (NILs only).
        bysort anno sem: egen byte hasC14 = max(z == "C14")
        expand 2 if z == "C12" & scheme == 21 & !hasC14, gen(dupC14)
        replace z = "C14" if dupC14
        drop hasC14 dupC14
    }
    joinby scheme z using `w_`T''
    local tv = cond("`T'" == "zona", "zona", "nil")
    gen double num = npt*R_mid
    gen double den = npt if !missing(R_mid)
    gen double numP = npt*P_mid
    gen double denP = npt if !missing(P_mid)
    collapse (sum) num den numP denP (first) tot, by(`tv' anno sem)
    gen double R_sem = num/den if den > 0          // Eq. 1, rent
    gen double P_sem = numP/denP if denP > 0       // same for sale prices
    gen double cov = den/tot                       // coverage C_is
    replace R_sem = . if cov < $COV
    replace P_sem = . if denP/tot < $COV
    * semester version (used for the M4 zones)
    preserve
    rename (anno R_sem P_sem) (year R P)
    if "`T'" == "zona" save "$WORK/omi_zone21_sem.dta", replace
    if "`T'" == "nil" save "$WORK/omi_nil_sem.dta", replace
    restore
    * annual rent: mean of the available semesters
    collapse (mean) R = R_sem (min) cov, by(`tv' anno)
    rename anno year
    if "`T'" == "nil" save "$WORK/omi_nil_year.dta", replace
}

*------------------------------------------------------------------------------*
* B3. AFFORDABILITY INDEX BY NIL AND YEAR (Eq. 3)
*        A_it = 12 x 60 x R_it / Y~_t,   out of reach if A_it > 0.40
*     Scenarios: one earner in 40 m2 (A40 = 2/3 A), two earners in 60 m2
*     (A60d = 1/2 A); control: gross income with a 30% threshold (A60g).
*     Panel 2015-2024; NILs with at least 500 residents in 2019 and a rent in
*     every year (balanced panel: 75 NILs, 750 observations).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "B3 - AFFORDABILITY INDEX" _n "{hline 78}"
use "$WORK/ds205_nil_year.dta", clear
keep nil year pop name
tempfile pop
save `pop'
keep if year == 2019
keep nil pop
rename pop pop2019
tempfile p19
save `p19'

use "$WORK/omi_nil_year.dta", clear
keep if inrange(year, $Y0, $Y1)
merge m:1 year using "$WORK/milano_income.dta", keep(match) nogen
merge 1:1 nil year using `pop', keep(master match) nogen
merge m:1 nil using `p19', keep(master match) nogen
bysort nil (name): replace name = name[_N]
drop if pop2019 < $SMALL_NIL
gen double A60  = 12*60*R/y_med_net            // main index (Eq. 3)
gen double A40  = 12*40*R/y_med_net            // one earner, 40 m2
gen double A60d = 12*60*R/(2*y_med_net)        // two earners, 60 m2
gen double A60g = 12*60*R/y_med                // gross income (control)
foreach a in A60 A40 A60d {
    gen byte off_`a' = `a' > $THR if !missing(`a')
}
gen byte off_A60g = A60g > 0.30 if !missing(A60g)
* balanced panel: rent observed in every year 2015-2024
bysort nil: egen byte nyrs = total(!missing(A60g) & year >= $Y0)
gen byte balanced = nyrs == $Y1 - $Y0 + 1
drop nyrs
order nil name year pop R y_med_net y_med A60 A40 A60d A60g
sort nil year
save "$WORK/aff_nil_year.dta", replace
export delimited using "$TAB/aff_nil_year.csv", replace
quietly levelsof nil if balanced
di as txt "  NILs in the balanced panel: " as res r(r)
pnum "B3" "NILs in the balanced panel" r(r)
quietly count if balanced
pnum "B3" "NIL-year observations" r(N)

*------------------------------------------------------------------------------*
* B4. RESULTS: AFFORDABILITY ACROSS NEIGHBOURHOODS
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "B4 - AFFORDABILITY RESULTS (FIG. 1, FIG. 2, TABLE 1, DECILES)" _n "{hline 78}"
* --- B4.1 Share of NILs and of residents out of reach, by year (Fig. 1) ---
use "$WORK/aff_nil_year.dta", clear
keep if balanced
gen double pop_off = pop*off_A60
gen double pop_ok = pop if !missing(A60)
collapse (sum) n_off = off_A60 pop_off pop_ok (count) n_nil = A60 ///
    (median) A60_median = A60 R_median = R (mean) y_med_net y_med, by(year)
gen double sh_nil = n_off/n_nil          // share of NILs above the threshold
gen double sh_pop = pop_off/pop_ok       // share of residents living in them
format sh_nil sh_pop A60_median %5.3f
list year y_med_net R_median A60_median n_off n_nil sh_nil sh_pop, noobs sep(0)
export delimited using "$TAB/fig1_share_out_of_reach.csv", replace
foreach y in 2015 2022 2024 {
    quietly summarize sh_pop if year == `y', meanonly
    pnum "B4" "Share of residents in NILs out of reach, `y' (%)" 100*r(mean)
    quietly summarize n_off if year == `y', meanonly
    pnum "B4" "NILs out of reach (of 75), `y'" r(mean)
}
* growth of the median NIL rent and of median net income
foreach p in "2015 2024" "2022 2024" {
    tokenize `p'
    quietly summarize R_median if year == `1', meanonly
    local r0 = r(mean)
    quietly summarize R_median if year == `2', meanonly
    pnum "B4" "Growth of the median NIL rent, `1'-`2' (%)" 100*(r(mean)/`r0' - 1)
    quietly summarize y_med_net if year == `1', meanonly
    local y0 = r(mean)
    quietly summarize y_med_net if year == `2', meanonly
    pnum "B4" "Growth of median net income, `1'-`2' (%)" 100*(r(mean)/`y0' - 1)
}
* Fig. 1
gen double p_nil = 100*sh_nil
gen double p_pop = 100*sh_pop
twoway (connected p_nil year, lcolor("59 125 221") mcolor("59 125 221") msize(small) lwidth(medthick)) ///
       (connected p_pop year, lcolor("232 119 58") mcolor("232 119 58") msize(small) lwidth(medthick)), ///
       ylabel(0 "0%" 10 "10%" 20 "20%" 30 "30%" 40 "40%" 50 "50%", angle(0) grid) ///
       xlabel($Y0(1)$Y1) xtitle("") ytitle("") ///
       title("Share of NILs out of reach for the median earner, $Y0-$Y1", size(medsmall) position(11)) ///
       subtitle("Annual rent of a 60 m2 flat above 40% of the median net income of Milanese taxpayers", size(small) position(11)) ///
       legend(order(1 "NILs above the 40% threshold" 2 "Residents living in those NILs") rows(1) size(small) position(12)) ///
       note("75 NILs with OMI rent observed in every year $Y0-$Y1. Residents: registry counts (DS205)." ///
            "Source: authors' elaboration on OMI (Agenzia delle Entrate) and Comune di Milano data.", size(vsmall)) ///
       graphregion(color(white)) plotregion(color(white))
graph export "$FIG/fig1_share_out_of_reach.png", replace width(2400)

* --- B4.2 Maps of the index, 2015 and 2024 (Fig. 2) ---
use "$WORK/xwa_nilnew_ids.dta", clear
destring code, gen(nil)
keep _ID nil
tempfile ids
save `ids'
local gphs
foreach y in $Y0 $Y1 {
    use "$WORK/aff_nil_year.dta", clear
    keep if year == `y' & balanced
    quietly count if off_A60
    local nabove = r(N)
    keep nil A60
    merge 1:1 nil using `ids', keep(using match) nogen
    sort _ID
    * greens below the 40% threshold, reds above; grey: NILs outside the sample
    spmap A60 using "$WORK/nil_shp_sorted.dta", id(_ID) ///
        clmethod(custom) clbreaks(0 .25 .30 .35 .40 .50 .60 .70 .80 1.00) ///
        fcolor("26 110 60" "90 165 95" "160 205 145" "220 236 205" ///
               "245 220 200" "236 165 125" "215 95 70" "170 40 40" "120 15 25") ///
        ocolor(white ..) osize(vthin ..) ndfcolor(gs13) ndocolor(white) ///
        legend(position(5) size(vsmall)) legtitle("Index") ///
        title("`y'", size(medium)) subtitle("`nabove' of 75 NILs above the threshold", size(small))
    graph save "$WORK/map_`y'.gph", replace
    local gphs `gphs' "$WORK/map_`y'.gph"
}
graph combine `gphs', rows(1) graphregion(color(white)) ///
    title("Rent affordability by NIL, $Y0 and $Y1", size(medsmall) position(11)) ///
    note("Index: annual OMI rent of a 60 m2 dwelling divided by the median net income of Milanese taxpayers." ///
         "Greens: below the 40% OECD threshold; reds: above. Grey: NILs with fewer than 500 residents in 2019 or without OMI rent in every year.", size(vsmall))
graph export "$FIG/fig2_map_affordability_2015_2024.png", replace width(2800)

* --- B4.3 Household scenarios (Table 1) ---
*     budget = 40% of monthly median net income; maximum rent = budget / m2;
*     affordable NILs = NILs not above the threshold
use "$WORK/aff_nil_year.dta", clear
keep if balanced & inlist(year, $Y0, $Y1)
collapse (mean) y_med_net (sum) out60 = off_A60 out40 = off_A40 out60d = off_A60d (count) n = A60, by(year)
gen double budget1 = $THR*y_med_net/12
gen double budget2 = 2*budget1
gen double maxR_60  = budget1/60
gen double maxR_40  = budget1/40
gen double maxR_60d = budget2/60
gen int ok_60  = n - out60
gen int ok_40  = n - out40
gen int ok_60d = n - out60d
format budget* %7.0f
format maxR_* %6.2f
list year y_med_net budget1 budget2 maxR_60 maxR_40 maxR_60d ok_60 ok_40 ok_60d, noobs
export delimited year y_med_net budget1 budget2 maxR_60 maxR_40 maxR_60d ok_60 ok_40 ok_60d ///
    using "$TAB/table1_household_scenarios.csv", replace
quietly summarize ok_60 if year == $Y1, meanonly
pnum "B4" "Affordable NILs, one earner 60 m2, $Y1" r(mean)
quietly summarize ok_60 if year == $Y0, meanonly
pnum "B4" "Affordable NILs, one earner 60 m2, $Y0" r(mean)

* --- B4.4 First and last decile of the index, 2024 (Appendix table) ---
use "$WORK/aff_nil_year.dta", clear
keep if balanced & year == $Y0
keep nil A60
rename A60 A60_2015
tempfile a15
save `a15'
use "$WORK/aff_nil_year.dta", clear
keep if balanced & year == $Y1
merge 1:1 nil using `a15', keep(match) nogen
sort A60 nil
gen int rank = _n                          // 1 = most affordable
gen double rent60 = 12*60*R                // annual rent of 60 m2
gen double chg = 100*(A60 - A60_2015)      // change since 2015, points
rq7 A60, p(0.10)
local p10 = r(q)
rq7 A60, p(0.90)
local p90 = r(q)
rq7 A60, p(0.50)
pnum "B4" "Index 2024, median across NILs (%)" 100*r(q)
quietly summarize A60
pnum "B4" "Index 2024, minimum (%)" 100*r(min)
pnum "B4" "Index 2024, maximum (%)" 100*r(max)
pnum "B4" "Index 2024, 10th percentile (%)" 100*`p10'
pnum "B4" "Index 2024, 90th percentile (%)" 100*`p90'
* deciles: eight NILs each (10% of 75, rounded up)
local k = ceil(0.10*_N)
gen str6 decile = cond(rank <= `k', "first", cond(rank > _N - `k', "last", ""))
format A60 A60_2015 %5.3f
format R %6.2f
format rent60 pop %9.0fc
list rank name nil pop R rent60 A60 A60_2015 if decile != "" | rank == `k' + 1, noobs sepby(decile)
preserve
keep if decile != ""
export delimited rank decile name nil pop R rent60 A60 A60_2015 chg ///
    using "$TAB/tableS_deciles_2024.csv", replace
collapse (sum) pop (mean) R (min) chg_min = chg A15_min = A60_2015 (max) chg_max = chg A15_max = A60_2015, by(decile)
list, noobs
foreach d in first last {
    quietly summarize R if decile == "`d'", meanonly
    pnum "B4" "Average rent, `d' decile (EUR/m2)" r(mean)
    quietly summarize pop if decile == "`d'", meanonly
    pnum "B4" "Residents, `d' decile" r(mean)
}
restore

*------------------------------------------------------------------------------*
* B5. ALTERNATIVE TAX ASSUMPTIONS (Appendix: Further Analysis)
*     Median net income under four tax-credit scenarios (dip, pen, aut, nod)
*     and a scenario calibrated to the taxes actually paid in Milan (DS312):
*        k_t = actual taxes / taxes of the employee model (all taxpayers)
*        Y~cal_t = Y_t - k_t x (Y_t - Y~dip_t)
*     For each scenario, share of residents in NILs where a 60 m2 rent exceeds
*     40% of net income (30% of gross income for the gross version).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "B5 - ALTERNATIVE TAX ASSUMPTIONS" _n "{hline 78}"
* --- B5.1 median net income by scenario (same interpolation as Eq. 2) ---
use "$WORK/milano_income_classes.dta", clear
gen double avg = amt/n
gen double share = (ntot/2 - cum0)/n if inmed
gen double med_gross = lo + share*(hi - lo) if inmed
foreach s in dip pen aut nod {
    netinc lo, year(year) type(`s') gen(nlo_`s')
    netinc hi, year(year) type(`s') gen(nhi_`s')
    replace nlo_`s' = lo if lo < 0
    gen double med_`s' = nlo_`s' + share*(nhi_`s' - nlo_`s') if inmed
}
collapse (max) y_med = med_gross ymed_dip = med_dip ymed_pen = med_pen ymed_aut = med_aut ///
    ymed_nod = med_nod, by(year)
format y_med ymed_* %9.0fc
list, noobs sep(0)
save "$WORK/milano_income_net.dta", replace

* --- B5.2 shares of residents above the threshold by scenario ---
use "$WORK/aff_nil_year.dta", clear
keep if balanced
merge m:1 year using "$WORK/milano_income_net.dta", keepusing(ymed_*) keep(match) nogen
foreach s in dip pen aut nod {
    gen double An_`s' = 12*60*R/ymed_`s'
    gen double p40_`s' = pop*(An_`s' > $THR) if !missing(An_`s')
}
assert reldif(An_dip, A60) < 1e-6 if !missing(A60)     // baseline = main index
gen double p30_gross = pop*(A60g > .30) if !missing(A60g)
gen double pop_ok = pop if !missing(A60g)
collapse (sum) p40_* p30_gross pop_ok, by(year)
foreach v of varlist p40_* p30_gross {
    local nm = subinstr("`v'", "p", "sh", 1)
    gen double `nm' = `v'/pop_ok
}
keep year sh*
tempfile shares
save `shares'

* --- B5.3 actual taxes (DS312) vs taxes of the model ---
import delimited using "$RAW/ds312_variabili_irpef_addizionali.csv", clear ///
    delimiter(";") varnames(1) encoding("utf-8")
rename (annodiimposta variabile frequenza ammontareineuro) (year var freq amt)
keep if inrange(year, $Y0, $Y1)
gen str8 k = ""
replace k = "imp"   if var == "Reddito imponibile"
replace k = "irp"   if var == "Imposta netta"
replace k = "impad" if var == "Reddito imponibile addizionale"
replace k = "reg"   if var == "Addizionale regionale dovuta"
replace k = "com"   if var == "Addizionale comunale dovuta"
assert k != ""
keep year k amt
reshape wide amt, i(year) j(k) string
rename (amtirp amtreg amtcom) (act_irp act_reg act_com)
keep year act_irp act_reg act_com
tempfile act
save `act'
* model taxes: each class at its average income, employee tax credits
use "$WORK/milano_income_classes.dta", clear
gen double avg = amt/n
netinc avg, year(year) type(dip) gen(nt_dip) irpout(i_dip) regout(r_dip) comout(c_dip)
foreach v in i r c {
    replace `v'_dip = n*`v'_dip
}
collapse (sum) amt i_dip r_dip c_dip, by(year)
merge 1:1 year using `act', assert(match) nogen
gen double eff_act = (act_irp + act_reg + act_com)/amt     // actual average tax rate
gen double eff_dip = (i_dip + r_dip + c_dip)/amt           // simulated average tax rate
gen double k_cal = (act_irp + act_reg + act_com)/(i_dip + r_dip + c_dip)
format eff_* k_cal %5.3f
list year eff_act eff_dip k_cal, noobs sep(0)
quietly summarize eff_dip
pnum "B5" "Simulated average tax rate, employee credits, $Y0-$Y1 mean (%)" 100*r(mean)
quietly summarize eff_act
pnum "B5" "Actual average tax rate (DS312), $Y0-$Y1 mean (%)" 100*r(mean)
quietly summarize k_cal
pnum "B5" "Calibration ratio k, minimum" r(min)
pnum "B5" "Calibration ratio k, maximum" r(max)
keep year k_cal
export delimited using "$TAB/tax_calibration_ratio.csv", replace

* --- B5.4 calibrated scenario ---
merge 1:1 year using "$WORK/milano_income_net.dta", keepusing(y_med ymed_dip) keep(match) nogen
gen double ymed_cal = y_med - k_cal*(y_med - ymed_dip)
tempfile cal
save `cal'
use "$WORK/aff_nil_year.dta", clear
keep if balanced
merge m:1 year using `cal', keep(match) nogen
gen double p40 = pop*(12*60*R/ymed_cal > $THR) if !missing(R)
gen double pop_ok = pop if !missing(R)
collapse (sum) p40 pop_ok (first) ymed_cal, by(year)
gen double sh40_cal = p40/pop_ok
keep year ymed_cal sh40_cal
merge 1:1 year using `shares', nogen
merge 1:1 year using "$WORK/milano_income_net.dta", nogen

* --- B5.5 table: median income 2024 and shares in 2015, 2022, 2024 ---
preserve
keep if inlist(year, 2015, 2022, 2024)
capture frame drop tb
frame create tb str40 scenario double inc2024 sh2015 sh2022 sh2024
capture program drop taxrow
program define taxrow
    args lab incvar shvar
    quietly summarize `incvar' if year == 2024, meanonly
    local inc = r(mean)
    foreach y in 2015 2022 2024 {
        quietly summarize `shvar' if year == `y', meanonly
        local s`y' = r(mean)
    }
    frame post tb ("`lab'") (`inc') (`s2015') (`s2022') (`s2024')
end
taxrow "Employee tax credits (baseline)" ymed_dip sh40_dip
taxrow "Calibrated to actual taxes"      ymed_cal sh40_cal
taxrow "Pension tax credits"             ymed_pen sh40_pen
taxrow "Self-employment tax credits"     ymed_aut sh40_aut
taxrow "No tax credits"                  ymed_nod sh40_nod
taxrow "Gross income, 30% threshold"     y_med    sh30_gross
frame tb: save "$WORK/tab_tax.dta", replace
use "$WORK/tab_tax.dta", clear
format inc2024 %9.0fc
format sh* %4.2f
list, noobs sep(0)
export delimited using "$TAB/tableS_tax_assumptions.csv", replace
restore


*==============================================================================*
* PART C - THE M4 LINE: DIFFERENCE-IN-DIFFERENCES WITH STAGGERED OPENINGS
*==============================================================================*

*------------------------------------------------------------------------------*
* C0. ESTIMATION PROGRAMS
*------------------------------------------------------------------------------*
* m4tlab: label of a period (2023.5 -> 2023S2 if step is 0.5; year otherwise)
capture program drop m4tlab
program define m4tlab, rclass
    args t step
    if `step' == 0.5 return local s = string(floor(`t' + 1e-6)) + "S" + string(1 + round(2*(`t' - floor(`t' + 1e-6))))
    else return local s = string(round(`t'))
end

* csatt: Callaway-Sant'Anna estimator with reference period g - gap x step
*   For each opening group g and period t (Eq. 4):
*     ATT(g,t) = mean[Y_t - Y_(g-1)] treated g - mean[Y_t - Y_(g-1)] controls
*   controls C(g,t) = units in the sample never exposed or opening after
*   max(t, g-1) (option never: never-exposed units only).
*   r(att) = average of ATT(g,t) for t from g to tmax, each weighted by the
*            number of treated units of the group n_g (Eq. 5);
*   r(pre) = same average over t = g-prewin ... g-2 (pre-opening placebo);
*   esframe() stores every ATT(g,t) with n_g (for the event study, Eq. 6).
capture program drop csatt
program define csatt, rclass
    syntax varname, Unit(varname) Time(varname) Cohort(varname) Sample(varname) ///
        Step(real) Tmax(real) [Prewin(integer 8) ESframe(string) NEVer Gap(integer 1)]
    local y `varlist'
    tempvar yb dy trt ctl mT mC
    quietly levelsof `cohort' if `cohort' > 0 & `sample', local(G)
    local num 0
    local den 0
    local nump 0
    local denp 0
    local postd
    if "`esframe'" != "" {
        capture frame drop `esframe'
        frame create `esframe' double g double t double att long nT
    }
    foreach g of local G {
        local b = `g' - `gap'*`step'                     // reference period
        quietly {
            capture drop `yb' `dy' `trt' `ctl' `mT' `mC'
            * outcome in the reference period and change since then
            bysort `unit': egen double `yb' = max(cond(abs(`time' - `b') < 1e-6, `y', .))
            gen double `dy' = `y' - `yb' if `sample'
            gen byte `trt' = abs(`cohort' - `g') < 1e-6 & `sample'
            if "`never'" != "" gen byte `ctl' = `sample' & `cohort' == 0
            else gen byte `ctl' = `sample' & !`trt' & (`cohort' == 0 | `cohort' > max(`time', `b') + 1e-6)
            * unweighted means across treated and across control units, by period
            bysort `time': egen double `mT' = mean(cond(`trt', `dy', .))
            bysort `time': egen double `mC' = mean(cond(`ctl', `dy', .))
            count if `trt' & abs(`time' - `b') < 1e-6 & !missing(`yb')
            local ng = r(N)
            levelsof `time' if `time' <= `tmax' + 1e-6, local(T)
        }
        if `ng' == 0 continue
        local np 0
        local tp1 .
        local tp2 .
        foreach t of local T {
            quietly summarize `mT' if abs(`time' - `t') < 1e-6, meanonly
            local a = r(mean)
            quietly summarize `mC' if abs(`time' - `t') < 1e-6, meanonly
            local a = `a' - r(mean)                       // ATT(g,t)
            if missing(`a') continue
            if `t' >= `g' - 1e-6 {
                local num = `num' + `ng'*`a'
                local den = `den' + `ng'
                local ++np
                local tp1 = min(`tp1', `t')
                local tp2 = cond(missing(`tp2'), `t', max(`tp2', `t'))
            }
            if `t' <= `b' - `step' + 1e-6 & `t' >= `g' - `prewin'*`step' - 1e-6 {
                local nump = `nump' + `ng'*`a'
                local denp = `denp' + `ng'
            }
            if "`esframe'" != "" frame post `esframe' (`g') (`t') (`a') (`ng')
        }
        m4tlab `g' `step'
        local gl `r(s)'
        if `np' > 0 {
            m4tlab `tp1' `step'
            local l1 `r(s)'
            m4tlab `tp2' `step'
            local postd "`postd' g`gl'(`ng'): `l1'-`r(s)' (`np');"
        }
        else local postd "`postd' g`gl'(`ng'): no post period;"
    }
    return scalar att = cond(`den' > 0, `num'/`den', .)
    return scalar pre = cond(`denp' > 0, `nump'/`denp', .)
    return local post = strtrim("`postd'")
end

* m4_perm (Mata): random reassignment of the opening-group labels across the
* units of the sample (the number of units per group stays fixed). Before
* every draw the data are sorted by unit and period: otherwise the row order,
* and hence the permutation, would depend on how Stata broke ties in earlier
* sorts (c(sortseed)), i.e. on everything run before in the session.
capture mata: mata drop m4_perm()
mata:
void m4_perm(string scalar c, string scalar sel, string scalar out)
{
    real colvector v
    v = st_data(., c, sel)
    st_store(., out, sel, jumble(v))
}
end

* m4_crit (Mata): 95th percentile of the absolute permuted estimates, c
capture mata: mata drop m4_crit()
mata:
real scalar m4_crit(real colvector e)
{
    real colvector a
    a = sort(abs(select(e, e :< .)), 1)
    if (rows(a) == 0) return(.)
    return(a[ceil(0.95*rows(a))])
}
end

* m4cs_init: frame collecting the estimates
capture program drop m4cs_init
program define m4cs_init
    capture frame drop m4cs
    frame create m4cs str90 spec str16 outcome double att double p_perm double pre double p_perm_pre ///
        long nT long nC double ci_lo double ci_hi double crit5 long nperm str70 metodo str20 periodi str160 post
end

* m4run: estimate + permutation test (Eq. 7) + approximate 95% CI (att +/- c)
*   p = (1 + #{|ATT_p| >= |ATT|}) / (1 + B); same for the placebo
capture program drop m4run
program define m4run
    syntax varname, Unit(varname) Time(varname) Cohort(varname) Sample(varname) ///
        Step(real) Tmax(real) Spec(string) Perms(integer) [Prewin(integer 8) ESframe(string) NEVer Gap(integer 1)]
    local y `varlist'
    csatt `y', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') ///
        tmax(`tmax') prewin(`prewin') esframe(`esframe') `never' gap(`gap')
    local att = r(att)
    local pre = r(pre)
    local post `"`r(post)'"'
    tempvar first cpf cp
    quietly {
        bysort `unit' (`time'): gen byte `first' = _n == 1 & `sample'
        count if `first' & `cohort' > 0
        local nT = r(N)
        count if `first' & `cohort' == 0
        local nC = r(N)
        summarize `time' if `sample' & !missing(`y'), meanonly
        local t0 = r(min)
        local t1 = min(`tmax', r(max))
    }
    m4tlab `t0' `step'
    local per `r(s)'
    m4tlab `t1' `step'
    local per "`per'-`r(s)'"
    local ext 0
    local extp 0
    local ok 0
    mata: __m4e = J(0, 1, .)
    forvalues j = 1/`perms' {
        quietly {
            capture drop `cpf' `cp'
            sort `unit' `time'          // fixed row order: the draw depends only on the seed
            gen double `cpf' = .
            mata: m4_perm("`cohort'", "`first'", "`cpf'")
            bysort `unit': egen double `cp' = max(`cpf')
        }
        csatt `y', unit(`unit') time(`time') cohort(`cp') sample(`sample') step(`step') ///
            tmax(`tmax') prewin(`prewin') `never' gap(`gap')
        if !missing(r(att)) {
            local ++ok
            mata: __m4e = __m4e \ `r(att)'
            if abs(r(att)) >= abs(`att') - 1e-12 local ++ext
            if abs(r(pre)) >= abs(`pre') - 1e-12 local ++extp
        }
    }
    mata: st_local("crit", strofreal(m4_crit(__m4e), "%21.0g"))
    local p = (`ext' + 1)/(`ok' + 1)
    local pp = (`extp' + 1)/(`ok' + 1)
    local met = cond("`never'" != "", "permutation (`ok'), never-exposed controls only", "permutation of opening groups (`ok')")
    frame post m4cs ("`spec'") ("`y'") (`att') (`p') (`pre') (`pp') (`nT') (`nC') ///
        (`att' - `crit') (`att' + `crit') (`crit') (`ok') ("`met'") ("`per'") ("`post'")
    di as txt "  -> " as res "`spec'" as txt " [`y']: estimate " as res %8.4f `att' ///
        as txt " [95% CI " %7.4f `att' - `crit' ", " %7.4f `att' + `crit' "]  perm. p = " as res %5.3f `p' ///
        as txt "   placebo " as res %8.4f `pre' as txt "  perm. p = " as res %5.3f `pp' ///
        as txt "   treated " `nT' "  never-exposed controls " `nC' "   periods `per'"
    di as txt "     post-opening periods by group: `post'"
end

* m4invert: exact 95% CI by inverting the permutation test under a constant
* additive effect delta (Fisher; Imbens and Rubin 2015, ch. 5): delta is in
* the CI if the test applied to Y - delta x D (D = 1 for treated units after
* opening) does not reject at 5%. Bounds found by bisection; the same
* permutations are used for every delta (same seed).
capture program drop m4perm_p
program define m4perm_p, rclass
    syntax varname, Unit(varname) Time(varname) Cohort(varname) Sample(varname) ///
        Step(real) Tmax(real) Perms(integer) Seed(string)
    local y `varlist'
    csatt `y', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') tmax(`tmax')
    local att = r(att)
    tempvar first cpf cp
    quietly bysort `unit' (`time'): gen byte `first' = _n == 1 & `sample'
    set seed `seed'
    local ext 0
    local ok 0
    forvalues j = 1/`perms' {
        quietly {
            capture drop `cpf' `cp'
            sort `unit' `time'          // fixed row order: the draw depends only on the seed
            gen double `cpf' = .
            mata: m4_perm("`cohort'", "`first'", "`cpf'")
            bysort `unit': egen double `cp' = max(`cpf')
        }
        csatt `y', unit(`unit') time(`time') cohort(`cp') sample(`sample') step(`step') tmax(`tmax')
        if !missing(r(att)) {
            local ++ok
            if abs(r(att)) >= abs(`att') - 1e-12 local ++ext
        }
    }
    return scalar p = (`ext' + 1)/(`ok' + 1)
    return scalar att = `att'
end

capture program drop m4invert
program define m4invert, rclass
    syntax varname, Unit(varname) Time(varname) Cohort(varname) Sample(varname) ///
        Step(real) Tmax(real) Perms(integer) Seed(string) Lo(real) Hi(real) [Tol(real 0.001)]
    local y `varlist'
    tempvar D ys
    quietly gen byte `D' = `cohort' > 0 & !missing(`cohort') & `time' >= `cohort' - 1e-6
    csatt `y', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') tmax(`tmax')
    local att = r(att)
    foreach side in lo hi {
        * a = inside the CI (p > 0.05), b = outside (p <= 0.05)
        local a = `att'
        local b = cond("`side'" == "lo", `lo', `hi')
        capture drop `ys'
        quietly gen double `ys' = `y' - `b'*`D'
        m4perm_p `ys', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') ///
            tmax(`tmax') perms(`perms') seed(`seed')
        if r(p) > 0.05 {
            di as error "  m4invert: delta = `b' not rejected; widen the search interval"
            return scalar `side' = .
            continue
        }
        while abs(`b' - `a') > `tol' {
            local m = (`a' + `b')/2
            capture drop `ys'
            quietly gen double `ys' = `y' - `m'*`D'
            m4perm_p `ys', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') ///
                tmax(`tmax') perms(`perms') seed(`seed')
            if r(p) > 0.05 local a = `m'
            else local b = `m'
        }
        return scalar `side' = (`a' + `b')/2
    }
    return scalar att = `att'
end

* m4groups: opening group of an area = first section with exposure >= threshold
*   e1, e2, e3 = share of the area's grid points newly served by section 1, 2, 3
*   cohort = first treated period; 0 = never exposed; . = excluded (partially
*   exposed or already served by other lines)
capture program drop m4groups
program define m4groups
    args unitvar t1 t2 t3
    collapse (mean) e1 e2 e3 eany enew (count) npts = pid, by(`unitvar')
    gen double cohort = .
    replace cohort = `t3' if e3 >= $M4_TREAT
    replace cohort = `t2' if e2 >= $M4_TREAT
    replace cohort = `t1' if e1 >= $M4_TREAT
    replace cohort = 0 if eany == 0
end

* m4power: critical value c and minimum detectable effect at 80% power (Eq. 8)
*   MDE80 = smallest d such that |d + e_p| >= c for 80% of the permuted
*   estimates e_p; Monte Carlo error by bootstrap of the permuted estimates
capture mata: mata drop m4_mde()
mata:
void m4_mde(string scalar v)
{
    real colvector e, a, eb, ab, cs, ds
    real scalar c, d, step, pw, b, n, cb, db, pb
    e = st_data(., v)
    a = sort(abs(e), 1)
    c = a[ceil(0.95*rows(a))]
    step = c/400
    d = 0
    pw = 0
    while (pw < 0.8 & d < 10*c) {
        d = d + step
        pw = mean((abs(d :+ e) :>= c))
    }
    st_numscalar("r_c", c)
    st_numscalar("r_mde80", d)
    st_numscalar("r_sd", sqrt(variance(e)))
    n = rows(e)
    cs = J(200, 1, .)
    ds = J(200, 1, .)
    for (b = 1; b <= 200; b++) {
        eb = e[ceil(runiform(n, 1)*n)]
        ab = sort(abs(eb), 1)
        cb = ab[ceil(0.95*n)]
        db = 0
        pb = 0
        while (pb < 0.8 & db < 10*cb) {
            db = db + cb/400
            pb = mean((abs(db :+ eb) :>= cb))
        }
        cs[b] = cb
        ds[b] = db
    }
    st_numscalar("r_c_se", sqrt(variance(cs)))
    st_numscalar("r_mde_se", sqrt(variance(ds)))
}
end

capture program drop m4power
program define m4power
    syntax varname, Unit(varname) Time(varname) Cohort(varname) Sample(varname) ///
        Step(real) Tmax(real) Perms(integer) Label(string)
    local y `varlist'
    csatt `y', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') tmax(`tmax')
    local att = r(att)
    tempvar first cpf cp
    quietly bysort `unit' (`time'): gen byte `first' = _n == 1 & `sample'
    capture frame drop pw
    frame create pw double e
    forvalues j = 1/`perms' {
        quietly {
            capture drop `cpf' `cp'
            sort `unit' `time'          // fixed row order: the draw depends only on the seed
            gen double `cpf' = .
            mata: m4_perm("`cohort'", "`first'", "`cpf'")
            bysort `unit': egen double `cp' = max(`cpf')
        }
        csatt `y', unit(`unit') time(`time') cohort(`cp') sample(`sample') step(`step') tmax(`tmax')
        if !missing(r(att)) frame post pw (r(att))
    }
    frame pw {
        quietly count
        local n = r(N)
        mata: m4_mde("e")
    }
    m4tlab `tmax' `step'
    frame post m4pw ("`label'") ("`y'") (`att') (r_c) (r_mde80) (r_sd) (`n') (r_c_se) (r_mde_se) ("to `r(s)'")
    di as txt "  -> " as res "`label'" as txt " [`y']: estimate " as res %8.4f `att' ///
        as txt "   5% critical value c " as res %7.4f r_c as txt " (MC se " %6.4f r_c_se ")" ///
        as txt "   MDE80 " as res %7.4f r_mde80 as txt " (MC se " %6.4f r_mde_se ")"
end

* esagg: event study from the ATT(g,t) of csatt (Eq. 6)
*   ES(e) = sum_g n_g ATT(g, g+e) / sum_g n_g, over the groups observed at e
capture program drop esagg
program define esagg
    args fr step emin emax
    frame `fr' {
        gen double e = round((t - g)/`step')
        keep if inrange(e, `emin', `emax')
        gen double wa = att*nT
        gen byte one = 1
        collapse (sum) wa nT ng = one, by(e)
        gen double att = wa/nT
        drop wa
    }
end

* esrun: event study with permutation bands
*   pointwise 95%: ES(e) +/- c_e, c_e = 95th percentile of |ES_perm(e)|
*   simultaneous 95% (sup-t): ES(e) +/- c_sup x sd_e, sd_e = s.d. of
*   ES_perm(e), c_sup = 95th percentile of max_e |ES_perm(e)|/sd_e
capture program drop esrun
program define esrun
    syntax varname, Unit(varname) Time(varname) Cohort(varname) Sample(varname) ///
        Step(real) Tmax(real) Perms(integer) Emin(integer) Emax(integer) Name(string)
    local y `varlist'
    capture frame drop es0
    csatt `y', unit(`unit') time(`time') cohort(`cohort') sample(`sample') step(`step') ///
        tmax(`tmax') esframe(es0)
    esagg es0 `step' `emin' `emax'
    capture frame drop acc
    frame create acc long j double e double att
    tempvar first cpf cp
    quietly bysort `unit' (`time'): gen byte `first' = _n == 1 & `sample'
    forvalues j = 1/`perms' {
        quietly {
            capture drop `cpf' `cp'
            sort `unit' `time'          // fixed row order: the draw depends only on the seed
            gen double `cpf' = .
            mata: m4_perm("`cohort'", "`first'", "`cpf'")
            bysort `unit': egen double `cp' = max(`cpf')
        }
        capture frame drop esp
        csatt `y', unit(`unit') time(`time') cohort(`cp') sample(`sample') step(`step') ///
            tmax(`tmax') esframe(esp)
        esagg esp `step' `emin' `emax'
        frame esp {
            quietly count
            forvalues r = 1/`r(N)' {
                frame post acc (`j') (e[`r']) (att[`r'])
            }
        }
    }
    frame acc {
        * the reference e = -1 is 0 in every permutation: excluded from the bands
        quietly drop if e == -1
        gen double a = abs(att)
        preserve
        bysort e (a): gen long nperm = _N
        by e: egen double sd = sd(att)
        by e: keep if _n == ceil(0.95*_N)
        rename a c
        keep e c sd nperm
        tempfile cs
        save `cs'
        restore
        merge m:1 e using `cs', nogen
        gen double tt = a/sd
        collapse (max) M = tt, by(j)
        sort M
        local csup = M[ceil(0.95*_N)]
    }
    frame es0 {
        merge 1:1 e using `cs', nogen
        gen double ci_lo = att - c
        gen double ci_hi = att + c
        gen double cs_lo = att - `csup'*sd
        gen double cs_hi = att + `csup'*sd
        foreach v in ci_lo ci_hi cs_lo cs_hi {
            replace `v' = 0 if e == -1
        }
        gen double c_sup = `csup'
        gen str12 outcome = "`name'"
        rename nT n_units
        rename ng n_groups
        keep outcome e att ci_lo ci_hi cs_lo cs_hi n_units n_groups nperm c_sup
        tempfile out
        save `out'
    }
    frame esout {
        append using `out'
    }
    di as txt "  -> event study `name': c_sup = " %5.3f `csup' "  (permutations `perms')"
end

* sdrun: synthetic DiD (sdid, Pailanir, Clarke and Ciccia), classic DiD and
* synthetic control on the same sample, with placebo standard errors.
*   pre = mean over g-8..g-2 of [(treated - control)_t - (treated - control)_(g-1)],
*   control = the method's (weighted) control; neff = effective number of
*   control units (1/sum w^2), wmax = largest unit weight
capture program drop sdlab
program define sdlab, rclass
    args v semestri
    if `semestri' return local s = string(floor(`v'/2)) + "S" + string(`v' - 2*floor(`v'/2) + 1)
    else return local s = string(`v')
end

capture program drop sdrun
program define sdrun
    syntax varname, Unit(varname) Time(varname) Treat(varname) Campione(string) Reps(integer) ///
        Semestri(integer) [Labelvar(varname)]
    local y `varlist'
    quietly {
        bysort `unit': egen byte __tr = max(`treat')
        bysort `unit' (`time'): gen byte __f = _n == 1
        count if __f & __tr
        local nT = r(N)
        count if __f & !__tr
        local nC = r(N)
        bysort `unit': egen double __a = min(cond(`treat', `time', .))
        summarize `time', meanonly
        local tmn = r(min)
        local tmx = r(max)
    }
    sdlab `tmn' `semestri'
    local per `r(s)'
    sdlab `tmx' `semestri'
    local per "`per'-`r(s)'"
    foreach m in sdid did sc {
        sdid `y' `unit' `time' `treat', vce(placebo) reps(`reps') seed($SEED) method(`m')
        local att = e(ATT)
        local se = e(se)
        local p = 2*normal(-abs(`att'/`se'))
        capture matrix __S = e(series)
        if _rc matrix __S = J(1, 2*rowsof(e(adoption)) + 1, .)
        matrix __A = e(adoption)
        matrix __O = e(omega)
        matrix __L = e(lambda)
        local num 0
        local den 0
        local ne 0
        local wm 0
        forvalues k = 1/`=rowsof(__A)' {
            local a = __A[`k', 1]
            quietly count if __f & abs(__a - `a') < 1e-6
            local ng = r(N)
            * columns of e(series): time, then Yco and Ytr for each group
            local cco = 2*`k'
            local ctr = 2*`k' + 1
            local db .
            forvalues r = 1/`=rowsof(__S)' {
                if abs(__S[`r', 1] - (`a' - 1)) < 1e-6 local db = __S[`r', `ctr'] - __S[`r', `cco']
            }
            local s 0
            local c 0
            forvalues r = 1/`=rowsof(__S)' {
                local tt = __S[`r', 1]
                if `tt' >= `a' - 8 - 1e-6 & `tt' <= `a' - 2 + 1e-6 {
                    local s = `s' + (__S[`r', `ctr'] - __S[`r', `cco']) - `db'
                    local ++c
                }
            }
            if `c' > 0 & !missing(`db') {
                local num = `num' + `ng'*`s'/`c'
                local den = `den' + `ng'
            }
            * unit weights of group k (the last row of e(omega) holds the ids)
            local s2 0
            local mx 0
            forvalues r = 1/`=rowsof(__O) - 1' {
                local w = __O[`r', `k']
                if missing(`w') continue
                local s2 = `s2' + `w'^2
                local mx = max(`mx', `w')
                if "`m'" == "sdid" & `w' > 0.001 {
                    local idv = __O[`r', colsof(__O)]
                    local idl = "`idv'"
                    if "`labelvar'" != "" quietly levelsof `labelvar' if `unit' == `idv', local(idl) clean
                    sdlab `a' `semestri'
                    frame post sdw ("`campione'") ("`y'") ("unit") ("`r(s)'") ("`idl'") (`w')
                }
            }
            local ne = `ne' + (`s2' > 0)/max(`s2', 1e-12)/rowsof(__A)
            local wm = max(`wm', `mx')
            * time weights
            if "`m'" == "sdid" {
                forvalues r = 1/`=rowsof(__L) - 1' {
                    local w = __L[`r', `k']
                    if `w' > 0.001 & !missing(`w') {
                        sdlab `=__L[`r', colsof(__L)]' `semestri'
                        local tl `r(s)'
                        sdlab `a' `semestri'
                        frame post sdw ("`campione'") ("`y'") ("period") ("`r(s)'") ("`tl'") (`w')
                    }
                }
            }
        }
        local pre = cond(`den' > 0, `num'/`den', .)
        if "`m'" == "did" local wm = .
        if "`m'" == "did" local ne = .
        frame post sd ("`campione'") ("`y'") ("`m'") (`att') (`se') (`p') (`att' - 1.96*`se') (`att' + 1.96*`se') ///
            (`pre') (`nT') (`nC') (`ne') (`wm') ("placebo standard error (`reps' replications)") ("`per'")
        di as txt "  -> `campione' [`y'] " as res "`m'" as txt ": estimate " as res %8.4f `att' ///
            as txt " [95% CI " %7.4f `att' - 1.96*`se' ", " %7.4f `att' + 1.96*`se' "]  p " %5.3f `p' ///
            "  pre-trend " %7.4f `pre' "   treated `nT', controls `nC', periods `per'"
    }
    drop __tr __f __a
end

* pnrow: stores estimate (%), CI, p and placebo of one row of frame m4cs
capture program drop pnrow
program define pnrow
    args r step lab pct
    frame m4cs {
        local b = att[`r']
        local lo = ci_lo[`r']
        local hi = ci_hi[`r']
        local p = p_perm[`r']
        local pre = pre[`r']
        local pp = p_perm_pre[`r']
    }
    if "`pct'" == "pct" {
        pnum "`step'" "`lab': estimate (%)" 100*(exp(`b') - 1)
        pnum "`step'" "`lab': approx. 95% CI low (%)" 100*(exp(`lo') - 1)
        pnum "`step'" "`lab': approx. 95% CI high (%)" 100*(exp(`hi') - 1)
    }
    else {
        pnum "`step'" "`lab': estimate" `b'
        pnum "`step'" "`lab': approx. 95% CI low" `lo'
        pnum "`step'" "`lab': approx. 95% CI high" `hi'
    }
    pnum "`step'" "`lab': permutation p" `p'
    if !missing(`pre') {
        pnum "`step'" "`lab': pre-opening placebo" `pre'
        pnum "`step'" "`lab': placebo permutation p" `pp'
    }
end

*------------------------------------------------------------------------------*
* C1. TREATMENT, MATCHED CONTROLS AND PANELS
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C1 - M4 TREATMENT, CONTROLS AND PANELS" _n "{hline 78}"
* --- C1.1 NIL composition in 2014 (matching variables for NILs) ---
*     shares aged 0-14, 25-39, 65+, foreign, high-income foreign, single-person
*     households, heads under 35, births per 1,000, education 2011;
*     standardised and capped at +/-3 s.d.
use "$WORK/nil_composition_year.dta", clear
bysort nil: egen double pop19 = max(cond(year == 2019, pop27, .))
keep if year == 2014 & pop19 >= $SMALL_NIL
merge 1:1 nil using "$WORK/nil_edu2011.dta", keep(master match) nogen
drop if missing(edu2011)
local X "sh_g0014 sh_g2539 sh_g65 sh_for27 sh_hi sh_fam1_h sh_head35 birth_rate edu2011"
egen byte _miss = rowmiss(`X')
drop if _miss
drop _miss
foreach v of local X {
    quietly summarize `v'
    gen double z_`v' = (`v' - r(mean))/r(sd)
    replace z_`v' = max(min(z_`v', 3), -3)
}
di as txt "  NILs with composition data: " _N
keep nil z_*
save "$WORK/nil_typology.dta", replace

* --- C1.2 m4build: treatment, groups, matching and panels ---
*   1. Stations (DS535): M4 stations by section (1 Linate-Dateo, 26/11/2022;
*      2 Tricolore-San Babila, 04/07/2023; 3 San Babila-San Cristoforo,
*      12/10/2024) and stations of lines M1, M2, M3, M5.
*   2. A grid point is newly served by section k if it lies within `radius' m
*      of a station of section k and more than `radius' m from any station of
*      other lines (haversine distance). E_zk = share of the zone's points newly
*      served by section k. Treated: E_zk >= `treat' (first such section);
*      never exposed: no point within `radius' m of any M4 station.
*      First treated period: zones (semesters) 2023S1, 2023S2, 2025S1;
*      NILs (years) 2023, 2024, 2025.
*   3. Zone panel: OMI zones with a rent in every semester 2014S2-2026S1.
*      Each treated zone is matched to the 3 never-exposed zones closest in
*      Euclidean distance on standardised pre-metro covariates: log rent and
*      price 2014-2016, rent growth 2014S2-2019S2, 2014 shares of foreign
*      residents, aged 65+ and single-person households (NIL shares mapped to
*      zones with the grid).
*      Samples: s_match = treated + matched controls (main); s_all = treated +
*      all never exposed; s_nyt = M4 zones only (later sections as controls).
*   4. NIL panel (years 2008-2024): out-migration r_ac; each M4 NIL matched to
*      the 3 never-exposed NILs closest on the 2014 composition (C1.1).
capture program drop m4build
program define m4build
    args radius treat tag
    global M4_RADIUS `radius'
    global M4_TREAT `treat'
    local TAG = cond("`tag'" == "", "", "_`tag'")
    local NMATCH 3
    * 1. stations
    import delimited using "$RAW/ds535_tpl_metrofermate.csv", clear delimiter(";") ///
        varnames(1) encoding("utf-8") stringcols(_all)
    rename (long_x_4326 lat_y_4326) (lon lat)
    destring lon lat, replace
    replace nome = ustrupper(ustrtrim(nome))
    replace linee = subinstr(linee, " ", "", .)
    gen byte m4 = strpos("," + linee + ",", ",4,") > 0
    gen byte other = ustrregexm(linee, "[1235]")
    gen byte phase = .
    replace phase = 1 if m4 & inlist(nome, "LINATE AEROPORTO", "REPETTI", "STAZIONE FORLANINI", "ARGONNE", "SUSA", "DATEO")
    replace phase = 2 if m4 & inlist(nome, "TRICOLORE", "SAN BABILA")
    replace phase = 3 if m4 & missing(phase)
    keep if m4 | other
    local n = _N
    forvalues i = 1/`n' {
        local x`i' = lon[`i']
        local y`i' = lat[`i']
        local m4`i' = m4[`i']
        local ot`i' = other[`i']
        local ph`i' = phase[`i']
    }
    * 2. distance of every grid point to the nearest station of each type
    use "$WORK/xwa_grid.dta", clear
    keep pid lon lat zona nil
    local R = 6371000
    local k = _pi/180
    foreach v in d1 d2 d3 d4 doth {
        gen double `v' = .
    }
    forvalues i = 1/`n' {
        tempvar dd
        quietly gen double `dd' = 2*`R'*asin(sqrt(sin((lat - `y`i'')*`k'/2)^2 + ///
            cos(lat*`k')*cos(`y`i''*`k')*sin((lon - `x`i'')*`k'/2)^2))
        if `ot`i'' quietly replace doth = min(doth, `dd')
        if `m4`i'' {
            quietly replace d4 = min(d4, `dd')
            quietly replace d`ph`i'' = min(d`ph`i'', `dd')
        }
        drop `dd'
    }
    forvalues p = 1/3 {
        gen byte e`p' = d`p' <= `radius' & doth > `radius'     // newly served by section p
    }
    gen byte eany = d4 <= `radius'                            // within the catchment of any M4 station
    gen byte enew = d4 <= `radius' & doth > `radius'
    tempfile pts
    save `pts'
    keep if zona != ""
    m4groups zona 2023 2023.5 2025
    tempfile zgroups
    save `zgroups'
    use `pts', clear
    keep if !missing(nil)
    m4groups nil 2023 2024 2025
    tempfile ngroups
    save `ngroups'

    * 3. zone panel; 2014 composition mapped from NILs to zones
    use "$WORK/ds205_nil_year.dta", clear
    keep if year == 2014
    keep nil sh_foreign sh_a65 sh_fam1
    tempfile comp14
    save `comp14'
    use `pts', clear
    keep if zona != "" & !missing(nil)
    merge m:1 nil using `comp14', keep(match) nogen
    collapse (mean) sh_foreign sh_a65 sh_fam1, by(zona)
    tempfile zcomp
    save `zcomp'

    use "$WORK/omi_zone21_sem.dta", clear
    gen double t = year + (sem - 1)/2
    keep if inrange(t, 2014.5, $M4_TLAST)
    gen int tid = round(2*t)
    gen double lnR = ln(R)
    gen double lnP = ln(P)
    bysort zona: egen int nR = count(lnR)
    quietly summarize nR
    keep if nR == r(max)                 // zones with a rent in every semester
    drop nR
    merge m:1 zona using `zgroups', keep(match) nogen
    merge m:1 zona using `zcomp', keep(master match) nogen
    encode zona, gen(zid)
    * pre-metro covariates for matching
    bysort zona: egen double x_lnR = mean(cond(t <= 2016.5, lnR, .))
    bysort zona: egen double x_lnP = mean(cond(t <= 2016.5, lnP, .))
    bysort zona: egen double lnR14 = max(cond(abs(t - 2014.5) < 1e-6, lnR, .))
    bysort zona: egen double lnR19 = max(cond(abs(t - 2019.5) < 1e-6, lnR, .))
    gen double x_dlnR = lnR19 - lnR14
    drop lnR14 lnR19
    preserve
    bysort zona: keep if _n == 1
    keep zona cohort x_lnR x_lnP x_dlnR sh_foreign sh_a65 sh_fam1
    foreach v in x_lnR x_lnP x_dlnR sh_foreign sh_a65 sh_fam1 {
        quietly summarize `v'
        gen double z_`v' = (`v' - r(mean))/r(sd)
    }
    tempfile zc
    save `zc'
    * Euclidean distance on standardised covariates: treated x never-exposed zones
    keep if cohort > 0 & !missing(cohort)
    keep zona z_*
    rename (zona z_*) (zt t_*)
    tempfile tz
    save `tz'
    use `zc', clear
    keep if cohort == 0
    keep zona z_*
    cross using `tz'
    gen double dist = 0
    foreach v in x_lnR x_lnP x_dlnR sh_foreign sh_a65 sh_fam1 {
        replace dist = dist + (z_`v' - t_`v')^2
    }
    bysort zt (dist): gen int rk = _n
    keep if rk <= `NMATCH'
    di as txt _n "  Matched controls (3 closest never-exposed zones for each treated zone):"
    list zt zona dist, noobs sepby(zt)
    keep zona
    duplicates drop
    gen byte matched = 1
    tempfile mt
    save `mt'
    restore
    merge m:1 zona using `mt', keep(master match) nogen
    replace matched = 0 if missing(matched)
    gen byte s_all = !missing(cohort)
    gen byte s_match = cohort > 0 & !missing(cohort) | matched
    gen byte s_nyt = cohort > 0 & !missing(cohort)
    * list of zones and their role
    preserve
    bysort zona: keep if _n == 1
    merge 1:1 zona using "$WORK/omi_zone_dict.dta", keep(master match) nogen keepusing(zona_descr)
    gen str26 role = cond(missing(cohort), "excluded", cond(cohort == 0, cond(matched, "never exposed (matched)", "never exposed"), ///
        "opening " + string(cohort, "%6.1f")))
    sort cohort zona
    list zona role e1 e2 e3 eany zona_descr, noobs sep(0) abbrev(12)
    export delimited zona role cohort e1 e2 e3 eany matched x_lnR x_dlnR x_lnP sh_foreign sh_a65 sh_fam1 zona_descr ///
        using "$TAB/m4_zone_groups`TAG'.csv", replace
    restore
    save "$WORK/m4_zone_panel`TAG'.dta", replace

    * 4. NIL panel
    use "$WORK/nil_composition_year.dta", clear
    merge 1:1 nil year using "$WORK/ds205_nil_year.dta", keepusing(r_ac) keep(master match) nogen
    gen double pop = pop27
    keep if inrange(year, 2008, 2024)
    bysort nil: egen double pop19 = max(cond(year == 2019, pop, .))
    drop if pop19 < $SMALL_NIL
    merge m:1 nil using `ngroups', keep(match) nogen
    gen byte s_nil = !missing(cohort)
    gen byte matchedn = 0
    preserve
    bysort nil: keep if _n == 1
    keep nil cohort
    merge 1:1 nil using "$WORK/nil_typology.dta", keep(match) nogen keepusing(z_*)
    tempfile nz
    save `nz'
    keep if cohort > 0 & !missing(cohort)
    keep nil z_*
    rename (nil z_*) (nt t_*)
    tempfile nt
    save `nt'
    use `nz', clear
    keep if cohort == 0
    keep nil z_*
    cross using `nt'
    gen double dist = 0
    foreach v of varlist z_* {
        local s = substr("`v'", 3, .)
        replace dist = dist + (`v' - t_`s')^2
    }
    bysort nt (dist): gen int rk = _n
    keep if rk <= `NMATCH'
    di as txt _n "  M4 NILs and their 3 closest never-exposed NILs (2014 composition):"
    list nt nil dist, noobs sepby(nt)
    keep nil
    duplicates drop
    gen byte mflag = 1
    tempfile nm
    save `nm'
    restore
    merge m:1 nil using `nm', keep(master match) nogen
    replace matchedn = 1 if mflag == 1
    drop mflag
    gen byte s_nilm = (cohort > 0 & !missing(cohort)) | matchedn
    preserve
    bysort nil: keep if _n == 1
    gen str26 role = cond(missing(cohort), "excluded", cond(cohort == 0, cond(matchedn, "never exposed (matched)", "never exposed"), ///
        "opening " + string(cohort)))
    tab role
    restore
    gen double t = year
    save "$WORK/m4_nil_panel`TAG'.dta", replace
end

* main definition: 500 m catchment, 20% exposure threshold
m4build $M4_RADIUS $M4_TREAT ""
use "$WORK/m4_zone_panel.dta", clear
quietly levelsof zona if cohort > 0 & !missing(cohort), clean
di as txt "  Treated zones: `r(levels)'"
quietly levelsof zona if matched, clean
di as txt "  Matched controls: `r(levels)'"
quietly count if s_match
pnum "C1" "Zone-semesters in the main sample (11 zones)" r(N)
quietly count
pnum "C1" "Zone-semesters, 37 zones quoted in every semester" r(N)

*------------------------------------------------------------------------------*
* C2. MAIN ESTIMATES (Results; Appendix: alternative control groups, TWFE,
*     other outcomes)
*     Outcome: log OMI midpoint rent (zones, semesters). Because the index
*     divides every rent by the same citywide income, the contrast in log rent
*     equals the contrast in log affordability.
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C2 - MAIN ESTIMATES" _n "{hline 78}"
m4cs_init
use "$WORK/m4_zone_panel.dta", clear
set seed $SEED
* (0) two-way fixed effects, for comparison (biased with staggered openings)
gen byte D = cohort > 0 & !missing(cohort) & t >= cohort - 1e-6
regress lnR D i.zid i.tid if s_all, vce(cluster zid)
local tq = invttail(e(df_r), 0.025)
local b0 = _b[D]
local se0 = _se[D]
local p0 = 2*ttail(e(df_r), abs(_b[D]/_se[D]))
quietly summarize tid
local tm0 = r(min)
quietly count if s_all & tid == `tm0' & cohort > 0
local n0t = r(N)
quietly count if s_all & tid == `tm0' & cohort == 0
local n0c = r(N)
frame post m4cs ("(0) TWFE, all never-exposed zones (comparison only)") ("lnR") (`b0') ///
    (`p0') (.) (.) (`n0t') (`n0c') (`b0' - `tq'*`se0') (`b0' + `tq'*`se0') (.) (.) ///
    ("cluster-robust by zone (unreliable with few treated)") ("") ("")
* (1) MAIN: matched + not-yet-treated controls
m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
    spec("(1) MAIN: matched + not-yet-treated controls") perms($P_MAIN)
* (2) all never-exposed + not-yet-treated
m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_all) step(0.5) tmax($M4_TLAST) ///
    spec("(2) all never-exposed + not-yet-treated") perms($P_MAIN)
* (3) not-yet-treated only (zones of later sections); no control left after 2024S2
m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_nyt) step(0.5) tmax(2024.5) ///
    spec("(3) not-yet-treated only") perms($P_MAIN)
* (4) sale prices, matched controls (other outcomes)
m4run lnP, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
    spec("(4) sale prices, matched + not-yet-treated") perms($P_MAIN)
* NILs, years: out-migration to other municipalities (other outcomes)
use "$WORK/m4_nil_panel.dta", clear
global P_NIL = max(199, floor($P_MAIN/2))
m4run r_ac, unit(nil) time(t) cohort(cohort) sample(s_nil) step(1) tmax(2024) prewin(8) ///
    spec("(5) out-migration, NILs: all never-exposed + not-yet-treated") perms($P_NIL)
m4run r_ac, unit(nil) time(t) cohort(cohort) sample(s_nilm) step(1) tmax(2024) prewin(8) ///
    spec("(6) out-migration, NILs: matched + not-yet-treated") perms($P_NIL)
frame m4cs {
    gen double att_pct = 100*(exp(att) - 1) if inlist(outcome, "lnR", "lnP")
    format att ci_lo ci_hi pre %8.4f
    format att_pct %6.1f
    list spec outcome att att_pct ci_lo ci_hi p_perm pre p_perm_pre nT nC periodi, noobs sep(0) abbrev(10)
    export delimited using "$TAB/tableS_m4_main_estimates.csv", replace
}
pnum "C2" "TWFE: estimate (%)" 100*(exp(`b0') - 1)
pnum "C2" "TWFE: cluster 95% CI low (%)" 100*(exp(`b0' - `tq'*`se0') - 1)
pnum "C2" "TWFE: cluster 95% CI high (%)" 100*(exp(`b0' + `tq'*`se0') - 1)
pnrow 2 "C2" "(1) Main, log rent" pct
pnum "C2" "(1) Main, log rent: estimate (log points)" `=_frval(m4cs, att, 2)'
pnrow 3 "C2" "(2) All never-exposed, log rent" pct
pnrow 4 "C2" "(3) Not-yet-treated only, log rent" pct
pnrow 5 "C2" "(4) Sale prices" pct
pnrow 6 "C2" "(5) Out-migration, all never-exposed NILs" ""
pnrow 7 "C2" "(6) Out-migration, matched NILs" ""

*------------------------------------------------------------------------------*
* C3. EVENT STUDY, PERMUTATION BANDS AND EXACT CONFIDENCE INTERVAL (Fig. 3)
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C3 - EVENT STUDY AND EXACT CI" _n "{hline 78}"
use "$WORK/m4_zone_panel.dta", clear
set seed $SEED
capture frame drop esout
frame create esout str12 outcome
esrun lnR, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
    perms($P_MAIN) emin(-12) emax(6) name(rent)
* exact 95% CI of the average effect (test inversion), specifications (1) and (2)
capture frame drop inv
frame create inv str60 spec double att double lo double hi long perms
foreach s in s_match s_all {
    local lab = cond("`s'" == "s_match", "(1) matched + not-yet-treated", "(2) all never-exposed + not-yet-treated")
    m4invert lnR, unit(zid) time(t) cohort(cohort) sample(`s') step(0.5) tmax($M4_TLAST) ///
        perms($P_MAIN) seed($SEED) lo(-0.30) hi(0.20)
    frame post inv ("`lab'") (r(att)) (r(lo)) (r(hi)) ($P_MAIN)
    pnum "C3" "`lab': exact 95% CI low (%)" 100*(exp(r(lo)) - 1)
    pnum "C3" "`lab': exact 95% CI high (%)" 100*(exp(r(hi)) - 1)
}
frame inv {
    foreach v in att lo hi {
        gen double `v'_pct = 100*(exp(`v') - 1)
    }
    format att lo hi %8.4f
    format *_pct %6.1f
    list, noobs sep(0) abbrev(10)
    export delimited using "$TAB/m4_exact_ci.csv", replace
}
frame esout {
    order outcome e att ci_lo ci_hi cs_lo cs_hi n_units n_groups nperm c_sup
    sort e
    format att ci_lo ci_hi cs_lo cs_hi %8.4f
    list e att ci_lo ci_hi cs_lo cs_hi n_units n_groups, noobs sep(0)
    export delimited using "$TAB/fig3_event_study_rent.csv", replace
    pnum "C3" "Sup-t critical value of the simultaneous band" c_sup[1]
    forvalues e = 0/2 {
        quietly summarize att if e == `e', meanonly
        pnum "C3" "ES(`e'), log points" r(mean)
    }
    quietly summarize ci_lo if e == 0, meanonly
    pnum "C3" "ES(0): pointwise 95% CI low" r(mean)
    quietly summarize ci_hi if e == 0, meanonly
    pnum "C3" "ES(0): pointwise 95% CI high" r(mean)
    tempfile esall
    save `esall'
}
* Fig. 3
use `esall', clear
quietly summarize e
local e0 = r(min)
local e1 = r(max)
quietly summarize cs_lo
local ylo = r(min)
quietly summarize cs_hi
local yhi = r(max)
local yr = `yhi' - `ylo'
gen double ylab = `ylo' - 0.12*`yr'            // row with the number of treated zones
gen str4 nlab = string(n_units)
gen double att1 = att if n_groups == 1         // one opening group: hollow marker
gen double attm = att if n_groups > 1
twoway (rarea ci_lo ci_hi e, color("37 106 191%20") lwidth(none)) ///
    (line cs_lo e, lcolor("37 106 191") lpattern(dash) lwidth(thin)) ///
    (line cs_hi e, lcolor("37 106 191") lpattern(dash) lwidth(thin)) ///
    (connected attm e, lcolor("37 106 191") mcolor("37 106 191") msymbol(O) msize(small)) ///
    (scatter att1 e, mcolor("37 106 191") msymbol(Oh) msize(medsmall)) ///
    (scatter ylab e, msymbol(none) mlabel(nlab) mlabposition(0) mlabsize(vsmall) mlabcolor(gs6)), ///
    yline(0, lcolor(gs8)) xline(-0.5, lcolor("230 100 50") lpattern(dash)) ///
    xlabel(`e0'(2)`e1') ylabel(, format(%4.2f) angle(0)) ///
    xtitle("Semesters since opening of own section") ytitle("Log rent, treated - control") ///
    legend(order(1 "Pointwise 95% CI (permutation)" 2 "Simultaneous 95% band" ///
        4 "Estimate (several opening groups)" 5 "Estimate (single opening group)") rows(2) size(small) position(6)) ///
    graphregion(color(white)) ///
    note("Bottom row: number of treated units. Callaway-Sant'Anna, reference period -1; matched and not-yet-treated controls.", size(vsmall))
graph export "$FIG/fig3_m4_event_study_rent.png", replace width(2400)

*------------------------------------------------------------------------------*
* C4. STATISTICAL POWER (Eq. 8) and C5. LEAVE ONE TREATED ZONE OUT
*     One random-number stream for C4 and C5 (as in the original module 19b):
*     the power calculations for prices and out-migration are kept because
*     they precede the leave-one-out runs in that stream.
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C4 - STATISTICAL POWER" _n "{hline 78}"
set seed $SEED
capture frame drop m4pw
frame create m4pw str70 spec str12 outcome double att double crit5 double mde80 double sd_perm long nperm ///
    double crit5_se double mde80_se str20 periodi
use "$WORK/m4_zone_panel.dta", clear
m4power lnR, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
    perms($P_MAIN) label("(1) rents, matched + not-yet-treated")
m4power lnR, unit(zid) time(t) cohort(cohort) sample(s_all) step(0.5) tmax($M4_TLAST) ///
    perms($P_MAIN) label("(2) rents, all never-exposed + not-yet-treated")
m4power lnP, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
    perms($P_MAIN) label("(4) prices, matched + not-yet-treated")
* MDE by horizon: sample ending in 2025S1 and 2025S2
foreach tm in 2025 2025.5 {
    m4power lnR, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax(`tm') ///
        perms($P_MAIN) label("(1h) rents, shorter horizon")
}
use "$WORK/m4_nil_panel.dta", clear
m4power r_ac, unit(nil) time(t) cohort(cohort) sample(s_nil) step(1) tmax(2024) ///
    perms($P_NIL) label("(5) out-migration, all never-exposed NILs")
m4power r_ac, unit(nil) time(t) cohort(cohort) sample(s_nilm) step(1) tmax(2024) ///
    perms($P_NIL) label("(6) out-migration, matched NILs")
frame m4pw {
    gen double att_pct   = 100*(exp(att) - 1)   if inlist(outcome, "lnR", "lnP")
    gen double crit5_pct = 100*(exp(crit5) - 1) if inlist(outcome, "lnR", "lnP")
    gen double mde80_pct = 100*(exp(mde80) - 1) if inlist(outcome, "lnR", "lnP")
    format att crit5 mde80 sd_perm crit5_se mde80_se %8.4f
    format att_pct crit5_pct mde80_pct %6.1f
    list spec outcome periodi crit5 mde80 mde80_pct mde80_se nperm, noobs sep(0) abbrev(10)
    export delimited using "$TAB/m4_power.csv", replace
    pnum "C4" "(1) critical value c, log points" crit5[1]
    pnum "C4" "(1) MDE at 80% power (%)" mde80_pct[1]
    pnum "C4" "(1) MDE Monte Carlo s.e. (percentage points, approx.)" 100*mde80_se[1]
    pnum "C4" "(2) MDE at 80% power (%)" mde80_pct[2]
    pnum "C4" "(1) MDE, sample ending 2025S2 (%)" mde80_pct[5]
}

di as txt _n "{hline 78}" _n "C5 - LEAVE ONE TREATED ZONE OUT" _n "{hline 78}"
m4cs_init
use "$WORK/m4_zone_panel.dta", clear
quietly levelsof zona if cohort > 0 & !missing(cohort) & s_match, local(TZ) clean
foreach z of local TZ {
    tempvar s
    gen byte `s' = s_match & zona != "`z'"
    m4run lnR, unit(zid) time(t) cohort(cohort) sample(`s') step(0.5) tmax($M4_TLAST) ///
        spec("rents (1) without zone `z'") perms($P_MAIN)
    drop `s'
}
frame m4cs {
    gen double att_pct = 100*(exp(att) - 1)
    format att pre %8.4f
    format att_pct %6.1f
    list spec att att_pct p_perm nT nC, noobs sep(0) abbrev(10)
    export delimited using "$TAB/m4_leave_one_out.csv", replace
    quietly summarize att_pct
    pnum "C5" "Leave one out: lowest estimate (%)" r(min)
    pnum "C5" "Leave one out: highest estimate (%)" r(max)
    quietly summarize p_perm
    pnum "C5" "Leave one out: lowest p" r(min)
    pnum "C5" "Leave one out: highest p" r(max)
}

*------------------------------------------------------------------------------*
* C6. TREATMENT DEFINITION: CATCHMENT AND EXPOSURE THRESHOLD
*     The whole treatment assignment and matching (C1.2) is rebuilt with a
*     catchment of 800 or 1,000 m, or a threshold of 10% or 30%, and the
*     estimates are repeated with $P_VAR permutations: rents (1), (2), prices
*     (4) and out-migration (5), (6).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C6 - CATCHMENT AND THRESHOLD VARIANTS" _n "{hline 78}"
tempfile var_acc
local first 1
foreach v in "r800 800 0.20" "r1000 1000 0.20" "t10 500 0.10" "t30 500 0.30" {
    tokenize `v'
    local tag `1'
    di as txt _n "  --- variant `tag': catchment `2' m, threshold `3' ---"
    m4build `2' `3' `tag'
    m4cs_init
    use "$WORK/m4_zone_panel_`tag'.dta", clear
    set seed $SEED
    m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
        spec("(1) rents, matched + not-yet-treated") perms($P_VAR)
    m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_all) step(0.5) tmax($M4_TLAST) ///
        spec("(2) rents, all never-exposed + not-yet-treated") perms($P_VAR)
    m4run lnP, unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
        spec("(4) prices, matched + not-yet-treated") perms($P_VAR)
    use "$WORK/m4_nil_panel_`tag'.dta", clear
    local NPV = max(199, floor($P_VAR/2))
    m4run r_ac, unit(nil) time(t) cohort(cohort) sample(s_nil) step(1) tmax(2024) prewin(8) ///
        spec("(5) out-migration, all never-exposed NILs") perms(`NPV')
    m4run r_ac, unit(nil) time(t) cohort(cohort) sample(s_nilm) step(1) tmax(2024) prewin(8) ///
        spec("(6) out-migration, matched NILs") perms(`NPV')
    frame m4cs {
        gen str8 variant = "`tag'"
        tempfile vv
        save `vv'
    }
    preserve
    use `vv', clear
    if !`first' append using `var_acc'
    save `var_acc', replace
    restore
    local first 0
    local lab = cond("`tag'" == "r800", "Catchment 800 m", cond("`tag'" == "r1000", "Catchment 1,000 m", ///
        cond("`tag'" == "t10", "Threshold 10%", "Threshold 30%")))
    pnrow 1 "C6" "`lab', log rent" pct
    frame m4cs: pnum "C6" "`lab': treated zones" nT[1]
    pnrow 5 "C6" "`lab', out-migration (6)" ""
}
* back to the main definition
global M4_RADIUS 500
global M4_TREAT 0.20
use `var_acc', clear
gen double att_pct = 100*(exp(att) - 1) if inlist(outcome, "lnR", "lnP")
format att pre %8.4f
format att_pct %6.1f
list variant spec outcome att att_pct p_perm nT nC, noobs sepby(variant) abbrev(10)
export delimited using "$TAB/m4_treatment_variants.csv", replace

*------------------------------------------------------------------------------*
* C7. CLASSIFICATION OF THE OPENING PERIODS
*     (a) reference period g-2: the partly served opening semester enters
*         neither the base nor the effects;
*     (b) treatment dated from the opening semester itself (2022S2, 2024S2).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C7 - REFERENCE PERIOD AND OPENING SEMESTER" _n "{hline 78}"
set seed $SEED
m4cs_init
use "$WORK/m4_zone_panel.dta", clear
foreach y in lnR lnP {
    m4run `y', unit(zid) time(t) cohort(cohort) sample(s_match) step(0.5) tmax($M4_TLAST) ///
        spec("`y' (1): reference g-2") perms($P_MAIN) gap(2)
}
gen double cohort_o = cohort
replace cohort_o = 2022.5 if abs(cohort - 2023) < 1e-6
replace cohort_o = 2024.5 if abs(cohort - 2025) < 1e-6
foreach y in lnR lnP {
    m4run `y', unit(zid) time(t) cohort(cohort_o) sample(s_match) step(0.5) tmax($M4_TLAST) ///
        spec("`y' (1): treatment from the opening semester") perms($P_MAIN)
}
use "$WORK/m4_nil_panel.dta", clear
m4run r_ac, unit(nil) time(t) cohort(cohort) sample(s_nilm) step(1) tmax(2024) prewin(8) ///
    spec("out-migration (6): reference g-2") perms($P_NIL) gap(2)
frame m4cs {
    gen double att_pct = 100*(exp(att) - 1) if inlist(outcome, "lnR", "lnP")
    format att ci_lo ci_hi pre %8.4f
    format att_pct %6.1f
    list spec outcome att att_pct p_perm nT nC, noobs sep(0) abbrev(10)
    export delimited using "$TAB/m4_reference_period.csv", replace
}
pnrow 1 "C7" "Reference g-2, log rent" pct
pnrow 3 "C7" "Treatment from opening semester, log rent" pct
pnrow 5 "C7" "Reference g-2, out-migration (6)" ""

*------------------------------------------------------------------------------*
* C8. SYNTHETIC DIFFERENCE-IN-DIFFERENCES (Arkhangelsky et al. 2021)
*     Balanced sample of the 5 treated and 20 never-exposed zones, 2014S2-
*     2026S1. Same sample and horizon: synthetic DiD, plain DiD, synthetic
*     control, and Callaway-Sant'Anna with never-exposed controls only (and
*     with not-yet-treated controls as well).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C8 - SYNTHETIC DIFFERENCE-IN-DIFFERENCES" _n "{hline 78}"
capture frame drop sd
frame create sd str60 campione str10 outcome str6 metodo double att double se double p ///
    double ci_lo double ci_hi double pre long nT long nC double neff double wmax ///
    str60 metodo_inf str20 periodi
capture frame drop sdw
frame create sdw str60 campione str10 outcome str6 tipo str8 gruppo str12 id double peso
set seed $SEED
m4cs_init
use "$WORK/m4_zone_panel.dta", clear
keep if cohort == 0 | (cohort > 0 & !missing(cohort))
bysort zid: egen int __n = count(lnR)
quietly summarize tid
keep if __n == r(max) - r(min) + 1                 // balanced on the outcome
drop __n
gen byte D = cohort > 0 & t >= cohort - 1e-6
sdrun lnR, unit(zid) time(tid) treat(D) campione("zones, 500 m") reps($SD_REPS) ///
    semestri(1) labelvar(zona)
gen byte s_sd = 1
quietly summarize t
local tm = r(max)
m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_sd) step(0.5) tmax(`tm') ///
    spec("C&S, never-exposed controls only (SDID sample)") perms($P_MAIN) never
m4run lnR, unit(zid) time(t) cohort(cohort) sample(s_sd) step(0.5) tmax(`tm') ///
    spec("C&S, never-exposed + not-yet-treated (SDID sample)") perms($P_MAIN)
frame sd {
    gen double att_pct = 100*(exp(att) - 1)
    gen double lo_pct = 100*(exp(ci_lo) - 1)
    gen double hi_pct = 100*(exp(ci_hi) - 1)
    format att se ci_lo ci_hi pre %8.4f
    format p neff wmax %5.3f
    format *_pct %6.1f
    list metodo att att_pct lo_pct hi_pct p pre nT nC neff wmax, noobs sep(0) abbrev(10)
    export delimited using "$TAB/tableS_m4_sdid.csv", replace
    forvalues r = 1/2 {
        local m = metodo[`r']
        pnum "C8" "`m': estimate (%)" att_pct[`r']
        pnum "C8" "`m': 95% CI low (%)" lo_pct[`r']
        pnum "C8" "`m': 95% CI high (%)" hi_pct[`r']
        pnum "C8" "`m': p (placebo s.e.)" p[`r']
        pnum "C8" "`m': pre-trend" pre[`r']
    }
    pnum "C8" "sdid: effective number of control zones" neff[1]
    pnum "C8" "sdid: largest unit weight" wmax[1]
}
frame m4cs {
    format att ci_lo ci_hi pre %8.4f
    list spec att ci_lo ci_hi p_perm pre p_perm_pre nT nC, noobs sep(0) abbrev(10)
    export delimited using "$TAB/tableS_m4_sdid_cs.csv", replace
}
pnrow 1 "C8" "C&S never-exposed controls (SDID sample)" pct
frame sdw {
    format peso %6.3f
    gsort tipo gruppo -peso
    list if tipo == "period", noobs sep(0)
    export delimited using "$TAB/m4_sdid_weights.csv", replace
}

*------------------------------------------------------------------------------*
* C9. OPENING DATES AND TREATED ZONES (Appendix timing table)
*     First treated semester = first semester served for at least 90% of its
*     days; reference semester = the one before (partly served).
*------------------------------------------------------------------------------*
di as txt _n "{hline 78}" _n "C9 - OPENING DATES AND TREATED ZONES" _n "{hline 78}"
use "$WORK/m4_zone_panel.dta", clear
quietly summarize t if !missing(lnR)
local zlast = r(max)
bysort zona: keep if _n == 1
quietly count if abs(cohort - 2023) < 1e-6
local nz1 = r(N)
quietly count if abs(cohort - 2023.5) < 1e-6
local nz2 = r(N)
quietly count if abs(cohort - 2025) < 1e-6
local nz3 = r(N)
foreach c in 2023 2023.5 2025 {
    quietly levelsof zona if abs(cohort - `c') < 1e-6, local(zl`=round(2*`c')') clean
}
clear
set obs 3
gen byte section = _n
gen str60 route = ""
replace route = "Linate - Dateo (Linate, Repetti, Forlanini, Argonne, Susa, Dateo)" in 1
replace route = "Dateo - San Babila (Tricolore, San Babila)" in 2
replace route = "San Babila - San Cristoforo (remaining stations)" in 3
gen int d_open = cond(_n == 1, mdy(11, 26, 2022), cond(_n == 2, mdy(7, 4, 2023), mdy(10, 12, 2024)))
format d_open %td
gen int y_ap = year(d_open)
gen byte s_ap = 1 + (month(d_open) >= 7)
gen int s_ini = cond(s_ap == 1, mdy(1, 1, y_ap), mdy(7, 1, y_ap))
gen int s_fin = cond(s_ap == 1, mdy(7, 1, y_ap), mdy(1, 1, y_ap + 1))
gen double share_open = (s_fin - d_open)/(s_fin - s_ini)     // share of days open in the opening semester
gen str8 opening_sem = string(y_ap) + "S" + string(s_ap)
gen double g_zone = cond(share_open >= 0.9, y_ap + (s_ap - 1)/2, y_ap + s_ap/2)
gen str8 first_treated = string(floor(g_zone)) + "S" + string(1 + round(2*(g_zone - floor(g_zone))))
assert abs(g_zone - cond(_n == 1, 2023, cond(_n == 2, 2023.5, 2025))) < 1e-6
gen int post_semesters = round(2*(`zlast' - g_zone)) + 1
gen int treated_zones = cond(_n == 1, `nz1', cond(_n == 2, `nz2', `nz3'))
gen str40 zones = cond(_n == 1, "`zl4046'", cond(_n == 2, "`zl4047'", "`zl4050'"))
format share_open %4.2f
keep section route d_open opening_sem share_open first_treated post_semesters treated_zones zones
list, noobs sep(0) abbrev(14)
export delimited using "$TAB/tableS_m4_timing.csv", replace


*==============================================================================*
* D. SUMMARY OF THE NUMBERS QUOTED IN THE PAPER
*    paper_numbers.csv: step of this file, description, value.
*==============================================================================*
di as txt _n "{hline 78}" _n "D - NUMBERS QUOTED IN THE PAPER" _n "{hline 78}"
frame pn {
    format value %12.4f
    list, noobs sep(0) abbrev(20)
    export delimited using "$TAB/paper_numbers.csv", replace
}

di as txt _n "End: `c(current_date)' `c(current_time)'"
log close repl
