# Topic shares by election year, constituency and party
#
# Run from the repository folder: source("01_topics.R", encoding = "UTF-8")
# Input:  data/topics.csv, data/platforms.csv
# Output: output/top_heatmap.png, top_shares_by_year.csv, shares_by_constituency.csv,
#         shares_by_party.csv, topics_per_candidate.csv

library(ggplot2)

# Topic labels as in the codebook in the paper's appendix
top_labels <- c(
  TOP01 = "Indigenous autonomy and co-management",
  TOP02 = "Political representation and electoral systems",
  TOP03 = "The Indigenous Peoples Basic Law and related legal frameworks",
  TOP04 = "Land rights and reserved land",
  TOP05 = "Judicial protections for Indigenous peoples",
  TOP06 = "Protection of hunting rights",
  TOP07 = "Name and status recognition for Pingpu peoples",
  TOP08 = "Indigenous language revitalization and status",
  TOP09 = "Cultural and artistic transmission and cultivation",
  TOP10 = "Education systems and teacher training",
  TOP11 = "Sports talent development",
  TOP12 = "Employment, labor rights and worker protections",
  TOP13 = "Industry, tourism and local economic development",
  TOP14 = "Financial services and access to financing",
  TOP15 = "Housing rights and assistance",
  TOP16 = "Transportation, public facilities and infrastructure",
  TOP17 = "Nuclear waste and environmental protection",
  TOP18 = "Medical services and health support",
  TOP19 = "Long-term care and caregiver support",
  TOP20 = "Support for youth returning home",
  TOP21 = "Youth talent development",
  TOP22 = "Improving Indigenous competitiveness"
)

# Denominator: all candidates in each election, including the three candidates who made
# no proposal for future action and therefore do not appear in topics.csv
totals <- c("2016" = 23, "2020" = 21, "2024" = 19)

topic_file <- "data/topics.csv"
topics <- read.csv(topic_file, fileEncoding = "UTF-8-BOM", colClasses = "character")
if (!all(c("candidate_id", "top_code") %in% names(topics))) {
  stop("data/topics.csv needs the columns candidate_id and top_code.")
}
topics <- data.frame(year = substr(trimws(topics$candidate_id), 1, 4),
                     candidate_id = trimws(topics$candidate_id),
                     top_code = toupper(trimws(topics$top_code)))

# Count each candidate once per topic
topics <- unique(topics[topics$top_code %in% names(top_labels), ])

counts <- table(factor(topics$top_code, names(top_labels)),
                factor(topics$year, names(totals)))
shares <- as.data.frame(counts, stringsAsFactors = FALSE)
names(shares) <- c("top_code", "year", "n")
shares$total <- totals[shares$year]
shares$percent <- 100 * shares$n / shares$total
shares$column <- paste0(shares$year, "\n(n = ", shares$total, ")")

# Wrap long topic labels
wrapped <- sapply(top_labels, function(s) paste(strwrap(s, 38), collapse = "\n"))
shares$label <- factor(wrapped[shares$top_code], levels = rev(wrapped))

# Use Fira Sans if it is installed, otherwise the default font
has_fira <- requireNamespace("systemfonts", quietly = TRUE) &&
  requireNamespace("ragg", quietly = TRUE) &&
  "Fira Sans" %in% systemfonts::system_fonts()$family
font <- if (has_fira) "Fira Sans" else ""

p <- ggplot(shares, aes(x = column, y = label, fill = percent)) +
  geom_tile(color = "white", linewidth = 0.8) +
  geom_text(aes(label = sprintf("%.1f%%", percent)), size = 3, family = font,
            color = "#14202B") +
  scale_x_discrete(position = "top", expand = c(0, 0)) +
  scale_y_discrete(expand = c(0, 0)) +
  scale_fill_gradient(low = "#F4F8FC", high = "#3F87CC", limits = c(0, 100),
                      guide = "none") +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 9, base_family = font) +
  theme(panel.grid = element_blank(),
        axis.text.y = element_text(color = "#14202B", size = 8, lineheight = 0.9),
        axis.text.x.top = element_text(color = "#14202B", size = 9.5),
        plot.margin = margin(2, 2, 2, 2))

# Save the figure (with ragg if it is installed)
output_dir <- "output"
dir.create(output_dir, showWarnings = FALSE)
png_device <- if (requireNamespace("ragg", quietly = TRUE)) ragg::agg_png else "png"
ggsave(file.path(output_dir, "top_heatmap.png"), p, width = 5.6, height = 7,
       dpi = 400, bg = "white", device = png_device)

shares <- shares[order(shares$top_code, shares$year), ]
shares$percent <- round(shares$percent, 1)
write.csv(shares[, c("top_code", "year", "n", "total", "percent")],
          file.path(output_dir, "top_shares_by_year.csv"), row.names = FALSE)

# ---- Comparison by constituency and party (three elections combined) ----------

candidates <- read.csv("data/platforms.csv", fileEncoding = "UTF-8-BOM",
                       colClasses = "character", check.names = FALSE)
party <- candidates$party   # "無" means independent
candidates$party_group <- ifelse(party == "中國國民黨", "KMT",
                          ifelse(party == "民主進步黨", "DPP",
                          ifelse(party == "無", "Independent", "Small parties")))

share_by_group <- function(group) {
  do.call(rbind, lapply(names(top_labels), function(k) {
    has <- candidates$candidate_id %in% topics$candidate_id[topics$top_code == k]
    data.frame(top_code = k, topic = top_labels[[k]], group = names(table(group)),
               n = as.vector(tapply(has, group, sum)), total = as.vector(table(group)),
               percent = round(100 * as.vector(tapply(has, group, mean)), 1))
  }))
}
write.csv(share_by_group(candidates$constituency),
          file.path(output_dir, "shares_by_constituency.csv"), row.names = FALSE)
write.csv(share_by_group(candidates$party_group),
          file.path(output_dir, "shares_by_party.csv"), row.names = FALSE)

# Mean number of topics per candidate (without the three candidates with no proposals)
n_topics <- table(factor(topics$candidate_id, candidates$candidate_id))
per_candidate <- aggregate(as.vector(n_topics)[n_topics > 0],
                           list(party_group = candidates$party_group[n_topics > 0]), mean)
names(per_candidate)[2] <- "mean_topics"
write.csv(per_candidate, file.path(output_dir, "topics_per_candidate.csv"), row.names = FALSE)
print(per_candidate)
