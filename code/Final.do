****EDA**** 


clear all
set more off
capture log close
log using "logfile", replace
ssc install missings

* Run this script from the project root directory.
**import PWT9.1 dataset***
use "data/raw/pwt91.dta", clear
keep country countrycode year rgdpna pop hc csh_i

sort countrycode

missings report, percent

*missings dropobs //didnt seem to work 

 drop if pop == .
 drop if hc == .
 drop if rgdpna == .

 
*save pwt91new1.dta, replace

***Create new variables***

 gen percapita_gdp = rgdpna / pop
 gen logpc_gdp = log(percapita_gdp)
 
bysort countrycode (year): gen growth_rate_gdp = ((percapita_gdp[_n]/percapita_gdp[_n-1])-1)*100


**group into 5 year periods**
gen period = 5 * floor(year/5)

**create average gdp per capita growth per period**

 bysort countrycode period: egen avpcgdp_growth = mean(growth_rate_gdp)

 ****create average population growth rate per period***
 
 bysort countrycode (year): gen growth_rate_pop = ((pop[_n]/pop[_n-1])-1)*100
 
  bysort countrycode period: egen avpop_growth = mean(growth_rate_pop)
  
    bysort countrycode period: egen avlogpc_gdp = mean(logpc_gdp)
  
  ***create average share of capital formation over 5 year period***
  
    bysort countrycode period: egen avcsh_i = mean(csh_i)

*** create average hc per period***

bysort countrycode period: egen avhc = mean(hc)

 
save pwt91new1.dta, replace


****import Altinok and Angrist ed. quality dataset***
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
 
save quality.dta, replace

 ***merge datasets***
 use pwt91new1.dta
 
 merge m:1 countrycode year using quality.dta

 ***Filter all missing values***
 
drop if ed_quality == .
drop if pop == .
  
drop _merge
   
keep avpcgdp_growth logpc_gdp avcsh_i avpop_growth avhc ed_quality countrycode period year
	
 save mergedquantity_quality.dta, replace
 
 ****only OECD countries***

clear all
use mergedquantity_quality.dta


 
keep if countrycode == "AUS"|countrycode == "AUT"|countrycode == "BEL"|countrycode == "CAN"|countrycode == "CHL"|countrycode == "COL"|countrycode == "CZE"|countrycode == "DNK"|countrycode == "FIN"|countrycode == "FRA"|countrycode == "DEU"|countrycode == "GRC"|countrycode == "HUN"|countrycode == "ISL"|countrycode == "IRL"|countrycode == "ISR"|countrycode == "ITA"|countrycode == "JPN"|countrycode == "LVA"|countrycode == "LTU"|countrycode == "LUX"|countrycode == "MEX"|countrycode == "NLD"|countrycode == "NZL"|countrycode == "NOR"|countrycode == "POL"|countrycode == "PRT"|countrycode == "SVK"|countrycode == "SVN"|countrycode == "KOR"|countrycode == "ESP"|countrycode == "SWE"|countrycode == "CHE"|countrycode == "TUR"|countrycode == "GBR"|countrycode == "USA"|countrycode== "EST"

 encode countrycode, generate(countrycode2)
 xtset countrycode2 period, delta(5)

 rename avpcgdp_growth y
 
rename logpc_gdp logy
rename avcsh_i q
rename avpop_growth r
rename avhc ed1
rename ed_quality ed2


label variable y "average GDP per capita growth rate"
label variable logy "log of initial GDP per capita"
label variable q "average share of gross capital formation (% of GDP)"
label variable r "average population growth rate"
label variable ed1 "average human capital index per person (education quantity)"
label variable ed2 "average test scores"

save OECDonly.dta, replace
 
xtsum y logy q r ed1 ed2


*** relationship between variables***

***VIF***

collin logy q r ed1 ed2

***partial correlations***

pcorr logy q r ed1 ed2
pcorr  q logy r ed1 ed2
 pcorr  r logy q  ed1 ed2
pcorr ed1  logy q r ed2
pcorr ed2  logy q r ed1


***** Breusch Pagan LM test for random effects***
 
xtreg y logy q r ed1 ed2, re 
xttest0

**Wooldridge test for autocorrelation in panel data **
xtserial y logy q r ed1 ed2, output


***modified Wald test for groupwise Heteroskedasticity***
ssc install xttest3

quietly xtreg y logy q r ed1 ed2 , fe vce(cluster countrycode2)
xttest3

**Cluster robust Hausman test**
ssc install rhausman

quietly xtreg y logy q r ed1 ed2 , fe vce(cluster countrycode2)
estimates store fixed2
 
quietly xtreg y logy q r ed1 ed2 , re vce(cluster countrycode2)
estimates store random2

rhausman fixed2 random2, cluster

**ICC**
quietly xtmixed y logy q r ed1 ed2||countrycode2: , vce(cluster countrycode2) 

estat icc

***Model 1***
xtmixed y logy q r ed1 ed2 ||countrycode2: , vce(cluster countrycode2)

***Checking for normality***
quietly xtmixed y logy q r ed1 ed2 ||countrycode2: , vce(cluster countrycode2)
 
predict double xb, xb
predict double re, residuals
gen re1 = re<-8 | re>8
gen countryperiod ="IRL_2015" if re>8 
replace countryperiod ="LVA_1990" if re<-8

 scatter re xb,  mcolor(black) msize(small) ylabel( , angle(horizontal) nogrid) || scatter re xb if re1==1, mlabel(countryperiod) mcolor(black) msize(small) ylabel( , angle(horizontal) nogrid)
 
 ********without outliers*****

drop if re1 == 1

xtmixed y logy q r ed1 ed2||countrycode2: , vce(cluster countrycode2)  
  
 *** Stepwise-elimination***
 
 clear all 
 use OECDonly.dta
 
stepwise, pr(0.10): regress  y logy q r ed1 ed2

 **says to eliminate r (Model 2)
 xtmixed  y logy q ed1 ed2||countrycode2:, vce(cluster countrycode2)
 
 ***Wald test***
 
quietly:  xtmixed y logy q r ed1 ed2 ||countrycode2:, vce(cluster countrycode2)
test r
 
quietly:  xtmixed  y logy q r ed1 ed2 ||countrycode2:,vce(cluster countrycode2)
test r ed1

**without r and ed1**
xtmixed  y logy q ed2 ||countrycode2:, vce(cluster countrycode2)


***Random slopes***

***Model 3***
xtmixed y logy q ed1 ed2 ||countrycode2: ed2, vce(cluster countrycode2) 

*** AIC***
quietly xtmixed y logy q ed1 ed2 ||countrycode2: , vce(cluster countrycode2)
estat ic
   
quietly xtmixed y logy q ed1 ed2 ||countrycode2: ed2, vce(cluster countrycode2) 
estat ic

 log close