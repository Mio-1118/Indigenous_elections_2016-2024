# Text preprocessing (collocations, compound terms, stopwords), keyness, KWIC, word clouds
#
# Run from the repository folder: source("02_keyness.R", encoding = "UTF-8")
# Input:  data/platforms.csv
# Output: output/01_collocations.csv to 07_carbon.csv and the three word clouds

library(quanteda)
library(quanteda.textstats)

# ---- 0. Settings --------------------------------------------------------------

# Compound terms and stopwords
source("compounds_stopwords.R", encoding = "UTF-8")

# Terms read in context (KWIC)
kwic_terms <- c("ai", "觀光", "購屋", "人工智慧")

# Expected number of platforms per election
expected_n <- c("2016" = 23L, "2020" = 21L, "2024" = 19L)

# ---- 1. Read the platforms ----------------------------------------------------

csv_path <- "data/platforms.csv"
platforms <- read.csv(csv_path, fileEncoding = "UTF-8-BOM", stringsAsFactors = FALSE,
                      check.names = FALSE)

out_dir <- "output"
dir.create(out_dir, showWarnings = FALSE)
save_csv <- function(x, name) {
  # UTF-8 with BOM, so that Excel shows Chinese characters correctly
  con <- file(file.path(out_dir, name), open = "wb")
  on.exit(close(con))
  writeBin(as.raw(c(0xEF, 0xBB, 0xBF)), con)
  lines <- capture.output(write.csv(x, row.names = FALSE))
  writeBin(charToRaw(paste0(paste(enc2utf8(lines), collapse = "\n"), "\n")), con)
}

# ---- 2. Standardize spelling variants -----------------------------------------
# Done before segmentation, because tokens() would split 原基法 into 原, 基 and 法

platforms$text <- gsub("原基法", "原住民族基本法", platforms$text, fixed = TRUE)
platforms$text <- gsub("生机", "生機", platforms$text, fixed = TRUE)

platforms <- platforms[, c("candidate_id", "text")]
corp <- corpus(platforms, docid_field = "candidate_id", text_field = "text")
year <- substr(docnames(corp), 1, 4)
print(table(year))
if (!identical(c(table(year)), expected_n)) {
  stop("The number of platforms per election should be 23, 21 and 19.")
}

# ---- 3. Segmentation and collocations -----------------------------------------
# padding = TRUE keeps a gap where a symbol was removed, so that words are not joined
# across punctuation

toks_raw <- tokens(corp, remove_punct = TRUE, remove_numbers = TRUE,
                   remove_symbols = TRUE, padding = TRUE)

# 原住民族自治 is split as 原 / 住 / 民族自治; correct it to 原住民族 and 自治
toks_raw <- tokens_replace(toks_raw, phrase("原 住 民族自治"), phrase("原住民 族 自治"))

colloc <- textstat_collocations(toks_raw, size = 2, min_count = 5)
colloc <- colloc[order(-colloc$count), ]
colloc$already_joined <- colloc$collocation %in% compound_terms
save_csv(as.data.frame(colloc), "01_collocations.csv")

# ---- 4. Join compound terms, then remove stopwords ----------------------------

toks <- tokens_compound(toks_raw, phrase(compound_terms), concatenator = "")

# How often, and in how many platforms, each joined term occurs
dfm_joined <- dfm(tokens_remove(toks, ""))
joined <- gsub(" ", "", compound_terms)
count_of <- function(m, w) if (w %in% featnames(m)) sum(m[, w]) else 0
docs_of  <- function(m, w) if (w %in% featnames(m)) sum(m[, w] > 0) else 0
save_csv(data.frame(term = joined,
                    n = sapply(joined, count_of, m = dfm_joined),
                    platforms = sapply(joined, docs_of, m = dfm_joined)),
         "03_compound_terms.csv")

