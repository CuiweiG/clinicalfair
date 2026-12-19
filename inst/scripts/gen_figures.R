devtools::load_all(".", quiet = TRUE)
library(ggplot2)
library(patchwork)

data(compas_sim)
fd <- fairness_data(compas_sim$risk_score, compas_sim$recidivism,
                     compas_sim$race)
fm <- fairness_metrics(fd)
mit <- threshold_optimize(fd, objective = "equalized_odds")

od <- "man/figures"

## Okabe-Ito colour-blind-safe palette, applied by position: the first
## group blue (5), the second vermilion (6)
okabe_ito <- c("#E69F00", "#56B4E9", "#009E73", "#F0E442",
               "#0072B2", "#D55E00", "#CC79A7", "#000000")
grp_cols <- okabe_ito[c(5, 6)]
pub_family <- function() {
    families <- systemfonts::system_fonts()$family
    for (f in c("Helvetica", "Arial")) if (f %in% families) return(f)
    "sans"
}
## Every text element at 7 pt or more at the printed widths of 180 and 88 mm
theme_pub <- function(base = 7) {
    theme_minimal(base_size = base, base_family = pub_family()) +
        theme(text = element_text(colour = "black"),
              axis.text = element_text(size = base, colour = "grey15"),
              axis.title = element_text(size = base + 0.5),
              panel.grid.minor = element_blank(),
              panel.grid.major = element_line(linewidth = 0.25, colour = "grey90"),
              axis.line = element_line(linewidth = 0.35, colour = "grey30"),
              axis.ticks = element_line(linewidth = 0.3, colour = "grey30"),
              strip.text = element_text(size = base, face = "bold", hjust = 0),
              legend.text = element_text(size = base),
              legend.key.size = unit(3, "mm"),
              plot.tag = element_text(size = base + 2, face = "bold"))
}
rate_labels <- scales::label_number(accuracy = 0.01, drop0trailing = TRUE)

## Numbers quoted in the README captions
groups <- fd$groups
auc <- vapply(groups, function(g) {
    fm$value[fm$metric == "auc" & fm$group == g]
}, numeric(1))
cat("groups:", paste(groups, collapse = ", "), "\n")
cat(sprintf("thresholds: %s\n", paste(sprintf("%s %.2f", names(mit$thresholds),
                                              mit$thresholds), collapse = ", ")))
cat(sprintf("AUC: %s\n", paste(sprintf("%s %.3f", groups, auc), collapse = ", ")))
cat(sprintf("accuracy before %.3f, after %.3f\n", mit$accuracy_before,
            mit$accuracy_after))

## ============================================================
## Fig 1a: the gap between the groups, before and after the search
## ============================================================
fig1_number_map <- c(a = "gaps between the groups", b = "ROC curves and operating points")
key_metrics <- c("selection_rate", "tpr", "fpr")
metric_label <- c(selection_rate = "Selection rate", tpr = "True positive rate",
                  fpr = "False positive rate")
stage_levels <- c("Threshold 0.5 in both groups",
                  sprintf("Group thresholds for equalized odds\n(%s)",
                          paste(sprintf("%s %.2f", names(mit$thresholds),
                                        mit$thresholds), collapse = ", ")))
point_levels <- c("Threshold 0.5", "Group threshold")

pick <- function(m, stage, point) {
    d <- as.data.frame(m)[m$metric %in% key_metrics, c("group", "metric", "value")]
    d$stage <- stage
    d$point <- point
    d
}
cmp <- rbind(pick(mit$before, stage_levels[1], point_levels[1]),
             pick(mit$after, stage_levels[2], point_levels[2]))
for (i in seq_len(nrow(cmp))) {
    cat(sprintf("%-15s %-6s %-30s %.3f\n", cmp$metric[i], cmp$group[i],
                substr(cmp$stage[i], 1, 30), cmp$value[i]))
}
cmp$metric_lab <- factor(metric_label[cmp$metric], levels = rev(metric_label[key_metrics]))
cmp$stage <- factor(cmp$stage, levels = stage_levels)
cmp$point <- factor(cmp$point, levels = point_levels)
cmp$group <- factor(cmp$group, levels = groups)

