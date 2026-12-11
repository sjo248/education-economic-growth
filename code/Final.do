/*
Education, Human Capital and Economic Growth
Stephanie Jordan
University of Nottingham, January 2021

Panel data analysis of 37 OECD countries, 1970-2015.
Repository preparation: December 2026.
*/


*initialisation

clear all
set more off
capture mkdir "data/processed"
capture log close
log using "analysis.log", text replace

*required packages
capture which missings
if _rc ssc install missings

capture which collin
if _rc net install collin, from("https://stats.oarc.ucla.edu/stat/stata/ado/analysis")

capture which xtserial
if _rc net install st0039, from("https://www.stata-journal.com/software/sj3-2")

capture which xttest3
if _rc ssc install xttest3

capture which rhausman
if _rc ssc install rhausman

*import PWT9.1 dataset
use "data/raw/pwt91.dta", clear

*select relevant variables
keep country countrycode year rgdpna pop hc csh_i

sort countrycode

*exclude observations with missing model variables
missings report, percent

drop if pop == .
drop if hc == .
drop if rgdpna == .
drop if csh_i == .


*check uniqueness and continuity of annual observations
isid countrycode year
bysort countrycode (year): assert year == year[_n-1] + 1 if _n > 1


*create new variables

gen percapita_gdp = rgdpna / pop
gen logpc_gdp = log(percapita_gdp)

bysort countrycode (year): gen growth_rate_gdp = ((percapita_gdp[_n]/percapita_gdp[_n-1])-1)*100


*construct five-year periods
gen period = 5 * floor(year/5)

*create average GDP per capita growth per period
bysort countrycode period: egen avpcgdp_growth = mean(growth_rate_gdp)


*create average population growth rate per period

bysort countrycode (year): gen growth_rate_pop = ((pop[_n]/pop[_n-1])-1)*100

bysort countrycode period: egen avpop_growth = mean(growth_rate_pop)

bysort countrycode period: egen avlogpc_gdp = mean(logpc_gdp)

*create average share of capital formation over 5 year period

bysort countrycode period: egen avcsh_i = mean(csh_i)

*create average hc per period

bysort countrycode period: egen avhc = mean(hc)


save "data/processed/pwt91new1.dta", replace


*import Altinok and Angrist ed. quality dataset
import excel "data/raw/quality2.xlsx", sheet("quality") firstrow clear
keep Entity Code Year Averagelearningoutcomescore

rename Entity country
rename Year year
rename Code countrycode
rename Averagelearningoutcomescore ed_quality

drop if ed_quality == .

describe year //problem is its considered string 
destring year, replace

drop if countrycode == ""

duplicates report countrycode year
isid countrycode year

save "data/processed/quality.dta", replace

*merge datasets
use "data/processed/pwt91new1.dta", clear

merge m:1 countrycode year using "data/processed/quality.dta"

*filter all missing values

drop if ed_quality == .
drop if pop == .

assert _merge == 3
drop _merge

keep avpcgdp_growth logpc_gdp avcsh_i avpop_growth avhc ed_quality countrycode period year

save "data/processed/mergedquantity_quality.dta", replace

*only OECD countries

clear all
use "data/processed/mergedquantity_quality.dta", clear



keep if countrycode == "AUS"|countrycode == "AUT"|countrycode == "BEL"|countrycode == "CAN"|countrycode == "CHL"|countrycode == "COL"|countrycode == "CZE"|countrycode == "DNK"|countrycode == "FIN"|countrycode == "FRA"|countrycode == "DEU"|countrycode == "GRC"|countrycode == "HUN"|countrycode == "ISL"|countrycode == "IRL"|countrycode == "ISR"|countrycode == "ITA"|countrycode == "JPN"|countrycode == "LVA"|countrycode == "LTU"|countrycode == "LUX"|countrycode == "MEX"|countrycode == "NLD"|countrycode == "NZL"|countrycode == "NOR"|countrycode == "POL"|countrycode == "PRT"|countrycode == "SVK"|countrycode == "SVN"|countrycode == "KOR"|countrycode == "ESP"|countrycode == "SWE"|countrycode == "CHE"|countrycode == "TUR"|countrycode == "GBR"|countrycode == "USA"|countrycode== "EST"

