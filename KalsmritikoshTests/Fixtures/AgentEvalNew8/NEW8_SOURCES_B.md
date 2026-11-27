# Agent eval set new8 (part B) — three new US public cases from new fields (sources and licences)

Added 2026-11-27 for the AI-50 fair-run set `new8` (`AgentReaderEvalTests`; owner: "it should work for any case"). Solved public matters from fields the eval had not used: campaign finance / foreign and straw donors (new8-campaign), COVID-19 relief (Paycheck Protection Program) loan fraud (new8-ppp) and food safety (new8-safety). None of the defendants' surnames occurs in any other fixture or resource of the repository (the only hit for "Ojo" is a sub-word token in `Kalsmritikosh/Resources/BGEReranker/tokenizer.json`, not a case name). Each case folder holds only the documents the app imports (this file sits outside the case folders on purpose, and its name is unique because the test bundle flattens resources).

Text is the publisher's own, fetched 2026-11-27 from the justice.gov press-release API (`https://www.justice.gov/api/v1/press_releases.json?parameters[title]=…`, field `body`; the record whose `url` is the page below), HTML stripped, list items written as "- " lines (none of these twelve releases contains a list), never paraphrased. On top of each file: the release title and one line naming the issuing office, the release number (where the API gives one) and the release date. The API labels the Peanut Corporation of America releases with the component "Civil Division"; the office line adds the Consumer Protection Branch, which the releases' own text names as the prosecuting unit. The Northern District of Oklahoma releases carry no release number.

No text repairs were made. Published slips are kept as published, because some of them are what the questions test: "Ab0veAll Business Inc" (digit zero, April 2021) next to "AboveAll Business Inc" (August 2021); "Olusolo Ojo" (April 2021) next to "Olusola Ojo, also known as Sam Ojo" (later releases); "April 29, 2020,." and "May, 11, 2020" and "summitted" (November 2021 and May 2022); "Steward Parnell" (September 2014); "David Corriea" (June 2022); "$1million" (October 2019). The 21 February 2013 PCA release ends, as published, with a "---" separator, an accessibility note and the "Related Materials" link texts (Kilgore Information, PCA Indictment, the Delery pen-and-pad speech) without their URLs. The 18 December 2020 Northern District of Oklahoma release about two other PPP applicants (Maturino, James) is a different matter and was not included.

Licence (all three cases): US Government works (public domain, 17 U.S.C. § 105).

Answer keys are kept outside the repository (`build/agent-eval-keys/new8-keys-B.json`).

## new8-campaign (campaign finance — foreign and straw donors)

U.S. Attorney's Office, Southern District of New York (Public Corruption Unit) — Lev Parnas, Igor Fruman, David Correia and Andrey Kukushkin: a $325,000 straw contribution reported in the name of Global Energy Producers, false affidavits to the FEC, $1 million from a Russian national ("Foreign National-1" in 2019, Andrey Muraviev in 2022) routed into 2018 political donations for a cannabis-licence venture, and the "Fraud Guarantee" investor fraud (Parnas and Correia). Indictment and arrests (October 2019), superseding indictment (September 2020), jury verdicts against Parnas and Kukushkin (October 2021) and Parnas's sentence of 20 months with the co-defendants' sentences (June 2022).

| File | Source document | URL |
|---|---|---|
| parnas-2019-10-10-doj-press-release-19-331.txt | Lev Parnas And Igor Fruman Charged With Conspiring To Violate Straw And Foreign Donor Bans (19-331) | https://www.justice.gov/usao-sdny/pr/lev-parnas-and-igor-fruman-charged-conspiring-violate-straw-and-foreign-donor-bans |
| parnas-2020-09-17-doj-press-release-20-197.txt | Lev Parnas And David Correia Charged With Conspiring To Defraud Investors In Their Fraud Insurance Company “Fraud Guarantee” (20-197) | https://www.justice.gov/usao-sdny/pr/lev-parnas-and-david-correia-charged-conspiring-defraud-investors-their-fraud-insurance |
| parnas-2021-10-22-doj-press-release-21-296.txt | Statement Of U.S. Attorney Damian Williams On Guilty Verdicts Against Lev Parnas And Andrey Kukushkin (21-296) | https://www.justice.gov/usao-sdny/pr/statement-us-attorney-damian-williams-guilty-verdicts-against-lev-parnas-and-andrey |
| parnas-2022-06-29-doj-press-release-22-208.txt | Lev Parnas Sentenced To 20 Months In Prison For Campaign Finance, Wire Fraud, And False Statements Offenses (22-208) | https://www.justice.gov/usao-sdny/pr/lev-parnas-sentenced-20-months-prison-campaign-finance-wire-fraud-and-false-statements |

