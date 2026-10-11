## Install the R packages used by effortlib and the analyses (versions used for the thesis: see sessionInfo.txt)
pk <- c("data.table", "jsonlite", "ggplot2", "patchwork", "lme4", "lmerTest", "emmeans", "brglm2", "scales",
        "ragg", "ggdist", "systemfonts", "pkgload")
install.packages(setdiff(pk, rownames(installed.packages())))
