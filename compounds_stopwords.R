# Word lists for preprocessing (used by 02_keyness.R and 03_sensitivity.R)

# Compound terms to join. The spaces show where tokens() splits them.
# The last line was added after checking collocations and KWIC.
compound_terms <- c("族 語", "原住民 族", "部 落", "人工 智慧", "生成 式",
                    "原 鄉", "創 生", "慕 谷 慕 魚", "增 修 條文",
                    "基本 法", "保留 地", "課 綱",
                    "原 民", "原 保 地", "花 東", "長 照", "偏 鄉", "文 創", "禁 伐", "建 置")

# Stopwords 1: words found in almost every platform (removed from word clouds only)
stop_wordcloud <- c("原住民", "原住民族", "部落", "台灣", "族人")

# Stopwords 2: policy verbs, function words and numerals (removed from all analyses)
stop_general <- c("推動", "爭取", "建立", "完成", "提高", "提升", "提供", "讓", "將",
                  "有", "在", "和", "設", "之", "及", "並", "對", "其", "應", "依",
                  "的", "與", "以", "為", "等", "於", "或", "也", "是", "至", "由", "各", "所",
                  "我們", "要有", "第", "條", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十")

# Stopwords 3: fragments left after joining compounds (see output/02_fragments_kwic.csv)
stop_fragments <- c("原", "促", "化", "東", "躍", "暨", "做", "幹", "下", "地")
