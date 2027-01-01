# Replication files: Policy topics in Taiwan's Indigenous legislative elections, 2016–2024

Data and R code for a course paper that compares the platforms of 63 candidates in the Indigenous legislative elections of 2016, 2020, and 2024 in Taiwan. Each policy statement was coded by hand into 22 topics. The code calculates how many candidates proposed each topic, compares constituencies and parties, and finds distinctive words with keyness and KWIC.

## How to run

1. Click **Code > Download ZIP** on this page and unzip the file.
2. Open `replication.Rproj` in RStudio.
3. Install the packages once:
   `install.packages(c("quanteda", "quanteda.textstats", "ggplot2", "wordcloud", "ragg", "systemfonts"))`
4. Run `source("run_all.R")`.

All results are written to `output/`. The folder already contains the results, so they can be read without running the code. On Windows, use R 4.2 or later.

## Code

| File | What it does |
|---|---|
| `run_all.R` | Runs the three scripts below in order |
| `01_topics.R` | Topic shares by election year, constituency, and party |
| `02_keyness.R` | Segmentation, compound terms, stopwords, keyness, KWIC, word clouds |
| `03_sensitivity.R` | Sensitivity checks, and a comparison of the manual codes with keywords |
| `compounds_stopwords.R` | Lists of joined compound terms and stopwords |

## Where to find the results in the paper

| In the paper | File in `output/` |
|---|---|
| Heatmap of topic shares by election | `top_heatmap.png`, `top_shares_by_year.csv` |
| Topics by constituency | `shares_by_constituency.csv` |
| Topics by party, mean number of topics | `shares_by_party.csv`, `topics_per_candidate.csv` |
| Mentions of carbon in the platforms | `07_carbon.csv` |
| Distinctive terms by election year | `04_keyness_top20.csv` |
| Uses of "AI", 觀光 (tourism), and 購屋 (home purchase) | `05_kwic.csv`, `06_term_counts.csv` |
| Collocations and joined compound terms | `01_collocations.csv`, `02_fragments_kwic.csv`, `03_compound_terms.csv` |
| Sensitivity checks | `sens_topic_shares.csv`, `sens_constituency_by_year.csv`, `sens_keyness_rank.csv` |
| Manual codes compared with keywords | `valid_keywords.csv` |
| Word clouds | `wordcloud_2016.png`, `wordcloud_2020.png`, `wordcloud_2024.png` |

The two coding checks in the paper, in which 15 and 30 statements were coded a second time, were done by hand and are not part of this code.

## Data

All files are UTF-8 CSV files.

| File | Rows | Columns |
|---|---|---|
| `data/platforms.csv` | 63 platforms | `candidate_id`, `year`, `constituency`, `party`, `name`, `text` |
| `data/statements.csv` | 1,062 statement–code pairs | `candidate_id`, `text`, `top_code` |
| `data/topics.csv` | 461 candidate–topic pairs | `candidate_id`, `top_code` |
| `data/codebook.csv` | 22 topics | `top_code`, `label_zh`, `label_en` |

- `candidate_id` is the election year, the constituency (`P` = Plains Indigenous, `M` = Mountain Indigenous), and a number, for example `2016_M_01`.
- `party` is the party printed in the bulletin. 無 means independent.
- A statement with two different proposals appears twice in `statements.csv`, once for each code. `top_code` is empty when a statement did not receive one of the 22 topics.
- `topics.csv` lists each candidate once per topic. Three candidates made no proposal for future action and do not appear in it, but they are included in the denominators (23, 21, and 19 candidates).

**Source.** The platforms come from the official election bulletins issued by the New Taipei City Election Commission, accessed through the Central Election Commission website (https://bulletin.cec.gov.tw/). The text was copied with OCR and corrected by hand. The bulletins are the authoritative version.

## Software versions

The versions used for the files in `output/` are listed in `output/versions.txt`. `quanteda` splits Chinese text with the ICU library, so another ICU version may split some words differently and change the keyness results slightly. The topic shares are not affected.

## AI use

The R code was written and checked with the help of Claude (Anthropic). See the AI Use Disclosure in the paper.
