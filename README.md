
# Education, Human Capital and Economic Growth

Stephanie Jordan  
University of Nottingham | MSc Behavioural Economics  
Economic Data Analysis (ECON4028), January 2021

## Research question

To what extent are education quantity and education quality associated with economic growth in OECD countries?

Whilst much of the literature on human capital and economic growth focuses on quantitative measures of education, such as average years of schooling, this project considers both education quantity and quality.

## Data

The analysis uses an unbalanced panel of 37 OECD countries covering the period 1970–2015.

Two datasets are used:

- Penn World Table 9.1
- Altinok, Angrist and Patrinos (2018), Global Data Set on Education Quality (1965–2015)

The dependent variable is average annual GDP per capita growth over five-year periods. The explanatory variables include log GDP per capita, capital formation, population growth, the human capital index and average educational test scores.

## Econometric analysis

- Data cleaning, transformation and merging
- Construction of five-year panel data
- Variance inflation factors and partial correlations
- Fixed and random effects estimation
- Breusch–Pagan LM test
- Wooldridge test for serial correlation
- Modified Wald test for groupwise heteroskedasticity
- Cluster-robust Hausman test
- Linear mixed-effects models with country-level random intercepts and slopes
- Residual diagnostics and sensitivity analysis
- Model comparison using AIC

## Findings

The original analysis found some evidence of a positive association between education quality and economic growth, with statistical significance at the 10% level in the preferred specification.

Education quantity was not statistically significant. One possible explanation is that additional years of schooling yield diminishing returns in OECD countries.

These findings should be interpreted with caution given the relatively small sample, the unbalanced panel, sensitivity to model specification and the observational nature of the data.

## Repository structure

    education-economic-growth/
    ├── code/
    │   └── Final.do
    ├── data/
    │   ├── raw/
    │   └── processed/
    ├── .gitignore
    └── README.md

## Running the analysis

Place pwt91.dta and quality2.xlsx in data/raw/.

Run code/Final.do in Stata from the repository's root directory. Intermediate datasets are saved in data/processed/.

The script requires the additional Stata packages missings, collin, xtserial, xttest3 and rhausman.

## Note on reproducibility

The original analysis was conducted in January 2021. In December 2026, the code was revised with AI-assisted documentation, portable file paths, data validation checks and improvements to the residual diagnostics.

The original model specifications have been retained. The revised script has not yet been execution-tested in Stata.

## References

Altinok, N., Angrist, N., &amp; Patrinos, H. A. (2018).
Global Data Set on Education Quality (1965–2015).
World Bank Policy Research Working Paper 8314.

Delgado, M. S., Henderson, D. J., &amp; Parmeter, C. F. (2014).
Does Education Matter for Economic Growth?
Oxford Bulletin of Economics and Statistics, 76(3), 334–359.

Penn World Table, version 9.1.
Groningen Growth and Development Centre,
University of Groningen.