seg_df <- do.call(rbind, lapply(split(cmp, list(cmp$metric_lab, cmp$stage), drop = TRUE),
                                function(d) {
    data.frame(metric_lab = d$metric_lab[1], stage = d$stage[1],
               lo = min(d$value), hi = max(d$value))
}))
seg_df$gap <- sprintf("%.2f", seg_df$hi - seg_df$lo)
## column header over the gaps, in the top panel only
gap_head <- data.frame(stage = factor(stage_levels[1], levels = stage_levels),
                       x = 1.04, y = 3.65, label = "Gap")

pa <- ggplot(cmp, aes(x = value, y = metric_lab)) +
    geom_segment(data = seg_df, aes(x = lo, xend = hi, yend = metric_lab),
                 colour = "grey80", linewidth = 1.6, lineend = "round") +
    geom_point(aes(colour = group, shape = point), size = 2, stroke = 0.8,
               fill = "white") +
    geom_text(data = seg_df, aes(x = 1.04, label = gap), hjust = 0,
              size = 7 / .pt, family = pub_family(), colour = "grey25") +
    geom_text(data = gap_head, aes(x = x, y = y, label = label),
              inherit.aes = FALSE, hjust = 0, size = 7 / .pt,
              family = pub_family(), colour = "grey25", fontface = "bold") +
    facet_wrap(~ stage, ncol = 1) +
    scale_colour_manual(values = grp_cols, name = NULL, drop = FALSE) +
    scale_shape_manual(values = c(21, 16), name = NULL, drop = FALSE) +
    scale_x_continuous(breaks = seq(0, 1, 0.25), labels = rate_labels,
                       expand = expansion(add = c(0.02, 0))) +
    coord_cartesian(xlim = c(0, 1.12), clip = "off") +
    labs(x = "Rate", y = NULL) +
    theme_pub() +
    theme(panel.grid.major.y = element_blank(),
          axis.line.y = element_blank(), axis.ticks.y = element_blank())

## ============================================================
## Fig 1b: ROC curve of each group and its operating points
## ============================================================
roc_group <- function(pred, lab) {
    th <- c(Inf, sort(unique(pred), decreasing = TRUE))
    data.frame(fpr = vapply(th, function(t) mean(pred[lab == 0] >= t), numeric(1)),
               tpr = vapply(th, function(t) mean(pred[lab == 1] >= t), numeric(1)))
}
roc_df <- do.call(rbind, lapply(groups, function(g) {
    idx <- fd$protected == g
    cbind(group = g, roc_group(fd$predictions[idx], fd$labels[idx]))
}))
roc_df$group <- factor(roc_df$group, levels = groups)

op <- do.call(rbind, lapply(list(list(mit$before, point_levels[1]),
                                 list(mit$after, point_levels[2])), function(x) {
    m <- as.data.frame(x[[1]])
    do.call(rbind, lapply(groups, function(g) {
        data.frame(group = g, point = x[[2]],
                   fpr = m$value[m$metric == "fpr" & m$group == g],
                   tpr = m$value[m$metric == "tpr" & m$group == g])
    }))
}))
op$group <- factor(op$group, levels = groups)
op$point <- factor(op$point, levels = point_levels)

pb <- ggplot(roc_df, aes(x = fpr, y = tpr, colour = group)) +
    geom_abline(linetype = "dashed", colour = "grey60", linewidth = 0.3) +
    geom_path(linewidth = 0.55) +
    geom_point(data = op, aes(shape = point), size = 2, stroke = 0.8,
               fill = "white") +
    annotate("text", x = 0.98, y = c(0.13, 0.05), hjust = 1,
             size = 7 / .pt, family = pub_family(), colour = grp_cols,
             label = sprintf("%s: AUC %.2f", groups, auc)) +
    scale_colour_manual(values = grp_cols, guide = "none") +
    scale_shape_manual(values = c(21, 16), guide = "none") +
    scale_x_continuous(breaks = seq(0, 1, 0.25), labels = rate_labels) +
    scale_y_continuous(breaks = seq(0, 1, 0.25), labels = rate_labels) +
    coord_equal(xlim = c(0, 1), ylim = c(0, 1), expand = FALSE, clip = "off") +
    labs(x = "False positive rate", y = "True positive rate") +
    theme_pub()

