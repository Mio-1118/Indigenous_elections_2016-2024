# Rebuild every result in output/.
# In RStudio: open replication.Rproj first, then source this file.

if (!l10n_info()[["UTF-8"]]) stop("Please run R in a UTF-8 locale (on Windows, R 4.2 or later).")
needed <- c("quanteda", "quanteda.textstats", "ggplot2")
missing <- needed[!sapply(needed, requireNamespace, quietly = TRUE)]
if (length(missing) > 0) stop("Please install first: ", paste(missing, collapse = ", "))

source("01_topics.R", encoding = "UTF-8")
source("02_keyness.R", encoding = "UTF-8")
source("03_sensitivity.R", encoding = "UTF-8")

# Versions used. Segmentation depends on the ICU library, so its version is recorded too.
pkgs <- c("quanteda", "quanteda.textstats", "stringi", "ggplot2", "wordcloud", "ragg")
pkgs <- pkgs[sapply(pkgs, requireNamespace, quietly = TRUE)]
writeLines(c(R.version.string,
             paste(pkgs, sapply(pkgs, function(p) as.character(packageVersion(p)))),
             paste("ICU", stringi::stri_info()$ICU.version)),
           file.path("output", "versions.txt"))