*set panel structure
isid countrycode period
encode countrycode, generate(countrycode2)
xtset countrycode2 period, delta(5)

rename avpcgdp_growth y

rename logpc_gdp logy
rename avcsh_i q
rename avpop_growth r
rename avhc ed1
rename ed_quality ed2


label variable y "average GDP per capita growth rate"
label variable logy "log GDP per capita in assessment year"
label variable q "average share of gross capital formation (% of GDP)"
label variable r "average population growth rate"
label variable ed1 "average human capital index per person (education quantity)"
label variable ed2 "average test scores"

save "data/processed/OECDonly.dta", replace

xtsum y logy q r ed1 ed2


*multicollinearity
collin logy q r ed1 ed2

*partial correlations
pcorr logy q r ed1 ed2
pcorr q logy r ed1 ed2
pcorr r logy q ed1 ed2
pcorr ed1 logy q r ed2
pcorr ed2 logy q r ed1


* Breusch Pagan LM test for random effects
xtreg y logy q r ed1 ed2, re 
xttest0

* Wooldridge test for autocorrelation in panel data 
xtserial y logy q r ed1 ed2, output


* modified Wald test for groupwise Heteroskedasticity
quietly xtreg y logy q r ed1 ed2 , fe vce(cluster countrycode2)
xttest3

* Cluster robust Hausman test
quietly xtreg y logy q r ed1 ed2 , fe vce(cluster countrycode2)
estimates store fixed2

quietly xtreg y logy q r ed1 ed2 , re vce(cluster countrycode2)
estimates store random2

set seed 12345
rhausman fixed2 random2, cluster

* ICC
quietly xtmixed y logy q r ed1 ed2||countrycode2: , vce(cluster countrycode2) 

estat icc

* Model 1
xtmixed y logy q r ed1 ed2 ||countrycode2: , vce(cluster countrycode2)

*residual diagnostics

quietly xtmixed y logy q r ed1 ed2 ||countrycode2: , vce(cluster countrycode2)

predict double xb, xb
predict double re, residuals

gen re1 = abs(re) > 8 if !missing(re)
gen countryperiod = countrycode + "_" + string(period) if re1 == 1

scatter re xb,  mcolor(black) msize(small) ylabel( , angle(horizontal) nogrid) || scatter re xb if re1==1, mlabel(countryperiod) mcolor(black) msize(small) ylabel( , angle(horizontal) nogrid)
qnorm re

*sensitivity analysis excluding outliers
preserve

drop if re1 == 1
xtmixed y logy q r ed1 ed2 ||countrycode2:, vce(cluster countrycode2)

restore

*stepwise variable selection

clear all 
use "data/processed/OECDonly.dta", clear

stepwise, pr(0.10): regress  y logy q r ed1 ed2

**says to eliminate r (Model 2)
xtmixed  y logy q ed1 ed2||countrycode2:, vce(cluster countrycode2)

* Wald tests

quietly:  xtmixed y logy q r ed1 ed2 ||countrycode2:, vce(cluster countrycode2)
test r

quietly:  xtmixed  y logy q r ed1 ed2 ||countrycode2:,vce(cluster countrycode2)
test r ed1

**without r and ed1**
xtmixed  y logy q ed2 ||countrycode2:, vce(cluster countrycode2)


*random slopes

* Model 3
xtmixed y logy q ed1 ed2 ||countrycode2: ed2, vce(cluster countrycode2) 

*model comparison (AIC)

quietly xtmixed y logy q ed1 ed2 ||countrycode2: , vce(cluster countrycode2)
estat ic

quietly xtmixed y logy q ed1 ed2 ||countrycode2: ed2, vce(cluster countrycode2) 
estat ic

log close