# Where the remaining fragments occur in the text
as_kwic_table <- function(k) {
  k <- as.data.frame(k)
  k[, c("docname", "pre", "keyword", "post", "pattern")]
}
save_csv(as_kwic_table(kwic(toks, stop_fragments, window = 5, valuetype = "fixed")),
         "02_fragments_kwic.csv")

toks_clean <- tokens_remove(toks, c("", stop_general, stop_fragments), valuetype = "fixed")
dfmat <- dfm(toks_clean)

# ---- 5. Keyness: each election against the other two, with platform counts ----

docs_by_year <- sapply(names(expected_n), function(y) docfreq(dfmat[year == y, ]))

keyness_top <- do.call(rbind, lapply(names(expected_n), function(y) {
  k <- as.data.frame(textstat_keyness(dfmat, target = year == y, measure = "chi2"))
  k <- head(k[k$chi2 > 0, ], 20)
  d <- docs_by_year[k$feature, , drop = FALSE]
  data.frame(election = y, rank = seq_len(nrow(k)), term = k$feature,
             chi2 = round(k$chi2, 2), n_target = k$n_target, n_others = k$n_reference,
             platforms_target = d[, y],
             platforms_2016 = d[, "2016"], platforms_2020 = d[, "2020"],
             platforms_2024 = d[, "2024"], row.names = NULL)
}))
save_csv(keyness_top, "04_keyness_top20.csv")
print(keyness_top[keyness_top$rank <= 10, 1:7], row.names = FALSE)

# ---- 6. KWIC, on the tokens before stopword removal ---------------------------

kw <- as_kwic_table(kwic(toks, kwic_terms, window = 8, valuetype = "fixed",
                         case_insensitive = TRUE))
save_csv(kw, "05_kwic.csv")

# Occurrences and number of platforms for each KWIC term
kw$election <- substr(kw$docname, 1, 4)
term_counts <- do.call(rbind, lapply(split(kw, list(kw$pattern, kw$election), drop = TRUE),
  function(d) data.frame(term = as.character(d$pattern[1]), election = d$election[1],
                         n = nrow(d), platforms = length(unique(d$docname)),
                         candidates = paste(unique(d$docname), collapse = " "))))
save_csv(term_counts, "06_term_counts.csv")
print(term_counts[, 1:4], row.names = FALSE)

# Every mention of carbon (碳) with the text around it, from the original platforms
flat <- gsub("\\s", "", platforms$text)
carbon <- do.call(rbind, lapply(which(grepl("碳", flat)), function(i)
  data.frame(candidate_id = platforms$candidate_id[i],
             context = regmatches(flat[i], gregexpr(".{0,20}碳.{0,20}", flat[i]))[[1]])))
save_csv(carbon, "07_carbon.csv")

# ---- 7. Word clouds (words found in almost every platform are removed here) ---

if (requireNamespace("wordcloud", quietly = TRUE)) {
  dfm_wc <- dfm_remove(dfmat, stop_wordcloud, valuetype = "fixed")
  if (.Platform$OS.type == "windows") {
    windowsFonts(jhenghei = windowsFont("Microsoft JhengHei"))
    wc_font <- "jhenghei"
  } else if (Sys.info()[["sysname"]] == "Darwin") {
    wc_font <- "PingFang TC"
  } else {
    wc_font <- "Noto Sans CJK TC"
  }
  for (y in names(expected_n)) {
    top <- topfeatures(dfm_wc[year == y, ], 40)
    png(file.path(out_dir, paste0("wordcloud_", y, ".png")),
        width = 1400, height = 1400, res = 400)
    par(mar = c(0, 0, 0, 0), family = wc_font)
    set.seed(as.integer(y))
    wordcloud::wordcloud(names(top), as.numeric(top), max.words = 40, scale = c(2.6, 0.7),
                         random.order = FALSE, rot.per = 0,
                         colors = c("#637C8E", "#36688D", "#24445C"))
    dev.off()
  }
} else {
  message("Run install.packages(\"wordcloud\") to draw the word clouds.")
}