## new8-ppp (COVID-19 relief loan fraud)

U.S. Attorney's Office, Northern District of Oklahoma — Ibanga Etuk and Teosha Etuk of Tulsa and Olusola ("Sam") Ojo of Owasso: 12 fictitious business entities, duplicate Paycheck Protection Program applications to more than ten banks, a stolen identity on payroll records; loans sought of about $5,430,585, about $995,385 actually funded. The Etuks' guilty pleas (April 2021), Ibanga Etuk's sentence (August 2021, with Teosha Etuk's sentence of July 2021 reported), Ojo's jury conviction (November 2021) and Ojo's sentence of 48 months (May 2022). The releases carry no release number.

| File | Source document | URL |
|---|---|---|
| etuk-2021-04-12-doj-press-release.txt | Tulsa Couple Plead Guilty to Bank Fraud After Applying for Paycheck Protection Program Loans under False Pretenses (April 12, 2021) | https://www.justice.gov/usao-ndok/pr/tulsa-couple-plead-guilty-bank-fraud-after-applying-paycheck-protection-program-loans |
| etuk-2021-08-06-doj-press-release.txt | Tulsa Man Sentenced for Applying for Paycheck Protection Program Loans under False Pretenses (August 6, 2021) | https://www.justice.gov/usao-ndok/pr/tulsa-man-sentenced-applying-paycheck-protection-program-loans-under-false-pretenses |
| etuk-2021-11-19-doj-press-release.txt | Owasso Man Convicted for Applying for Paycheck Protection Program Loans under False Pretenses (November 19, 2021) | https://www.justice.gov/usao-ndok/pr/owasso-man-convicted-applying-paycheck-protection-program-loans-under-false-pretenses |
| etuk-2022-05-23-doj-press-release.txt | Owasso Man Sentenced to 4 Years in Prison for Applying for Paycheck Protection Program Loans under False Pretenses (May 23, 2022) | https://www.justice.gov/usao-ndok/pr/owasso-man-sentenced-4-years-prison-applying-paycheck-protection-program-loans-under |

## new8-safety (food safety — Peanut Corporation of America)

U.S. Department of Justice, Civil Division, Consumer Protection Branch (with the Middle District of Georgia) — the 2009 salmonella outbreak traced to the Peanut Corporation of America plant in Blakely, Georgia: Stewart Parnell (owner and president), his brother Michael Parnell (food broker, P.P. Sales), Samuel Lightsey and Daniel Kilgore (operations managers) and Mary Wilkerson (quality assurance manager); fabricated certificates of analysis, salmonella-positive product shipped, untrue answers to FDA inspectors. The 76-count indictment and Kilgore's same-day plea (February 2013), the jury verdicts after a seven-week trial (September 2014), the sentences of the Parnells and Wilkerson — 336 months, 240 months, 60 months (September 2015) — and of Lightsey and Kilgore — 36 and 72 months (October 2015).

| File | Source document | URL |
|---|---|---|
| pca-2013-02-21-doj-civil-division-press-release-13-220.txt | Former Officials and Broker of Peanut Corporation of America Indicted Related to Salmonella-Tainted Peanut Products (13-220) | https://www.justice.gov/archives/opa/pr/former-officials-and-broker-peanut-corporation-america-indicted-related-salmonella-tainted |
| pca-2014-09-19-doj-civil-division-press-release-14-1006.txt | Peanut Corporation of America Former Officials and Broker Convicted on Criminal Charges Related to Salmonella-Tainted Peanut Products (14-1006) | https://www.justice.gov/archives/opa/pr/peanut-corporation-america-former-officials-and-broker-convicted-criminal-charges-related |
| pca-2015-09-21-doj-civil-division-press-release-15-1147.txt | Former Peanut Company President Receives Largest Criminal Sentence in Food Safety Case; Two Others also Sentenced for Their Roles in Salmonella-Tainted Peanut Product Outbreak (15-1147) | https://www.justice.gov/archives/opa/pr/former-peanut-company-president-receives-largest-criminal-sentence-food-safety-case-two |
| pca-2015-10-01-doj-civil-division-press-release-15-1214.txt | Former Peanut Company Officials Sentenced to Prison for Their Roles in Salmonella-Tainted Peanut Product Outbreak (15-1214) | https://www.justice.gov/archives/opa/pr/former-peanut-company-officials-sentenced-prison-their-roles-salmonella-tainted-peanut |