fig1 <- (pa | pb) +
    plot_layout(widths = c(1.3, 1), guides = "collect") +
    plot_annotation(tag_levels = "a") &
    theme(legend.position = "bottom", legend.box = "horizontal",
          legend.margin = margin(0, 4, 0, 4, "mm"))
## Drawn 150 mm wide and saved at 360 dpi, so the PNG keeps its pixel width
## while the text stays readable at the width a README is shown
ggsave(file.path(od, "fig1_fairness_audit.png"),
       fig1, width = 150, height = 80, units = "mm",
       dpi = 360, bg = "white", device = ragg::agg_png)
cat("fig1 done\n")

## ============================================================
## Fig 2: Calibration by group, with Wilson intervals
## ============================================================
## Wilson score interval, never Wald: correct near 0 and 1 and for small n
wilson_ci <- function(x, n, conf = 0.95) {
    z <- stats::qnorm(1 - (1 - conf) / 2)
    phat <- x / n
    denom <- 1 + z^2 / n
    centre <- (phat + z^2 / (2 * n)) / denom
    half <- z * sqrt(phat * (1 - phat) / n + z^2 / (4 * n^2)) / denom
    data.frame(estimate = phat, lower = centre - half, upper = centre + half)
}

cal_rows <- list()
for (grp in groups) {
    idx <- fd$protected == grp
    pred <- fd$predictions[idx]
    lab <- fd$labels[idx]
    breaks <- seq(0, 1, length.out = 11)
    bins <- cut(pred, breaks, include.lowest = TRUE)
    for (b in levels(bins)) {
        b_idx <- bins == b
        if (sum(b_idx) < 2) next
        ci <- wilson_ci(sum(lab[b_idx]), sum(b_idx))
        cal_rows <- c(cal_rows, list(data.frame(
            group = grp, bin_mid = mean(pred[b_idx]),
            observed = ci$estimate, lower = ci$lower, upper = ci$upper,
            n = sum(b_idx), stringsAsFactors = FALSE)))
    }
}
cal_df <- do.call(rbind, cal_rows)
cal_df$group <- factor(cal_df$group, levels = groups)
cat("calibration bins:\n")
print(cal_df, digits = 3, row.names = FALSE)

fig2 <- ggplot(cal_df, aes(x = bin_mid, y = observed, colour = group)) +
    geom_abline(linetype = "dashed", colour = "grey60", linewidth = 0.3) +
    geom_linerange(aes(ymin = lower, ymax = upper), linewidth = 0.4,
                   alpha = 0.7) +
    geom_line(linewidth = 0.5) +
    geom_point(size = 1.5) +
    scale_colour_manual(values = grp_cols, name = NULL) +
    scale_x_continuous(breaks = seq(0, 1, 0.25), labels = rate_labels) +
    scale_y_continuous(breaks = seq(0, 1, 0.25), labels = rate_labels) +
    coord_equal(xlim = c(-0.02, 1.02), ylim = c(-0.02, 1.02), expand = FALSE) +
    labs(x = "Predicted probability",
         y = "Share of records with the outcome") +
    theme_pub() +
    theme(legend.position = "inside", legend.position.inside = c(0.03, 0.97),
          legend.justification = c(0, 1),
          legend.background = element_rect(fill = "white", colour = NA),
          plot.margin = margin(2, 4, 2, 2, "mm"))

ggsave(file.path(od, "fig2_calibration.png"),
       fig2, width = 88, height = 88, units = "mm",
       dpi = 300, bg = "white", device = ragg::agg_png)
cat("fig2 done\n")
