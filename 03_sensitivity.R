# Sensitivity checks: do the main results hold with other counting and preprocessing rules?
#
# Run from the repository folder: source("03_sensitivity.R", encoding = "UTF-8")
# Input:  data/topics.csv, data/platforms.csv, data/statements.csv
# Output: output/sens_*.csv, output/valid_keywords.csv

library(quanteda)
library(quanteda.textstats)

read_utf8 <- function(f) read.csv(file.path("data", f), fileEncoding = "UTF-8-BOM",
                                  colClasses = "character", check.names = FALSE)
dir.create("output", showWarnings = FALSE)
save_out <- function(x, f) write.csv(x, file.path("output", f), row.names = FALSE,
                                     fileEncoding = "UTF-8")

platforms <- read_utf8("platforms.csv")
topics <- read_utf8("topics.csv")
topics <- unique(topics[grepl("^TOP", topics$top_code), c("candidate_id", "top_code")])
statements <- read_utf8("statements.csv")

ids <- platforms$candidate_id
years <- c("2016", "2020", "2024")
focus <- c(TOP04 = "Land", TOP10 = "Education", TOP01 = "Autonomy", TOP15 = "Housing",
           TOP03 = "Basic Law", TOP19 = "Long-term care", TOP08 = "Language", TOP11 = "Sports")

# Shares by election year. keep: the candidates in the denominator
share_by_year <- function(tp, keep, check) {
  do.call(rbind, lapply(names(focus), function(k) {
    has <- keep %in% tp$candidate_id[tp$top_code == k]
    s <- sapply(years, function(y) round(100 * mean(has[substr(keep, 1, 4) == y]), 1))
    data.frame(check = check, topic = focus[[k]], t(s), check.names = FALSE)
  }))
}

# 1. Main analysis
main <- share_by_year(topics, ids, "Main analysis")

# 2. Without the three candidates who made no proposal for future action
with_proposals <- ids[ids %in% topics$candidate_id]
no_empty <- share_by_year(topics, with_proposals, "Without 3 candidates with no proposals")

# 3. First candidacy of each person only (dots in names are ignored when matching)
name_key <- gsub("[^\\p{L}]", "", platforms$name, perl = TRUE)
first_run <- ids[!duplicated(name_key)]
first_only <- share_by_year(topics, first_run, "First candidacy only")

# 4. Stricter rule: count a topic only with at least two statements on it
st <- unique(data.frame(candidate_id = trimws(statements$candidate_id),
                        text = trimws(statements$text),
                        top_code = trimws(statements$top_code)))
st <- st[st$top_code %in% names(focus), ]
n_st <- aggregate(text ~ candidate_id + top_code, st, length)
strict <- share_by_year(n_st[n_st$text >= 2, ], ids, "At least two statements")

shares <- rbind(main, no_empty, first_only, strict)
save_out(shares, "sens_topic_shares.csv")
print(shares, row.names = FALSE)

# 5. Is the constituency difference the same in each election?
const_topics <- c(TOP04 = "Land", TOP13 = "Tourism/economy", TOP18 = "Health", TOP08 = "Language",
                  TOP19 = "Long-term care", TOP17 = "Environment", TOP05 = "Judicial",
                  TOP01 = "Autonomy")
by_year <- do.call(rbind, lapply(names(const_topics), function(k) {
  has <- ids %in% topics$candidate_id[topics$top_code == k]
  grp <- paste0(substr(ids, 1, 4), ifelse(grepl("_P_", ids), " Plains", " Mountain"))
  s <- tapply(has, grp, function(x) round(100 * mean(x), 1))
  data.frame(topic = const_topics[[k]], t(s), check.names = FALSE)
}))
save_out(by_year, "sens_constituency_by_year.csv")
print(by_year, row.names = FALSE)

# 6. Keyness with a different measure and different preprocessing
source("compounds_stopwords.R", encoding = "UTF-8")
txt <- gsub("原基法", "原住民族基本法", platforms$text, fixed = TRUE)
raw <- tokens(corpus(setNames(txt, ids)), remove_punct = TRUE, remove_numbers = TRUE,
              remove_symbols = TRUE, padding = TRUE)
fixed_self_gov <- tokens_replace(raw, phrase("原 住 民族自治"), phrase("原住民 族 自治"))
joined <- tokens_compound(fixed_self_gov, phrase(compound_terms), concatenator = "")
variants <- list(
  "Main (chi2)"              = list(tokens_remove(joined, c("", stop_general, stop_fragments), valuetype = "fixed"), "chi2"),
  "Likelihood ratio (G2)"    = list(tokens_remove(joined, c("", stop_general, stop_fragments), valuetype = "fixed"), "lr"),
  "Stopwords kept"           = list(tokens_remove(joined, ""), "chi2"),
  "Compounds not joined"     = list(tokens_remove(raw, ""), "chi2")
)
check_terms <- list("2016" = c("自治", "憲法"), "2020" = c("觀光", "政權"), "2024" = c("ai", "購屋"))
yr <- substr(ids, 1, 4)
key_rank <- do.call(rbind, lapply(names(variants), function(v) {
  m <- dfm(variants[[v]][[1]])
  do.call(rbind, lapply(years, function(y) {
    k <- textstat_keyness(m, target = yr == y, measure = variants[[v]][[2]])
    data.frame(check = v, year = y, term = check_terms[[y]],
               rank = match(check_terms[[y]], k$feature))
  }))
}))
save_out(key_rank, "sens_keyness_rank.csv")
print(reshape(key_rank, idvar = c("year", "term"), timevar = "check", direction = "wide"),
      row.names = FALSE)

# 7. Validation of the manual codes: compare each topic code with related keywords, by candidate.
#    Keywords without a code can come from past achievements or quotations from laws.
keywords <- c(TOP04 = "土地|保留地|原保地|傳統領域", TOP03 = "基本法|原基法",
              TOP08 = "族語|母語", TOP15 = "住宅|購屋|租屋|社宅|國宅|居住",
              TOP19 = "長照|長期照|照顧|照護|文健站|日托", TOP11 = "體育|運動員|選手|球隊|運動人才",
              TOP13 = "觀光|產業|農產|文創")
text_flat <- gsub("\\s", "", platforms$text)
keyword_check <- do.call(rbind, lapply(names(keywords), function(k) {
  word <- grepl(keywords[[k]], text_flat)
  code <- ids %in% topics$candidate_id[topics$top_code == k]
  po <- mean(word == code)
  pe <- mean(word) * mean(code) + mean(!word) * mean(!code)
  data.frame(top_code = k, coded = sum(code), with_keyword = sum(word),
             both = sum(word & code), code_only = sum(code & !word),
             keyword_only = sum(word & !code), agreement = round(100 * po, 1),
             kappa = round((po - pe) / (1 - pe), 2),
             code_only_ids = paste(ids[code & !word], collapse = " "),
             keyword_only_ids = paste(ids[word & !code], collapse = " "))
}))
save_out(keyword_check, "valid_keywords.csv")
print(keyword_check[, 1:8], row.names = FALSE)

# 8. Broader rule: also count a topic when a keyword from step 7 appears
broad_extra <- do.call(rbind, lapply(setdiff(names(keywords), "TOP13"), function(k)
  data.frame(candidate_id = ids[grepl(keywords[[k]], text_flat)], top_code = k)))
broad <- share_by_year(unique(rbind(topics, broad_extra)), ids, "Code or keyword")
broad <- broad[broad$topic %in% focus[names(keywords)], ]   # no keywords for education and autonomy
save_out(rbind(shares, broad), "sens_topic_shares.csv")
print(broad, row.names = FALSE)
