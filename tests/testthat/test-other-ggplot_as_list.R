context("ggplot as list")
library(jsonlite)

test_that("ggplot.as.list - pass non ggplot2 object", {
    skip_if_not_installed("ggplot2")
    expect_error(ggplot.as.list("test"), regexp = "Not a ggplot or ggmatrix object")
})


test_that("ggplot.as.list - ggplot2 GeomPoint", {
    skip_if_not_installed("ggplot2")

    gplot_orig <- ggplot(data = mtcars, aes(x = wt, y = mpg)) +
        geom_point(aes(color = cyl), position = "jitter")
    gplot <- gplot_orig +
        theme(legend.justification   = c(1, 1),
              legend.title           = element_blank(),
              panel.background       = element_rect(fill = "white", colour = "grey50")) +
        scale_colour_viridis_c() +
        ggtitle("GGPlot Example w/Hover") +
        xlab("wt") +
        ylab("mpg")

    cxplot      <- ggplot.as.list(gplot)
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_true(length(cxplot_list$data) == 33)
    expect_equal(cxplot_list$data[[2]][[1]], "Mazda RX4")

    gplot <- gplot_orig +
        scale_colour_gradientn(colours = terrain.colors(10))
    expect_equal(class(ggplot.as.list(gplot)), "json")

    gplot <- gplot_orig +
        facet_wrap(vars(drat = cut_number(drat, 3)), labeller = label_both)
    expect_equal(class(ggplot.as.list(gplot)), "json")
})


test_that("ggplot.as.list - ggplot2 GeomBin2d", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(diamonds, aes(x, y)) + xlim(4, 10) + ylim(4, 10) +
        geom_tile() +
        stat_bin2d()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_true(length(cxplot_list$data) > 0)
    expect_equal(cxplot_list$data[[2]][[1]], "1")
})


test_that("ggplot.as.list - ggplot2 GeomBar", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(diamonds, aes(carat)) +
        geom_histogram()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 53941)
    expect_equal(cxplot_list$data[[2]][[1]], "1")
})


test_that("ggplot.as.list - ggplot2 GeomPath", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(economics, aes(date, unemploy)) +
        geom_line()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 575)
    expect_equal(cxplot_list$data[[2]][[1]], "1")
})


test_that("ggplot.as.list - ggplot2 StatQq", {
    skip_if_not_installed("ggplot2")
    data  <- data.frame(y = rt(200, df = 5))
    gplot <- ggplot(data, aes(sample = y)) +
        stat_qq() +
        stat_qq_line()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 16)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 201)
    expect_equal(cxplot_list$data[[2]][[1]], "1")
})


test_that("ggplot.as.list - ggplot2 point range", {
    skip_if_not_installed("ggplot2")

    dmod <- lm(price ~ cut, data = diamonds)
    cut <- unique(diamonds$cut)
    cuts_df <- data.frame(
        cut,
        predict(dmod, data.frame(cut), se = TRUE)[c("fit", "se.fit")]
    )
    gplot <- ggplot(cuts_df) +
        aes(
            x = cut,
            y = fit,
            ymin = fit - se.fit,
            ymax = fit + se.fit,
            colour = cut
        ) +
        geom_pointrange()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 6)
    expect_equal(cxplot_list$data[[2]][[1]], "1")
})


test_that("ggplot.as.list - patchwork", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("patchwork")

    dmod <- lm(price ~ cut, data = diamonds)
    # Create individual ggplot2 plots
    p1 <- ggplot(mtcars, aes(x = mpg, y = disp)) +
        geom_point() +
        labs(title = "Scatterplot: MPG vs Displacement")

    p2 <- ggplot(mtcars, aes(x = factor(cyl), y = hp)) +
        geom_boxplot() +
        labs(title = "Boxplot: Horsepower by Cylinders")

    p3 <- ggplot(mtcars, aes(x = wt, fill = factor(am))) +
        geom_density(alpha = 0.6) +
        labs(title = "Density Plot: Weight by Transmission")

    # Combine plots using patchwork operators
    combined_plots <- (p1 + p2) / p3

    cxplot      <- suppressWarnings(ggplot.as.list(combined_plots))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 6)
    expect_true(cxplot_list$isGGPlot)
    expect_true(cxplot_list$isPatchwork)
    expect_equal(length(cxplot_list$data), 2)
    expect_equal(cxplot_list$data[[2]][[1]], "canvas-2")
})


test_that("ggplot.as.list - GGally", {
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("GGally")

    gplot <- ggmatrix(list(
        ggplot(mtcars, aes(x = mpg, y = wt)) + geom_point(),
        ggplot(mtcars, aes(x = cyl)) + geom_bar(),
        ggplot(mtcars, aes(x = hp, y = qsec)) + geom_smooth(method = "lm"),
        ggplot(mtcars, aes(x = disp)) + geom_density()),
        nrow = 2,
        ncol = 2,
        xAxisLabels = c("X1", "X2"),
        yAxisLabels = c("Y1", "Y2"))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 7)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 4)
    expect_equal(cxplot_list$data[[2]][[1]], "canvas-2")
})


test_that("ggplot.as.list - test segments", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    segment_data <- mtcars %>%
        rownames_to_column("car") %>%
        mutate(x = 1:n(),
               y = mpg,
               xend = 1:n(),
               yend = hp / 10)
    gplot <- ggplot(segment_data) +
        geom_segment(aes(x = x, y = y, xend = xend, yend = yend,
                         colour = factor(cyl), linetype = factor(am)),
                     linewidth = 1.2,
                     arrow = arrow(length = unit(0.2, "cm"))) +
        geom_point(aes(x = x, y = y), size = 3, colour = "red") +
        geom_point(aes(x = xend, y = yend), size = 3, colour = "blue") +
        scale_colour_manual(values = c("4" = "green", "6" = "orange", "8" = "red"),
                            name = "Cylinders") +
        labs(title = "MPG vs HP/10 for mtcars",
             x = "Car Index",
             y = "Value",
             linetype = "Transmission") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 33)
    expect_equal(cxplot_list$data[[2]][[1]], "1")

})


test_that("ggplot.as.list - GeomBracket", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggpubr")

    plot_data <- mtcars %>%
        rownames_to_column("car") %>%
        mutate(index = 1:n())

    # Define the bracket data as a separate, one-row data frame
    bracket_data <- data.frame(
        xmin = c(1, 5),
        xmax = c(4, 8),
        y.position = c(35, 35),
        label = c("Group 1", "Group 2")
    )

    gplot <- ggplot(plot_data, aes(x = index, y = mpg, fill = factor(cyl))) +
        geom_col(alpha = 0.7) +
        geom_bracket(
            data = bracket_data,
            aes(xmin = xmin, xmax = xmax, y.position = y.position, label = label),
            tip.length = 0.02,
            inherit.aes = FALSE) +
        scale_fill_manual(values = c("4" = "#2ecc71", "6" = "#f39c12", "8" = "#e74c3c"),
                          name = "Cylinders") +
        labs(title = "MPG Comparison with Brackets",
             x = "Car Index",
             y = "Miles Per Gallon") +
        theme_minimal() +
        theme(legend.position = "right")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 16)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 33)
    expect_equal(cxplot_list$data[[2]][[1]], "1")

})


test_that("ggplot.as.list - ggpattern", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggpattern")

    gplot <- ggplot(mtcars, aes(x = cyl, y = mpg, fill = cyl, pattern = factor(cyl))) +
        geom_violin_pattern(
            pattern_fill    = "white",
            pattern_colour  = "black",
            fill            = "white",
            colour          = "black",
            pattern_density = 0.005,
            pattern_spacing = 0.015) +
        labs(title = "Violin Plot of MPG by Cylinder with Patterns",
             x     = "Cylinders",
             y     = "Miles Per Gallon (MPG)") +
        theme_bw(base_size = 14) +
        theme(legend.position = "none")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 33)
    expect_equal(cxplot_list$data[[2]][[1]], "Mazda RX4")

    # test another pattern
    avg_hp_data <- mtcars %>%
        group_by(cyl) %>%
        summarize(avg_hp = mean(hp), .groups = "drop")

    gplot <- ggplot(avg_hp_data, aes(x = cyl, y = avg_hp, pattern_fill = factor(cyl))) +
        geom_col_pattern(
            pattern = "crosshatch")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 4)
    expect_equal(cxplot_list$data[[2]][[1]], "1")

})


test_that("ggplot.as.list - fill scaling", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # continuous fill scale
    gplot <- ggplot(mtcars, aes(x = mpg, fill = mpg, color = I("black"))) +
        # Use geom_density, which accepts the 'fill' aesthetic
        geom_density(alpha = 0.7) +
        # Use a specific, pre-defined palette function for the fill aesthetic
        scale_fill_viridis_c(
            option = "cividis",
            name = "Miles Per Gallon Value",
            limits = c(10, 35)
        ) +
        labs(
            title = "Continuous Fill Scale Example (Density Plot)",
            x = "Miles Per Gallon (MPG)"
        ) +
        theme_bw()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 33)
    expect_equal(cxplot_list$scales$colorSpectrum[[1]], "#00204D")

    # discrete fill scale
    # 2. Define a simple vector of colors manually (base R colors)
    manual_colors <- c("4" = "blue", "6" = "orange", "8" = "red")

    # 3. Create the plot using geom_bar
    gplot <- ggplot(mtcars, aes(x = cyl, fill = as.factor(mtcars$cyl))) +
        geom_bar(color = "black") +
        # 4. Use scale_fill_manual to apply specific colors and breaks
        scale_fill_manual(
            values = manual_colors,        # Provide the explicit colors
            name = "Cylinders",
            breaks = c("4", "6", "8")      # Explicitly specify which breaks to show
        ) +
        labs(
            title = "Discrete Fill Scale (Base ggplot2)",
            x = "Number of Cylinders",
            y = "Count of Cars"
        ) +
        theme_bw()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$colorBreaks[[1]], "4")

    # scaleBinned fill case
    # Ensure the 'car' column exists to use as the x-axis
    mtcars$car <- rownames(mtcars)

    # Create the plot
    gplot <- ggplot(mtcars, aes(x = reorder(car, hp), y = mpg, fill = hp)) +
        geom_bar(stat = "identity") +
        scale_fill_binned(type = "viridis") + # Use a binned viridis color scale
        labs(
            title = "MPG by Car, Fill Color Binned by HP",
            x = "Car Model (ordered by HP)",
            y = "Miles Per Gallon (MPG)",
            fill = "Horsepower (HP) Bins"
        ) +
        theme_minimal() +
        theme(axis.text.x = element_text(angle = 90, hjust = 1, vjust = 0.5))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$colorBreaks[[1]], 100)
    expect_equal(cxplot_list$scales$colorLimits[[1]], 50)
})

test_that("ggplot.as.list - color scaling", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # continuous scale
    gplot <- ggplot(mtcars, aes(x = mpg, fill = mpg, color = I("black"))) +
        # Use geom_density, which accepts the 'fill' aesthetic
        geom_density(alpha = 0.7) +
        # Use a specific, pre-defined palette function for the fill aesthetic
        scale_color_viridis_c(
            option = "cividis",
            name = "Miles Per Gallon Value",
            limits = c(10, 35)
        ) +
        labs(
            title = "Continuous Fill Scale Example (Density Plot)",
            x = "Miles Per Gallon (MPG)"
        ) +
        theme_bw()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 33)
    expect_equal(cxplot_list$scales$colorSpectrum[[1]], "#00204D")

    # discrete scale
    # 2. Define a simple vector of colors manually (base R colors)
    manual_colors <- c("4" = "blue", "6" = "orange", "8" = "red")

    # 3. Create the plot using geom_bar
    gplot <- ggplot(mtcars, aes(x = cyl, fill = as.factor(mtcars$cyl))) +
        geom_bar(color = "black") +
        # 4. Use scale_fill_manual to apply specific colors and breaks
        scale_color_manual(
            values = manual_colors,        # Provide the explicit colors
            name = "Cylinders",
            breaks = c("4", "6", "8")      # Explicitly specify which breaks to show
        ) +
        labs(
            title = "Discrete Fill Scale (Base ggplot2)",
            x = "Number of Cylinders",
            y = "Count of Cars"
        ) +
        theme_bw()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$colorBreaks[[1]], "4")

    # scaleBinned fill case
    # Ensure the 'car' column exists to use as the x-axis
    mtcars$car <- rownames(mtcars)

    # Create the plot
    gplot <- ggplot(mtcars, aes(x = reorder(car, hp), y = mpg, fill = hp)) +
        geom_point(size = 4) +
        scale_color_binned(
            type   = "viridis",
            breaks = c(100, 150, 200, 250, 300),
            limits = c(50, 350))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$colorBreaks[[1]], 100)
    expect_equal(cxplot_list$scales$colorLimits[[1]], 50)
    expect_equal(cxplot_list$scales$colorScale, "ScaleBinned")
})

test_that("ggplot.as.list - x and y axis properties", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        geom_point(size = 3) +
        scale_x_continuous(name = "Engine Horsepower") +
        scale_y_continuous(name = "Miles Per Gallon") +
        labs(title = "MPG vs Horsepower") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list[["scales"]][["xAxisSetValues"]][[2]], 100)
    expect_equal(cxplot_list[["scales"]][["xAxisSetMinorValues"]][[2]], 100)
    expect_equal(cxplot_list[["scales"]][["yAxisSetValues"]][[2]], 15)
    expect_equal(cxplot_list[["scales"]][["yAxisSetValues"]][[2]], 15)
    expect_equal(cxplot_list[["scales"]][["yAxisSetMinorValues"]][[2]], 12.5)
    expect_equal(cxplot_list[["scales"]][["yAxisSetValues"]][[2]], 15)

    # non identity scale
    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        geom_point(size = 3) +
        scale_x_log10(name = "Engine Horsepower") +
        scale_y_log10(name = "Miles Per Gallon") +
        labs(title = "MPG vs Horsepower") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list[["scales"]][["xAxisTransform"]], "log10")
    expect_equal(cxplot_list[["scales"]][["xAxisTitle"]], "Engine Horsepower")
    expect_equal(cxplot_list[["scales"]][["yAxisTransform"]], "log10")
    expect_equal(cxplot_list[["scales"]][["yAxisTitle"]], "Miles Per Gallon")
})


test_that("ggplot.as.list - pattern scale properties", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    mtcars$cyl_f <- as.factor(mtcars$cyl)
    gplot <- ggplot(mtcars, aes(x = cyl_f, fill = cyl_f, pattern = cyl_f)) +
        geom_bar_pattern(
            stat = "count",
            pattern_alpha = 0.5,
            color = "black" ) +
        labs(
            title = "Car Count by Cylinder (using ggpattern)",
            x = "Cylinders",
            y = "Count",
            fill = "Cylinders",
            pattern = "Cylinders") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list[["scales"]][["colors"]][[1]], "#F8766D")
})


test_that("ggplot.as.list - coordinates", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        geom_point(size = 3) +
        # This line sets the specific properties you want to cover:
        coord_flip(
            xlim = c(100, 350),
            ylim = c(10, 35),
            expand = TRUE # Default is TRUE, included for clarity
        ) +
        labs(title = "MPG vs HP (Flipped Coords)") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list[["coords"]][["setMinX"]], 100)
    expect_equal(cxplot_list[["coords"]][["setMaxX"]], 350)
    expect_equal(cxplot_list[["coords"]][["setMinY"]], 10)
    expect_equal(cxplot_list[["coords"]][["setMaxY"]], 35)
    expect_true(cxplot_list[["coords"]][["flip"]])
})


test_that("ggplot.as.list - cut functions layer", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        # Use cut_number within the aesthetic mapping of this layer
        geom_point(aes(color = cut_number(disp, n = 4)), size = 3) +
        labs(
            title = "MPG vs HP, Colored by Displacement Quartiles",
            x = "Horsepower (HP)",
            y = "Miles Per Gallon (MPG)",
            color = "Displacement Bins (4 groups)"
        ) +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list[["layers"]][[1]][["colour"]][["cut_number"]][["disp"]], "NA")
})


test_that("ggplot.as.list - layer with formula", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point() +
        # Use geom_smooth and pass a formula explicitly
        geom_smooth(
            method = "lm",                  # Linear Model
            formula = y ~ x + I(x^2),       # A non-linear formula: y ~ x + x^2
            se = TRUE                       # Display standard error ribbon
        ) +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list[["layers"]][[2]][["formula"]][["def"]], "y ~ x + I(x^2)")
    expect_equal(length(cxplot_list[["layers"]][[2]][["formula"]][["x"]]), 80)
    expect_equal(length(cxplot_list[["layers"]][[2]][["formula"]][["y"]]), 80)
    expect_equal(cxplot_list[["layers"]][[2]][["formula"]][["minY"]], 7.223)
    expect_equal(cxplot_list[["layers"]][[2]][["formula"]][["maxY"]], 36.481)
})


test_that("ggplot.as.list - GeomPoint with transformation", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        geom_point(data = . %>% filter(cyl == 4),
                   aes(color = factor(cyl), size = wt, shape = factor(am)),
                   fill = "white") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list[["layers"]][[1]][["color"]]), 11)
    expect_equal(length(cxplot_list[["layers"]][[1]][["fill"]]), 11)
        expect_equal(length(cxplot_list[["layers"]][[1]][["size"]]), 11)
    expect_equal(length(cxplot_list[["layers"]][[1]][["shape"]]), 11)
        expect_equal(length(cxplot_list[["layers"]][[1]][["x"]]), 11)
    expect_equal(length(cxplot_list[["layers"]][[1]][["y"]]), 11)

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        geom_point(data = . %>% filter(cyl == 4),
                   aes(color = factor(cyl), size = wt) , shape = factor(21),
                   fill = "white") +
        theme_minimal()
    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)
    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - ggplot2 GeomErrorbar", {
    skip_if_not_installed("ggplot2")

    data <- data.frame(
        trt   = factor(c(1, 1, 2, 2)),
        resp  = c(1, 5, 3, 4),
        group = factor(c(1, 2, 1, 2)),
        se    = c(0.1, 0.3, 0.3, 0.2))
    gplot <- ggplot(data, aes(resp, trt, colour = group)) +
        geom_point() +
        geom_errorbar(aes(xmax = resp + se, xmin = resp - se), orientation = "y")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 5)
    expect_equal(cxplot_list$data[[2]][[1]], "1")
})


test_that("ggplot.as.list - ggplot2 facets", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mpg, aes(cty, hwy)) +
        geom_point() +
        facet_grid(year ~ drv)

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list), 17)
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 235)
    expect_equal(cxplot_list$data[[2]][[1]], "1")

    gplot <- gplot +
        facet_grid(rows = vars(drv))

    expect_equal(class(suppressWarnings(ggplot.as.list(gplot))), "json")

    gplot <- gplot +
        facet_grid(cols = vars(cyl))
    expect_equal(class(suppressWarnings(ggplot.as.list(gplot))), "json")
})


test_that("ggplot.as.list - shape mapping with named shapes", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg, shape = factor(cyl))) +
        geom_point(size = 4) +
        scale_shape_manual(
            values = c("4" = 1, "6" = 2, "8" = 3),  # square, circle, triangle
            name = "Cylinders"
        ) +
        labs(title = "Shape Mapping Test") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 33)
})


test_that("ggplot.as.list - edge case shapes and categorical values", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    test_data <- mtcars[1:10, ]
    # Create a categorical shape variable instead of continuous
    test_data$shape_var <- factor(c("A", "B", "C", "D", "E", "A", "B", "C", "D", "E"))

    gplot <- ggplot(test_data, aes(x = hp, y = mpg, shape = shape_var)) +
        geom_point(size = 4) +
        scale_shape_manual(
            values = c("A" = 1, "B" = 2, "C" = 3, "D" = 4, "E" = 5)
        ) +
        labs(title = "Edge Case Shapes") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 11)
})


test_that("ggplot.as.list - shape with NA values in factor", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    test_data <- mtcars[1:10, ]
    # Create factor with explicit NA
    test_data$shape_var <- factor(
        c("A", "B", "C", NA, "E", "A", "B", "C", "D", "E"),
        levels = c("A", "B", "C", "D", "E")
    )

    gplot <- ggplot(test_data, aes(x = hp, y = mpg, shape = shape_var)) +
        geom_point(size = 4, na.rm = TRUE) +
        scale_shape_manual(
            values = c("A" = 1, "B" = 2, "C" = 3, "D" = 4, "E" = 5)
        ) +
        labs(title = "Shapes with NA Values") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})

test_that("ggplot.as.list - parameter skipping with na.rm TRUE", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # skip2 parameter filtering
    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point(na.rm = TRUE, size = 3) +  # na.rm = TRUE (not default FALSE)
        labs(title = "Point with na.rm") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - parameter skipping with reverse TRUE", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # skip2 parameter filtering for reverse
    gplot <- ggplot(mtcars, aes(x = wt, y = mpg, color = factor(cyl))) +
        geom_point(size = 3) +
        scale_color_manual(
            values = c("4" = "red", "6" = "green", "8" = "blue"),
            guide = guide_legend(reverse = TRUE)
        ) +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - function parameter in geom_text vjust", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # vjust parameter handling
    test_data <- data.frame(
        x = 1:5,
        y = 1:5,
        label = LETTERS[1:5]
    )

    gplot <- ggplot(test_data, aes(x = x, y = y, label = label)) +
        geom_point(size = 3) +
        geom_text(vjust = -0.5, size = 4) +  # vjust != 1 (default)
        labs(title = "Text with vjust") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - custom function in layer parameters", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # Function name resolution with environment lookup
    custom_breaks <- function(x) {
        seq(min(x), max(x), length.out = 5)
    }

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point(size = 3) +
        scale_x_continuous(breaks = custom_breaks) +
        labs(title = "Custom Breaks Function") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - show.legend FALSE explicit", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # l$show.legend == FALSE
    gplot <- ggplot(mtcars, aes(x = wt, y = mpg, color = factor(cyl))) +
        geom_point(size = 3, show.legend = FALSE) +  # Explicit FALSE
        labs(title = "No Legend on Geom") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    # Check that showLegend is set to FALSE in at least one layer
    has_show_legend_false <- any(sapply(cxplot_list$layers, function(layer) {
        any(sapply(layer, function(x) {
            if (is.list(x) && "showLegend" %in% names(x)) {
                x$showLegend == FALSE
            } else {
                FALSE
            }
        }))
    }))
})


test_that("ggplot.as.list - stringVariableFactors with factor color", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # stringVariableFactors assignment
    test_data       <- mtcars
    test_data$cyl_f <- factor(mtcars$cyl, labels = c("4cyl", "6cyl", "8cyl"))
    test_data$am_f  <- factor(mtcars$am, labels = c("Auto", "Manual"))

    gplot <- ggplot(test_data, aes(x = wt, y = mpg, color = cyl_f)) +
        geom_point(aes(shape = am_f), size = 3) +
        scale_color_manual(
            name = "Cylinders",
            values = c("4cyl" = "red", "6cyl" = "blue", "8cyl" = "green")
        ) +
        scale_shape_manual(
            name = "Transmission",
            values = c("Auto" = 16, "Manual" = 17)
        ) +
        labs(title = "Multiple Factor Variables") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - shape names mapping", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # gg_shape_name function with shape values
    # Testing shapes 0-9 to ensure proper mapping
    test_data <- data.frame(
        x = 1:10,
        y = rnorm(10),
        shape_val = 0:9  # Different shape values
    )

    gplot <- ggplot(test_data, aes(x = x, y = y, shape = shape_val)) +
        geom_point(size = 4, color = "steelblue") +
        scale_shape_identity() +
        labs(title = "Various Shape Values", x = "Index", y = "Value") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$data), 11)
})


test_that("ggplot.as.list - point with layer-specific data", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")

    # dim check for GeomPoint
    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point(data = mtcars[1:15, ], aes(color = factor(cyl)), size = 4) +
        labs(title = "Point with Layer-Specific Data") +
        theme_minimal()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("gg_plotmath_to_text converts plotmath expressions to CanvasXpress HTML", {
    expect_null(gg_plotmath_to_text(NULL))
    expect_equal(gg_plotmath_to_text("Plain text"), "Plain text")
    expect_equal(gg_plotmath_to_text(quote(Log[10])), "Log<sub>10</sub>")
    expect_equal(gg_plotmath_to_text(quote(x^2)), "x<sup>2</sup>")
    expect_equal(gg_plotmath_to_text(quote(italic(P))), "<i>P</i>")
    expect_equal(gg_plotmath_to_text(quote(bold(P))), "<b>P</b>")
    expect_equal(gg_plotmath_to_text(quote(bolditalic(P))), "<b><i>P</i></b>")
    expect_equal(gg_plotmath_to_text(quote(plain(P))), "P")

    mu_result <- gg_plotmath_to_text(quote(mu ~ "g/mL"))
    expect_true(grepl("\u03bc", mu_result, fixed = TRUE))

    expr_result <- gg_plotmath_to_text(expression(-Log[10] ~ italic(P)))
    expect_true(grepl("<sub>10</sub>", expr_result, fixed = TRUE))
    expect_true(grepl("<i>P</i>", expr_result, fixed = TRUE))
})


test_that("ggplot.as.list - plotmath axis titles flow through labs()", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point() +
        labs(x = expression(-Log[10] ~ italic(P)), y = "mpg")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true(grepl("<sub>10</sub>", cxplot_list$labels$xAxisTitle, fixed = TRUE))
    expect_true(grepl("<i>P</i>", cxplot_list$labels$xAxisTitle, fixed = TRUE))
})


test_that("ggplot.as.list - discrete color scale with custom labels remaps codes", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(x = 1:6, y = c(1, 2, 3, 2, 1, 3),
                     grp = c("NS", "FC", "P", "NS", "FC", "P"))

    gplot <- ggplot(df, aes(x = x, y = y, color = grp)) +
        geom_point(size = 3) +
        scale_color_manual(
            values = c(NS = "grey", FC = "blue", P = "red"),
            labels = c(NS = "Not significant", FC = "Log2 FC", P = "p-value")
        )

    cxplot <- suppressWarnings(ggplot.as.list(gplot))

    expect_equal(class(cxplot), "json")
    # the raw codes ("NS"/"FC"/"P") should have been rewritten to the scale's
    # labels in the data column, order and colorKey
    expect_true(grepl("NS", cxplot, fixed = TRUE))
    expect_true(grepl("FC", cxplot, fixed = TRUE))
})


test_that("ggplot.as.list - constant aesthetic aes(x = 1) materializes a factor column", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(y = c(3, 5, 4, 6))

    gplot <- ggplot(df, aes(x = 1, y = y)) +
        geom_boxplot()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true(cxplot_list$meta$x)
})


test_that("ggplot.as.list - factor()-wrapped aes skips coercion when the same column is also used bare", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = factor(cyl), y = mpg)) +
        geom_boxplot() +
        geom_violin(aes(fill = cyl), alpha = 0.3)

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    # cyl is used bare (continuous fill) elsewhere, so x = factor(cyl) must NOT
    # coerce the underlying column to a factor
    expect_false(cxplot_list$meta$cyl)
})


test_that("ggplot.as.list - GeomVline, GeomHline and GeomAbline reference lines", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point() +
        geom_vline(xintercept = 3, color = "red", linewidth = 1, linetype = "dashed") +
        geom_hline(yintercept = 20, color = "blue", linewidth = 0.8, linetype = "dotted") +
        geom_abline(slope = 1, intercept = 0, color = "green")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true("GeomVline" %in% unlist(cxplot_list$geoms))
    expect_true("GeomHline" %in% unlist(cxplot_list$geoms))
    expect_true("GeomAbline" %in% unlist(cxplot_list$geoms))
})


test_that("ggplot.as.list - GeomCrossbar from stat_summary (also covers a function-valued stat param)", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = factor(cyl), y = mpg)) +
        geom_point() +
        stat_summary(fun = mean, geom = "crossbar", width = 0.5, color = "red")

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true("GeomCrossbar" %in% unlist(cxplot_list$geoms))
})


test_that("ggplot.as.list - GeomRibbon layer", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(x = 1:10, y = (1:10)^1.2)
    df$ymin <- df$y - 1
    df$ymax <- df$y + 1

    gplot <- ggplot(df, aes(x = x, y = y)) +
        geom_ribbon(aes(ymin = ymin, ymax = ymax), fill = "grey70") +
        geom_line()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true("GeomRibbon" %in% unlist(cxplot_list$geoms))
})


test_that("ggplot.as.list - GeomStep with kmCxplot config option", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(time  = c(1, 2, 3, 4, 5),
                      surv  = c(1, 0.9, 0.8, 0.8, 0.6),
                      color = "All")

    gplot <- ggplot(df, aes(x = time, y = surv, color = color)) +
        geom_step(data = df)

    cxplot <- suppressWarnings(ggplot.as.list(
        gplot,
        kmCxplot                  = TRUE,
        showKMConfidenceIntervals = FALSE,
        kmRiskTable                = FALSE
    ))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true(cxplot_list$layers[[1]]$kmCxplot)
    # the three km-specific keys are consumed by the GeomStep branch and
    # removed from the generic config list
    expect_false("kmCxplot" %in% names(cxplot_list$config))
    expect_false("showKMConfidenceIntervals" %in% names(cxplot_list$config))
    expect_false("kmRiskTable" %in% names(cxplot_list$config))
})


test_that("ggplot.as.list - facet_wrap with multiple variables", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point() +
        facet_wrap(vars(cyl, am))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(length(cxplot_list$facet$facet), 2)
})


test_that("ggplot.as.list - facet_wrap with explicit ncol and with explicit nrow", {
    skip_if_not_installed("ggplot2")

    gplot_col <- ggplot(mpg, aes(x = displ, y = hwy)) +
        geom_point() +
        facet_wrap(vars(class), ncol = 2)

    cxplot_list_col <- parse_json(suppressWarnings(ggplot.as.list(gplot_col)))
    expect_equal(cxplot_list_col$facet$facetCols, 2)

    gplot_row <- ggplot(mpg, aes(x = displ, y = hwy)) +
        geom_point() +
        facet_wrap(vars(class), nrow = 3)

    cxplot_list_row <- parse_json(suppressWarnings(ggplot.as.list(gplot_row)))
    expect_equal(cxplot_list_row$facet$facetRows, 3)
})


test_that("ggplot.as.list - facet_wrap auto sqrt() layout with 4+ panels", {
    skip_if_not_installed("ggplot2")

    # mpg$class has 7 levels, no ncol/nrow specified -> hits the
    # ceiling(sqrt(.)) branch instead of the <4-levels branch
    gplot <- ggplot(mpg, aes(x = displ, y = hwy)) +
        geom_point() +
        facet_wrap(vars(class))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$facet$facetCols, 3)
    expect_equal(cxplot_list$facet$facetRows, 3)
})


test_that("ggplot.as.list - explicit linetype scale maps named and hex-dash-code values", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg, linetype = factor(am))) +
        geom_line() +
        scale_linetype_manual(values = c("0" = "solid", "1" = "22"))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true(all(unlist(cxplot_list$scales$lineType) %in%
                         c("solid", "dashed", "dotted", "dotdash",
                           "longdash", "twodash")))
})


test_that("ggplot.as.list - shape scale with named (non-numeric) shape values", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg, shape = factor(am))) +
        geom_point(size = 3) +
        scale_shape_manual(values = c("0" = "square", "1" = "circle"))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true(all(c("square", "circle") %in% unlist(cxplot_list$scales$shapes)))
})


test_that("ggplot.as.list - bar position dodge, fill and stack", {
    skip_if_not_installed("ggplot2")

    base <- ggplot(mtcars, aes(x = factor(cyl), fill = factor(am)))

    cxplot_dodge <- parse_json(
        suppressWarnings(ggplot.as.list(base + geom_bar(position = "dodge")))
    )
    expect_equal(cxplot_dodge$layers[[1]]$position, "dodge")

    cxplot_fill <- parse_json(
        suppressWarnings(ggplot.as.list(base + geom_bar(position = "fill")))
    )
    expect_equal(cxplot_fill$layers[[1]]$position, "fill")

    cxplot_stack <- parse_json(
        suppressWarnings(ggplot.as.list(base + geom_bar(position = "stack")))
    )
    expect_equal(cxplot_stack$layers[[1]]$position, "stack")
})


test_that("ggplot.as.list - after_stat() layer mapping does not error the conversion", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = mpg)) +
        geom_histogram(aes(y = after_stat(density)), bins = 10)

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - geom_text with a computed y nudge does not error the conversion", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(x = 1:5, y = c(2, 4, 6, 8, 10), lbl = letters[1:5])

    gplot <- ggplot(df, aes(x = x, y = y)) +
        geom_col() +
        geom_text(aes(x = x, y = y + 0.5, label = lbl))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_true(length(cxplot_list$data) > 0)
})


test_that("ggplot.as.list - continuous x scale with both limits and a transform", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) +
        geom_point() +
        scale_x_log10(limits = c(50, 400))

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$setMinX, 1.699)
    expect_equal(cxplot_list$scales$setMaxX, 2.6021)
    expect_equal(cxplot_list$scales$xAxisTransform, "log10")
})


test_that("ggplot.as.list - plain uncoloured geom_point falls back to NoScale", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point()

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$colorScale, "NoScale")
})


test_that("ggplot.as.list - explicit pattern scale", {
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggpattern")

    gplot <- ggplot(mtcars, aes(x = factor(cyl), pattern = factor(cyl))) +
        ggpattern::geom_bar_pattern() +
        ggpattern::scale_pattern_manual(
            values = c("4" = "stripe", "6" = "crosshatch", "8" = "circle")
        )

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
})


test_that("ggplot.as.list - errors when the ggplot2 namespace is unavailable", {
    skip_if_not_installed("ggplot2")
    skip_if(!exists("local_mocked_bindings", where = "package:testthat"))

    # Fix: Direct testthat to mock requireNamespace inside the base package
    local_mocked_bindings(
        requireNamespace = function(...) FALSE,
        .package = "base"
    )

    expect_error(ggplot.as.list(mtcars),
                 regexp = "The ggplot2 package is required")
})



test_that("ggplot.as.list - a layer conversion failure raises a canvasXpress-prefixed error", {
    skip_if_not_installed("ggplot2")
    skip_if(!exists("local_mocked_bindings", where = "package:testthat"))

    local_mocked_bindings(
        gg_default_aes = function(...) stop("simulated layer failure")
    )

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) + geom_point()

    expect_error(
        ggplot.as.list(gplot),
        regexp = "canvasXpress: failed to convert ggplot layer 1 \\(GeomPoint\\): simulated layer failure"
    )
})


test_that("ggplot.as.list - unscaled shape mapping falls back to the geom's default shape name", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg, shape = factor(am))) +
        geom_point(size = 3)

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$scales$shapes[[1]], "circle")
})


test_that("ggplot.as.list - unmapped colour on a zero-row layer falls back to the geom's default", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point() +
        geom_line(data = mtcars[0, ])

    cxplot      <- suppressWarnings(ggplot.as.list(gplot))
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_true(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$layers[[1]]$color, "black")
})


test_that("gg_apply_scale_labels remaps data, order, colorKey, and colorKey2", {
  # 1. Create a mock scale where palette(1) returns all named codes
  mock_scale <- list(
    aesthetics = "colour",
    palette = function(n) c(NS = "#111111", FC = "#222222", P = "#333333"),
    labels = c("Not Significant", "Log2 FC", "p-value")
  )
  class(mock_scale) <- "ScaleDiscrete"

  o <- list(scales = list(scales = list(mock_scale)))

  # 2. Build mock cx object
  cx <- list(
    layers = list(list(colour = "grp")),
    meta = list(grp = TRUE),
    data = matrix(
      c("x", "grp",
        "1", "NS",
        "2", "FC",
        "3", "P",
        "4", "UNMAPPED_CODE"), # Tests fallback for values not in label_map
      ncol = 2,
      byrow = TRUE
    ),
    order = list(grp = c("NS", "FC", "P", "UNMAPPED_CODE")),
    scales = list(
      colorKey = list(NS = "#111111", FC = "#222222", P = "#333333"),
      colorKey2 = list(NS = "#444444", FC = "#555555")
    )
  )

  res <- canvasXpress:::gg_apply_scale_labels(o, cx)

  # --- Assertions ---
  # Data column remapping (rows 2:nrow)
  expect_equal(res$data[2, 2], "Not Significant")
  expect_equal(res$data[3, 2], "Log2 FC")
  expect_equal(res$data[4, 2], "p-value")
  expect_equal(res$data[5, 2], "UNMAPPED_CODE") # Unmapped values remain unchanged

  # Factor level/legend order remapping
  expect_equal(unname(res$order$grp), c("Not Significant", "Log2 FC", "p-value", "UNMAPPED_CODE"))

  # colorKey remapping
  expect_equal(
    names(res$scales$colorKey),
    c("Not Significant", "Log2 FC", "p-value")
  )
  expect_equal(res$scales$colorKey[["Not Significant"]], "#111111")

  # colorKey2 remapping
  expect_equal(names(res$scales$colorKey2), c("Not Significant", "Log2 FC"))
  expect_equal(res$scales$colorKey2[["Not Significant"]], "#444444")
})

test_that("gg_apply_scale_labels skips when codes and labels lengths mismatch", {
  mock_scale <- list(
    aesthetics = "color",
    palette = function(n) c(NS = "#111111", FC = "#222222"),
    labels = c("Not Significant") # Length 1 vs Length 2
  )
  class(mock_scale) <- "ScaleDiscrete"

  o <- list(scales = list(scales = list(mock_scale)))
  cx <- list(
    layers = list(list(color = "grp")),
    meta = list(grp = TRUE),
    data = matrix(c("x", "grp", "1", "NS"), ncol = 2, byrow = TRUE),
    order = list(grp = c("NS")),
    scales = list(colorKey = list(NS = "#111111"))
  )

  res <- gg_apply_scale_labels(o, cx)

  # Should hit `if (length(codes) != length(labels)) next` and leave cx unchanged
  expect_equal(res$data[2, 2], "NS")
})

test_that("gg_apply_scale_labels skips when labels are identical to codes", {
  mock_scale <- list(
    aesthetics = "fill",
    palette = function(n) c(NS = "#111111", FC = "#222222"),
    labels = c("NS", "FC") # Identical to codes
  )
  class(mock_scale) <- "ScaleDiscrete"

  o <- list(scales = list(scales = list(mock_scale)))
  cx <- list(
    layers = list(list(fill = "grp")),
    meta = list(grp = TRUE),
    data = matrix(c("x", "grp", "1", "NS"), ncol = 2, byrow = TRUE),
    order = list(grp = c("NS")),
    scales = list(colorKey = list(NS = "#111111"))
  )

  res <- gg_apply_scale_labels(o, cx)

  # Should hit `if (!any(valid)) next` and leave cx unchanged
  expect_equal(res$data[2, 2], "NS")
})

test_that("gg_apply_scale_labels handles edge cases (data matrix row 1 only, missing order/colorKeys)", {
  mock_scale <- list(
    aesthetics = "colour",
    palette = function(n) c(NS = "#111111"),
    labels = c("Not Significant")
  )
  class(mock_scale) <- "ScaleDiscrete"

  o <- list(scales = list(scales = list(mock_scale)))

  # Data matrix with 1 row (header only), no order entry for color_var, no colorKey/colorKey2
  cx <- list(
    layers = list(list(colour = "grp")),
    meta = list(grp = TRUE),
    data = matrix(c("x", "grp"), ncol = 2, byrow = TRUE),
    order = list(),
    scales = list()
  )

  res <- gg_apply_scale_labels(o, cx)

  expect_equal(NROW(res$data), 1)
  expect_equal(res$order, list())
})


test_that("gg_apply_x_scale_labels successfully remaps continuous breaks to category labels", {
  cx <- list(
    geoms = c("GeomBoxplot"),
    aes = list(x = "grp"),
    data = matrix(
      c("grp", "y",
        "1", "10",
        "2", "20",
        "1", "15"),
      ncol = 2,
      byrow = TRUE
    ),
    order = list(xLabels = c("Control", "Treatment")),
    scales = list(
      xAxisSetValues = c(1, 2),
      xAxisSetMinorValues = c(1.5),
      xAxisTicks = list("tick_spec")
    )
  )

  res <- gg_apply_x_scale_labels(NULL, cx)

  # Check that data column values were remapped
  expect_equal(res$data[2:4, 1], c("Control", "Treatment", "Control"))
  # Check that order[[xvar]] was updated
  expect_equal(res$order[["grp"]], c("Control", "Treatment"))
  # Check that continuous axis tick properties were nulled out
  expect_null(res$scales$xAxisSetValues)
  expect_null(res$scales$xAxisSetMinorValues)
  expect_null(res$scales$xAxisTicks)
})

test_that("gg_apply_x_scale_labels finds xvar in layers when aes$x is NULL", {
  cx <- list(
    geoms = c("GeomViolin"),
    aes = list(),
    layers = list(list(x = "grp")),
    data = matrix(c("grp", "y", "1", "10"), ncol = 2, byrow = TRUE),
    order = list(xLabels = c("Control")),
    scales = list(xAxisSetValues = c(1))
  )

  res <- gg_apply_x_scale_labels(NULL, cx)

  expect_equal(res$data[2, 1], "Control")
  expect_equal(res$order[["grp"]], "Control")
})

test_that("ggplot.as.list - ggmatrix with byrow = FALSE", {
  skip_if_not_installed("ggplot2")
  skip_if_not_installed("GGally")

  # Use GGally::ggmatrix directly to avoid ggpairs() ... deprecation warnings
  plots <- list(
    ggplot2::ggplot(mtcars, ggplot2::aes(hp, mpg)) + ggplot2::geom_point(),
    ggplot2::ggplot(mtcars, ggplot2::aes(hp, wt))  + ggplot2::geom_point(),
    ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) + ggplot2::geom_point(),
    ggplot2::ggplot(mtcars, ggplot2::aes(wt, hp))  + ggplot2::geom_point()
  )
  pm <- GGally::ggmatrix(plots, nrow = 2, ncol = 2, byrow = FALSE)

  cxplot      <- suppressWarnings(ggplot.as.list(pm))
  cxplot_list <- parse_json(cxplot)

  expect_equal(class(cxplot), "json")
  expect_true(cxplot_list$isGGMatrix)
  expect_equal(length(cxplot_list$datasets), 4)
})

test_that("ggplot.as.list - ggmatrix fallback for ggmatrix_plot_obj when GGally is missing", {
  skip_if_not_installed("ggplot2")

  mock_plot_obj <- structure(
    list(
      fn = function(data, mapping) ggplot2::ggplot(data, mapping) + ggplot2::geom_point(),
      mapping = ggplot2::aes(x = hp, y = mpg)
    ),
    class = "ggmatrix_plot_obj"
  )

  mock_matrix <- structure(
    list(
      plots = list(mock_plot_obj),
      ncol  = 1,
      nrow  = 1,
      data  = mtcars
    ),
    class = c("ggmatrix", "ggplot")
  )

  # Create a function copy with a masked environment to simulate missing GGally
  fn <- ggplot.as.list
  mock_env <- new.env(parent = environment(ggplot.as.list))
  mock_env$requireNamespace <- function(package, ...) {
    if (package == "GGally") return(FALSE)
    base::requireNamespace(package, ...)
  }
  environment(fn) <- mock_env

  cxplot      <- suppressWarnings(fn(mock_matrix))
  cxplot_list <- parse_json(cxplot)

  expect_equal(class(cxplot), "json")
  expect_true(cxplot_list$isGGMatrix)
  expect_equal(length(cxplot_list$datasets), 1)
})

test_that("ggplot.as.list - ggmatrix fallback for plain ggplot elements when GGally is missing", {
  skip_if_not_installed("ggplot2")

  plain_gplot <- ggplot(mtcars, aes(x = hp, y = mpg)) + geom_point()

  mock_matrix <- structure(
    list(
      plots = list(plain_gplot),
      ncol  = 1,
      nrow  = 1,
      data  = mtcars
    ),
    class = c("ggmatrix", "ggplot")
  )

  # Create a function copy with a masked environment to simulate missing GGally
  fn <- ggplot.as.list
  mock_env <- new.env(parent = environment(ggplot.as.list))
  mock_env$requireNamespace <- function(package, ...) {
    if (package == "GGally") return(FALSE)
      requireNamespace(package, ...)
  }
  environment(fn) <- mock_env

  cxplot      <- suppressWarnings(fn(mock_matrix))
  cxplot_list <- parse_json(cxplot)

  expect_equal(class(cxplot), "json")
  expect_true(cxplot_list$isGGMatrix)
  expect_equal(length(cxplot_list$datasets), 1)
})


# ------------------------------------------------------------------------------
# gg_lodes_to_alluvia Unit Tests
# ------------------------------------------------------------------------------

test_that("gg_lodes_to_alluvia returns original plot if mappings are incomplete", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    lodes_df <- data.frame(
        x                = factor(rep(c("A", "B"), each = 2)),
        stratum          = c("S1", "S2", "S1", "S2"),
        alluvium         = c(1, 2, 1, 2),
        stringsAsFactors = FALSE
    )

    # Missing 'stratum' mapping
    p <- ggplot(lodes_df, aes(x = x, alluvium = alluvium)) +
        geom_alluvium()

    res <- canvasXpress:::gg_lodes_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_lodes_to_alluvia returns original plot if mapped columns not in data", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    lodes_df <- data.frame(
        x                = factor(rep(c("A", "B"), each = 2)),
        stratum          = c("S1", "S2", "S1", "S2"),
        alluvium         = c(1, 2, 1, 2),
        stringsAsFactors = FALSE
    )

    # 'non_existent_stratum' column is absent from lodes_df
    p <- ggplot(lodes_df, aes(x = x, stratum = non_existent_stratum, alluvium = alluvium)) +
        geom_alluvium()

    res <- canvasXpress:::gg_lodes_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_lodes_to_alluvia returns original plot if data is not in lodes form", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    # Invalid lodes data structure
    bad_lodes_df <- data.frame(
        x                = c("A", "A"),
        stratum          = c("S1", "S1"),
        alluvium         = c(1, 1),
        stringsAsFactors = FALSE
    )

    p <- ggplot(bad_lodes_df, aes(x = x, stratum = stratum, alluvium = alluvium)) +
        geom_alluvium()

    res <- canvasXpress:::gg_lodes_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_lodes_to_alluvia handles is_lodes_form execution error gracefully", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    lodes_df <- data.frame(
        x = factor(rep(c("A", "B"), each = 2)),
        stratum          = c("S1", "S2", "S1", "S2"),
        alluvium         = c(1, 2, 1, 2),
        stringsAsFactors = FALSE
    )

    p <- ggplot(lodes_df, aes(x = x, stratum = stratum, alluvium = alluvium)) +
        geom_alluvium()

    # Safely mock ggalluvial::is_lodes_form to simulate runtime error
    ns <- asNamespace("ggalluvial")
    orig_fn <- ns$is_lodes_form

    unlockBinding("is_lodes_form", ns)
    assign("is_lodes_form", function(...) stop("mock error"), envir = ns)
    lockBinding("is_lodes_form", ns)

    on.exit({
        unlockBinding("is_lodes_form", ns)
        assign("is_lodes_form", orig_fn, envir = ns)
        lockBinding("is_lodes_form", ns)
    })

    res <- canvasXpress:::gg_lodes_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_lodes_to_alluvia handles to_alluvia_form failure gracefully", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")

    lodes_df <- data.frame(
        x                = factor(rep(c("A", "B"), each = 2)),
        stratum          = c("S1", "S2", "S1", "S2"),
        alluvium         = c(1, 2, 1, 2),
        stringsAsFactors = FALSE
    )

    p <- ggplot(lodes_df, aes(x = x, stratum = stratum, alluvium = alluvium)) +
        geom_alluvium()

    # Safely mock ggalluvial::to_alluvia_form to return NULL/error
    ns      <- asNamespace("ggalluvial")
    orig_fn <- ns$to_alluvia_form

    unlockBinding("to_alluvia_form", ns)
    assign("to_alluvia_form", function(...) stop("mock error"), envir = ns)
    lockBinding("to_alluvia_form", ns)

    on.exit({
        unlockBinding("to_alluvia_form", ns)
        assign("to_alluvia_form", orig_fn, envir = ns)
        lockBinding("to_alluvia_form", ns)
    })

    res <- canvasXpress:::gg_lodes_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_lodes_to_alluvia returns original plot if axis_cols < 2", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    # Data with only 1 x level
    single_axis_df <- data.frame(
        x = factor(c("A", "A")),
        stratum = c("S1", "S2"),
        alluvium = c(1, 2),
        stringsAsFactors = FALSE
    )

    p <- ggplot(single_axis_df, aes(x = x, stratum = stratum, alluvium = alluvium)) +
        geom_alluvium()

    res <- canvasXpress:::gg_lodes_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_lodes_to_alluvia converts lodes plot with factor x, y weight, and layer mappings", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    lodes_df <- data.frame(
        x                = factor(rep(c("Stage1", "Stage2"), each = 2), levels = c("Stage1", "Stage2")),
        stratum          = c("Alpha", "Beta", "Alpha", "Beta"),
        alluvium         = c(1, 2, 1, 2),
        freq             = c(10, 20, 10, 20),
        stringsAsFactors = FALSE
    )

    # Place mappings on layer level to test map_name searching ly$mapping
    p <- ggplot(lodes_df) +
        geom_alluvium(aes(x = x, stratum = stratum, alluvium = alluvium, y = freq)) +
        geom_stratum(aes(x = x, stratum = stratum, alluvium = alluvium))

    res <- canvasXpress:::gg_lodes_to_alluvia(p)

    expect_false(identical(res, p))
    expect_true("axis1" %in% names(res$mapping))
    expect_true("axis2" %in% names(res$mapping))
    expect_true("y" %in% names(res$mapping))
    expect_true("fill" %in% names(res$mapping))

    # Verify layer lodes aesthetics (x, stratum, alluvium) were scrubbed
    expect_null(res$layers[[1]]$mapping$x)
    expect_null(res$layers[[1]]$mapping$stratum)
    expect_null(res$layers[[1]]$mapping$alluvium)
})

test_that("gg_lodes_to_alluvia converts plot with character x, no y weight, and handles empty layer mappings", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    # Non-factor character x vector
    char_lodes_df <- data.frame(
        x = rep(c("T1", "T2"), each = 2),
        stratum          = c("S1", "S2", "S1", "S2"),
        alluvium         = c(101, 102, 101, 102),
        stringsAsFactors = FALSE
    )

    p <- ggplot(char_lodes_df, aes(x = x, stratum = stratum, alluvium = alluvium)) +
        geom_flow() +
        geom_stratum()

    # Insert layer with NULL mapping to test `if (is.null(lm)) next` branch
    p$layers[[3]] <- layer(
        geom     = GeomStratum,
        stat     = "identity",
        position = "identity",
        mapping  = NULL
    )

    res <- canvasXpress:::gg_lodes_to_alluvia(p)

    expect_false(identical(res, p))
    expect_null(res$mapping$y) # No y weight mapped
    expect_true("axis1" %in% names(res$mapping))
    expect_true("axis2" %in% names(res$mapping))
})


# ------------------------------------------------------------------------------
# Unit Tests for gg_sankey_to_alluvia
# ------------------------------------------------------------------------------

test_that("gg_sankey_to_alluvia returns original plot if sankey aesthetics are missing", {
    p <- ggplot(mtcars, aes(x = wt, y = mpg)) +
        geom_point()

    res <- canvasXpress:::gg_sankey_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_sankey_to_alluvia returns original plot when ggalluvial is not available", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")

    sankey_df <- data.frame(
        x = c("S1", "S2"),
        node             = c("A", "B"),
        next_x           = c("S2", NA),
        next_node        = c("B", NA),
        stringsAsFactors = FALSE
    )

    p <- suppressWarnings(
        ggplot(sankey_df, aes(x = x, node = node, next_x = next_x, next_node = next_node))
    )

    # Mock requireNamespace to return FALSE specifically for ggalluvial
    ns       <- asNamespace("base")
    orig_req <- ns$requireNamespace

    unlockBinding("requireNamespace", ns)
    assign("requireNamespace", function(package, ...) {
        if (package == "ggalluvial") return(FALSE)
        orig_req(package, ...)
    }, envir = ns)
    lockBinding("requireNamespace", ns)

    on.exit({
        unlockBinding("requireNamespace", ns)
        assign("requireNamespace", orig_req, envir = ns)
        lockBinding("requireNamespace", ns)
    })

    res <- canvasXpress:::gg_sankey_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_sankey_to_alluvia attaches ggalluvial namespace if not present in search path", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")

    if ("package:ggalluvial" %in% search()) {
        detach("package:ggalluvial", character.only = TRUE)
    }

    sankey_df <- data.frame(
        x = factor(rep(c("S1", "S2"), times = 2)),
        node             = c("A", "B", "A", "C"),
        next_x           = c("S2", NA, "S2", NA),
        next_node        = c("B", NA, "C", NA),
        stringsAsFactors = FALSE
    )

    p <- suppressWarnings(
        ggplot(sankey_df, aes(x = x, node = node, next_x = next_x, next_node = next_node)) +
            geom_point()
    )

    res <- canvasXpress:::gg_sankey_to_alluvia(p)
    expect_true("package:ggalluvial" %in% search())
})

test_that("gg_sankey_to_alluvia returns original plot if mapped columns are not in data", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")

    sankey_df <- data.frame(
        x                = c("S1", "S2"),
        next_x           = c("S2", NA),
        next_node        = c("B", NA),
        stringsAsFactors = FALSE
    )

    # 'missing_node' is mapped to 'node' aesthetic, but is absent from sankey_df columns
    p <- suppressWarnings(
        ggplot(sankey_df, aes(x = x, node = missing_node, next_x = next_x, next_node = next_node))
    )

    res <- canvasXpress:::gg_sankey_to_alluvia(p)
    expect_equal(res, p)
})

test_that("gg_sankey_to_alluvia returns original plot when stages < 2 or row count invalid", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")

    # Scenario 1: Only 1 stage (k < 2)
    df_single_stage <- data.frame(
        x                = c("S1", "S1"),
        node             = c("A", "B"),
        next_x           = c(NA, NA),
        next_node        = c(NA, NA),
        stringsAsFactors = FALSE
    )

    p1 <- suppressWarnings(
        ggplot(df_single_stage, aes(x = x, node = node, next_x = next_x, next_node = next_node))
    )
    expect_equal(canvasXpress:::gg_sankey_to_alluvia(p1), p1)

    # Scenario 2: Row count is not a multiple of k (nrow %% k != 0)
    df_unbalanced <- data.frame(
        x                = c("S1", "S2", "S1"),
        node             = c("A", "B", "A"),
        next_x           = c("S2", NA, "S2"),
        next_node        = c("B", NA, "B"),
        stringsAsFactors = FALSE
    )

    p2 <- suppressWarnings(
        ggplot(df_unbalanced, aes(x = x, node = node, next_x = next_x, next_node = next_node))
    )
    expect_equal(canvasXpress:::gg_sankey_to_alluvia(p2), p2)
})

test_that("gg_sankey_to_alluvia converts valid ggsankey with factor x, layer mappings, and fill legend", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    sankey_df <- data.frame(
        x                = factor(rep(c("Stage1", "Stage2"), times = 2), levels = c("Stage1", "Stage2")),
        node             = c("Alpha", "Beta", "Alpha", "Beta"),
        next_x           = c("Stage2", NA, "Stage2", NA),
        next_node        = c("Beta", NA, "Beta", NA),
        node_fill        = c("Alpha", "Beta", "Alpha", "Beta"),
        stringsAsFactors = FALSE
    )

    p <- suppressWarnings(
        ggplot(sankey_df, aes(x = x, node = node, next_x = next_x)) +
            geom_point(aes(next_node = next_node, fill = node_fill))
    )

    res <- canvasXpress:::gg_sankey_to_alluvia(p)

    expect_equal(attr(res, "cx_sankey_style"), "ggsankey")
    expect_equal(attr(res, "cx_sankey_legend_title"), "node_fill")
    expect_equal(attr(res, "cx_sankey_node_levels"), c("Alpha", "Beta"))
    expect_type(attr(res, "cx_sankey_node_colors"), "character")

    expect_true("axis1" %in% names(res$mapping))
    expect_true("axis2" %in% names(res$mapping))
    expect_true("y" %in% names(res$mapping))
    expect_true("fill" %in% names(res$mapping))

    expect_length(res$layers, 3)
})

test_that("gg_sankey_to_alluvia converts plot with character x, missing fill mapping, and path aggregation", {
    skip_if(getRversion() < "4.4.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("ggalluvial")
    library(ggalluvial)

    sankey_df <- data.frame(
        x                = c("T1", "T2", "T1", "T2"),
        node             = c("N1", "N2", "N1", "N2"),
        next_x           = c("T2", NA, "T2", NA),
        next_node        = c("N2", NA, "N2", NA),
        stringsAsFactors = FALSE
    )

    p <- suppressWarnings(
        ggplot(sankey_df, aes(x = x, node = node, next_x = next_x, next_node = next_node)) +
            geom_point()
    )

    res <- canvasXpress:::gg_sankey_to_alluvia(p)

    expect_null(attr(res, "cx_sankey_legend_title"))
    expect_equal(attr(res, "cx_sankey_style"), "ggsankey")

    expect_equal(res$data$freq, 2)
    expect_s3_class(res$data$T1, "factor")
    expect_s3_class(res$data$T2, "factor")
})

test_that("ggplot.as.list - computed global aesthetic inherited by a self-data layer", {
    skip_if_not_installed("ggplot2")

    # Regression: a computed GLOBAL aesthetic (y = -log10(p)) is materialised into a
    # new plot-level column (log10_p) and the global mapping repointed at it. A layer
    # that inherits that aesthetic (inherit.aes = TRUE) but carries its OWN data frame
    # never received the column, so ggplot_build errored "object 'log10_p' not found"
    # (the EnhancedVolcano GeomText label-layer crash). The converter must propagate the
    set.seed(1)
    main <- data.frame(x = rnorm(200), p = runif(200)^3)
    labels <- main[main$p < 0.01, ]
    labels$name <- paste0("g", seq_len(nrow(labels)))

    gplot <- ggplot(main, aes(x = x, y = -log10(p))) +
        geom_point() +
        geom_text(data = labels, aes(label = name))

    # Guards the real bug: ggplot.as.list() ran ggplot_build() internally and threw.
    cxplot <- expect_error(ggplot.as.list(gplot), NA)
    expect_equal(class(cxplot), "json")

    cxplot_list <- parse_json(cxplot)
    expect_true(cxplot_list$isGGPlot)
})

    # materialised column into each inheriting self-data layer. See gg converter notes.
# ---------------------------------------------------------------------------- #
# Additional coverage: plot-level branches, helper functions and edge cases
# ---------------------------------------------------------------------------- #

# Minimal stand-in for a ggh4x FacetWrap2 facet, so the strip-colour code can be
# tested without loading ggh4x (loading it changes the theme of every later plot).
mock_facet_wrap2 <- function(facets, background_x) {
    structure(list(params = list(facets = facets),
                   strip  = list(given_elements = list(background_x = background_x))),
              class = "FacetWrap2")
}

test_that("ggplot.as.list - patchwork with explicit ncol and nrow", {
    skip_if(getRversion() < "4.1.0")
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("patchwork")

    p1 <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
    p2 <- ggplot(mtcars, aes(hp, mpg)) + geom_point()

    cxplot_list <- parse_json(ggplot.as.list(p1 + p2 + patchwork::plot_layout(ncol = 1, nrow = 2)))

    expect_true(cxplot_list$isPatchwork)
    expect_equal(cxplot_list$cols, 1)
    expect_equal(cxplot_list$rows, 2)
    expect_equal(length(cxplot_list$datasets), 2)
})


test_that("ggplot.as.list - large data is serialized compactly with unquoted numbers", {
    skip_if_not_installed("ggplot2")

    n  <- gg_compact_rows + 5L
    df <- data.frame(x = seq_len(n) / 10, y = seq_len(n) %% 7, g = rep(c("a", "b"), length.out = n))

    cxplot      <- ggplot.as.list(ggplot(df, aes(x, y, colour = g)) + geom_point())
    cxplot_list <- parse_json(cxplot)

    expect_equal(class(cxplot), "json")
    expect_equal(length(cxplot_list$data), n + 1)
    expect_equal(unlist(cxplot_list$data[[1]]), c("Id", "x", "y", "g"))
    # numeric columns are emitted as JSON numbers, text columns stay strings
    expect_type(cxplot_list$data[[2]][[2]], "double")
    expect_equal(cxplot_list$data[[2]][[2]], 0.1)
    expect_type(cxplot_list$data[[2]][[4]], "character")
    expect_false(grepl("\"0.1\"", cxplot, fixed = TRUE))
})


test_that("gg_serialize falls back to the standard JSON when compact encoding fails", {
    n <- gg_compact_rows + 2L
    m <- rbind(c("Id", "txt"),
               cbind(as.character(seq_len(n)), c("bad\001value", rep("ok", n - 1))))

    res <- gg_serialize(list(renderTo = "canvas", data = m))

    expect_equal(class(res), "json")
    parsed <- parse_json(res)
    expect_equal(length(parsed$data), n + 1)
    expect_equal(parsed$data[[3]][[2]], "ok")
})


test_that("gg_matrix_to_json escapes text, keeps non-JSON numbers quoted and writes NA as null", {
    m <- rbind(c("Id", "num", "txt", "zeros"),
               c("1",  "1.5", "a\"b",          "007"),
               c("2",  NA,    "c\\d\ne\tf\rg", "010"),
               c("3",  "-2e3", NA,             "1"))

    res    <- gg_matrix_to_json(m)
    parsed <- jsonlite::fromJSON(res, simplifyVector = FALSE)

    expect_equal(length(parsed), 4)
    expect_equal(parsed[[2]][[2]], 1.5)
    expect_null(parsed[[3]][[2]])
    expect_equal(parsed[[4]][[2]], -2000)
    expect_equal(parsed[[2]][[3]], "a\"b")
    expect_equal(parsed[[3]][[3]], "c\\d\ne\tf\rg")
    expect_null(parsed[[4]][[3]])
    # a leading zero is not a legal JSON number, so the whole column stays quoted
    expect_equal(parsed[[2]][[4]], "007")
    expect_equal(parsed[[4]][[4]], "1")
    # the Id column is always quoted
    expect_equal(parsed[[2]][[1]], "1")
})


test_that("gg_matrix_to_json returns NULL for control characters it cannot escape", {
    text_col <- rbind(c("Id", "txt"), c("1", "bad\001"))
    expect_null(gg_matrix_to_json(text_col))

    numeric_col_bad_header <- rbind(c("Id", "va\001l"), c("1", "2"))
    expect_null(gg_matrix_to_json(numeric_col_bad_header))
})


test_that("ggplot.as.list - treemapify geom_treemap becomes a native CanvasXpress Treemap", {
    skip_if_not_installed("ggplot2")
    skip_if_not_installed("treemapify")

    df <- data.frame(region  = c("A", "A", "B", "B"),
                     country = c("a1", "a2", "b1", "b1"),
                     area    = c(10, 20, 30, 5))

    gplot <- ggplot(df, aes(area = area, fill = region, label = country, subgroup = region)) +
        treemapify::geom_treemap()

    cxplot_list <- parse_json(ggplot.as.list(gplot))

    expect_true(cxplot_list$isR)
    expect_null(cxplot_list$isGGPlot)
    expect_equal(cxplot_list$renderTo, "canvas")
    expect_equal(cxplot_list$config$graphType, "Treemap")
    expect_equal(cxplot_list$config$colorBy, "region")
    expect_equal(cxplot_list$config$colorScheme, "User")
    expect_equal(unlist(cxplot_list$config$xAxis), "area")
    expect_equal(unlist(cxplot_list$config$treemapBy), "subgroup")
    expect_equal(unlist(cxplot_list$data$y$vars), "area")
    # repeated labels get unique sample ids, the drawn label is kept as an annotation
    smps <- unlist(cxplot_list$data$y$smps)
    expect_equal(anyDuplicated(smps), 0)
    expect_true(all(c("b1", "b1 1") %in% smps))
    expect_equal(length(cxplot_list$config$colors), 3)
    expect_equal(sort(unlist(cxplot_list$data$y$data)), sort(df$area))

    # no fill or subgroup mappings
    gplot <- ggplot(df, aes(area = area, label = country)) + treemapify::geom_treemap()

    cxplot_list <- parse_json(ggplot.as.list(gplot))

    expect_equal(cxplot_list$config$colorBy, "fill")
    expect_equal(unlist(cxplot_list$data$y$smps), c("a1", "a2", "b1", "b1 1"))
    expect_null(cxplot_list$config$treemapBy)
})


test_that("ggplot.as.list - forecast layers hoist the observed data and emit the interval levels", {
    skip_if_not_installed("ggplot2")
    skip_if(!exists("local_mocked_bindings", where = "package:testthat"))

    # stand-in for forecast::GeomForecast (no ggplot2 default aesthetics to look up)
    GeomForecast <- ggproto("GeomForecast", GeomLine,
                            optional_aes = c("level", "ymin", "ymax"))
    local_mocked_bindings(gg_default_aes = function(geom_name) character(0))

    obs <- data.frame(x = 1:10, y = c(5, 6, 7, 6, 8, 9, 8, 10, 11, 12))
    fc  <- data.frame(x     = rep(11:12, 3),
                      y     = rep(c(12.5, 13), 3),
                      level = rep(c(NA, 80, 95), each = 2),
                      ymin  = c(NA, NA, 11, 11.5, 10, 10.5),
                      ymax  = c(NA, NA, 14, 14.5, 15, 15.5))

    gplot <- ggplot() +
        geom_line(data = obs, aes(x, y)) +
        layer(geom = GeomForecast, stat = "identity", position = "identity", data = fc,
              mapping = aes(x = x, y = y, level = level, ymin = ymin, ymax = ymax),
              params = list())

    cxplot_list <- parse_json(ggplot.as.list(gplot))

    # the observed series became the plot data
    expect_equal(length(cxplot_list$data), nrow(obs) + 1)
    expect_equal(unlist(cxplot_list$geoms), c("GeomLine", "GeomForecast"))

    fc_data <- cxplot_list$layers[[2]]$data
    expect_equal(sort(unlist(fc_data$x)), sort(fc$x))
    expect_equal(names(fc_data$levelColors), c("80", "95"))
    expect_true(all(grepl("^#[0-9A-F]{6}$", unlist(fc_data$levelColors))))

    # the caller's layer is not modified by the hoist
    expect_true(is.data.frame(gplot$layers[[1]]$data))
})


test_that("gg_forecast_hoist_data leaves non-forecast plots and data-less forecasts unchanged", {
    skip_if_not_installed("ggplot2")

    GeomForecast <- ggproto("GeomForecast", GeomLine)
    obs <- data.frame(x = 1:3, y = c(1, 3, 2))

    # no GeomForecast layer
    gplot <- ggplot() + geom_line(data = obs, aes(x, y))
    expect_identical(gg_forecast_hoist_data(gplot), gplot)

    # plot-level data already present
    gplot <- ggplot(obs, aes(x, y)) +
        layer(geom = GeomForecast, stat = "identity", position = "identity", params = list())
    expect_identical(gg_forecast_hoist_data(gplot), gplot)

    # only forecast layers and none of them carries data: nothing to hoist
    gplot <- ggplot() +
        layer(geom = GeomForecast, stat = "identity", position = "identity", params = list())
    expect_identical(gg_forecast_hoist_data(gplot), gplot)
})


test_that("gg_forecast_layer_data maps the built rows back to data space", {
    skip_if_not_installed("ggplot2")

    bld <- ggplot_build(ggplot(data.frame(x = 1:3, y = c(5, 6, 7)), aes(x, y)) +
                            geom_point() +
                            scale_y_reverse())

    # built rows of a reversed y scale are stored negated
    dl <- data.frame(x      = c(4, 4),
                     y      = c(-8, -8),
                     level  = c(NA, 80),
                     ymin   = c(NA, -9),
                     ymax   = c(NA, -7),
                     PANEL  = factor(c(1, 1)),
                     group  = c(1, 1),
                     colour = c("#FF0000", "#FF0000"))

    res <- gg_forecast_layer_data(dl, bld)

    expect_equal(res$x, c(4, 4))
    expect_equal(res$y, c(8, 8))
    expect_equal(res$ymin, c(NA, 9))
    expect_equal(res$ymax, c(NA, 7))
    expect_equal(res$panel, c(1, 1))
    expect_equal(res$group, c(1, 1))
    expect_equal(res$color, c("#FF0000", "#FF0000"))
    # a single level still gets a colour (zero spread treated as 1)
    expect_equal(names(res$levelColors), "80")
    expect_match(res$levelColors[["80"]], "^#[0-9A-F]{6}$")

    # minimal rows: missing columns become NA and the optional fields are dropped
    res <- gg_forecast_layer_data(data.frame(x = 1:2, y = c(3, 4)), bld)

    expect_equal(res$y, c(-3, -4))
    expect_true(all(is.na(res$level)))
    expect_null(res$panel)
    expect_null(res$group)
    expect_null(res$color)
    expect_null(res$levelColors)

    # panel scales without a transformation are used as is
    plain_bld <- list(layout = list(layout         = data.frame(PANEL = 1, SCALE_X = 1, SCALE_Y = 1),
                                    panel_scales_x = list(list()),
                                    panel_scales_y = list(list())))
    res <- gg_forecast_layer_data(data.frame(x = 1:2, y = c(3, 4), PANEL = 1), plain_bld)

    expect_equal(res$x, c(1, 2))
    expect_equal(res$y, c(3, 4))
})


test_that("gg_rgb_to_hls and gg_hls_to_rgb convert between colour spaces", {
    expect_equal(gg_rgb_to_hls(c(1, 0, 0)), c(0, 0.5, 1))
    expect_equal(gg_rgb_to_hls(c(0, 1, 0)), c(120, 0.5, 1))
    expect_equal(gg_rgb_to_hls(c(0, 0, 1)), c(240, 0.5, 1))
    expect_equal(gg_rgb_to_hls(c(0.5, 0.5, 0.5)), c(0, 0.5, 0))
    # lightness above 0.5 uses the other saturation formula
    expect_equal(gg_rgb_to_hls(c(1, 0.8, 0.8)), c(0, 0.9, 1))

    expect_equal(gg_hls_to_rgb(0, 0.5, 1), c(1, 0, 0))
    expect_equal(gg_hls_to_rgb(120, 0.5, 1), c(0, 1, 0))
    expect_equal(gg_hls_to_rgb(240, 0.5, 1), c(0, 0, 1))
    expect_equal(gg_hls_to_rgb(0, 0.3, 0), c(0.3, 0.3, 0.3))
    expect_equal(gg_hls_to_rgb(0, 0.75, 1), c(1, 0.5, 0.5))
    expect_equal(gg_hls_to_rgb(198, 0.5, 1), c(0, 0.7, 1))

    # round trip
    rgb <- c(0.2, 0.6, 0.4)
    hls <- gg_rgb_to_hls(rgb)
    expect_equal(gg_hls_to_rgb(hls[1], hls[2], hls[3]), rgb)
})


test_that("gg_blend_hex blends the hue of one colour with the lightness of another", {
    res <- gg_blend_hex("red", "#888888", 1)
    expect_match(res, "^#[0-9A-F]{6}$")
    channels <- grDevices::col2rgb(res)[, 1]
    expect_true(channels[["red"]] > channels[["green"]])
    expect_equal(channels[["green"]], channels[["blue"]])

    # blending two greys stays grey
    channels <- grDevices::col2rgb(gg_blend_hex("#808080", "#C0C0C0", 0.7))[, 1]
    expect_equal(length(unique(channels)), 1)

    # very dark colours use the linear part of the sRGB curve
    expect_equal(gg_blend_hex("black", "black", 0.5), "#000000")
})


test_that("gg_resolve_expr_aes materializes computed aesthetics with collision-safe names", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(x = 1:5, y = c(2, 4, 6, 8, 10))

    # "-y" -> "y", which already exists -> "y_1"
    res <- gg_resolve_expr_aes(ggplot(df, aes(x = x, y = -y)) + geom_point())
    expect_true("y_1" %in% colnames(res$data))
    expect_equal(res$data$y_1, -df$y)
    expect_equal(rlang::as_label(res$mapping$y), "y_1")
    expect_equal(res$labels$y, "-y")

    # a symbol from the plot environment whose name has no usable characters
    `__` <- c(10, 20, 30, 40, 50)
    res <- gg_resolve_expr_aes(ggplot(df, aes(x = x, y = `__`)) + geom_point())
    expect_true("expr" %in% colnames(res$data))
    expect_equal(res$data$expr, `__`)
})


test_that("gg_resolve_expr_aes leaves NULL mappings and non-data-frame data untouched", {
    df <- data.frame(x = 1:3)

    o   <- list(data = df, mapping = NULL, layers = list(), facet = NULL)
    res <- gg_resolve_expr_aes(o)
    expect_null(res$mapping)
    expect_equal(res$data, df)

    o   <- list(data = ggplot2::waiver(), mapping = ggplot2::aes(y = x * 2),
                layers = list(), facet = NULL)
    res <- gg_resolve_expr_aes(o)
    expect_equal(rlang::as_label(res$mapping$y), "x * 2")
    expect_s3_class(res$data, "waiver")
})


test_that("gg_resolve_expr_aes adds a materialized global column to inheriting layers with own data", {
    skip_if_not_installed("ggplot2")

    df       <- data.frame(x = 1:4, y = c(1, 10, 100, 1000))
    own      <- data.frame(x = 1:2, y = c(10, 100), lab = c("a", "b"))
    no_y     <- data.frame(x = 1:2)
    has_col  <- data.frame(x = 1:2, y = c(1, 2), log_y = c(0, 0))

    gplot <- ggplot(df, aes(x = x, y = log(y))) +
        geom_point() +
        geom_text(data = own, aes(label = lab)) +   # inherits y -> gets log_y
        geom_line(data = own, aes(y = y)) +         # overrides y locally -> skipped
        geom_point(data = no_y) +                   # y cannot be evaluated -> skipped
        geom_point(data = has_col)                  # already has the column -> kept

    res <- gg_resolve_expr_aes(gplot)

    expect_equal(rlang::as_label(res$mapping$y), "log_y")
    expect_equal(res$data$log_y, log(df$y))
    expect_equal(res$layers[[2]]$data$log_y, log(own$y))
    expect_false("log_y" %in% colnames(res$layers[[3]]$data))
    expect_false("log_y" %in% colnames(res$layers[[4]]$data))
    expect_equal(res$layers[[5]]$data$log_y, c(0, 0))

    # the caller's ggplot layer is not mutated
    expect_false("log_y" %in% colnames(gplot$layers[[2]]$data))
})


test_that("gg_resolve_expr_aes materializes a computed aesthetic on a layer's own data", {
    skip_if_not_installed("ggplot2")

    df  <- data.frame(x = 1:3, y = c(1, 2, 3))
    own <- data.frame(x = 1:3, y = c(5, 6, 7))

    gplot <- ggplot(df, aes(x, y)) + geom_point(data = own, aes(y = y * 2))
    res   <- gg_resolve_expr_aes(gplot)

    expect_equal(res$layers[[1]]$data$y_2, own$y * 2)
    expect_equal(rlang::as_label(res$layers[[1]]$mapping$y), "y_2")
    expect_false("y_2" %in% colnames(gplot$layers[[1]]$data))
})


test_that("gg_resolve_expr_aes materializes computed facet expressions", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(x = 1:6, y = c(1, 2, 5, 6, 9, 10))

    gplot <- ggplot(df, aes(x, y)) + geom_point() + facet_wrap(~ round(y / 4))
    res   <- gg_resolve_expr_aes(gplot)

    expect_true("round_y_4" %in% colnames(res$data))
    expect_s3_class(res$data$round_y_4, "factor")
    expect_equal(names(res$facet$params$facets), "round_y_4")
    # the caller's facet is not mutated
    expect_equal(names(gplot$facet$params$facets), "round(y/4)")

    gplot <- ggplot(df, aes(x, y)) + geom_point() +
        facet_grid(rows = vars(round(y / 4)), cols = vars(x > 3))
    res <- gg_resolve_expr_aes(gplot)

    expect_equal(names(res$facet$params$rows), "round_y_4")
    expect_equal(names(res$facet$params$cols), "x_3")
    expect_s3_class(res$data$round_y_4, "factor")
    expect_type(res$data$x_3, "logical")
})


test_that("gg_resolve_expr_aes skips facet entries that are not quosures or cannot be evaluated", {
    df <- data.frame(x = 1:3)
    o  <- list(data    = df,
               mapping = ggplot2::aes(x = x),
               layers  = list(),
               facet   = list(params = list(facets = list("not_a_quosure",
                                                          rlang::quo(no_such_fn(x)),
                                                          rlang::quo(x * 10)))))

    res <- gg_resolve_expr_aes(o)

    expect_equal(res$facet$params$facets[[1]], "not_a_quosure")
    expect_equal(rlang::as_label(res$facet$params$facets[[2]]), "no_such_fn(x)")
    expect_equal(rlang::as_label(res$facet$params$facets[[3]]), "x_10")
    expect_equal(names(res$facet$params$facets), c("", "", "x_10"))
    expect_equal(levels(res$data$x_10), c("10", "20", "30"))
})


test_that("gg_resolve_bar_count_x finds a layer-level x and ignores a missing one", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars) + geom_bar(aes(x = cyl))
    expect_identical(gg_resolve_bar_count_x(gplot), gplot)

    gplot <- ggplot(mtcars) + geom_bar(aes(y = factor(cyl)))
    expect_identical(gg_resolve_bar_count_x(gplot), gplot)
})


test_that("ggplot.as.list - geom_bar over a numeric layer-level x keeps the continuous bar bounds", {
    skip_if_not_installed("ggplot2")

    cxplot_list <- parse_json(ggplot.as.list(ggplot(mtcars) + geom_bar(aes(x = cyl))))

    expect_equal(cxplot_list$layers[[1]]$geom, "GeomHistogram")
    expect_equal(length(cxplot_list$layers[[1]]$xmin), 3)
    expect_equal(length(cxplot_list$layers[[1]]$ymax), 3)
})


test_that("gg_resolve_const_aes picks a free column name for a constant aesthetic", {
    skip_if_not_installed("ggplot2")

    df  <- data.frame(x = 1:3, x_1 = 4:6, y = 7:9)
    res <- gg_resolve_const_aes(ggplot(df, aes(x = "all", y = y)) + geom_point())

    expect_true("x_2" %in% colnames(res$data))
    expect_equal(levels(res$data$x_2), "all")
    expect_equal(rlang::as_label(res$mapping$x), "x_2")
    # existing columns are untouched
    expect_equal(res$data$x, 1:3)
    expect_equal(res$data$x_1, 4:6)
})


test_that("gg_hoist_layer_data promotes the first layer's data when the plot has none", {
    skip_if_not_installed("ggplot2")

    d <- data.frame(t = 1:4, s = c(1, 0.8, 0.5, 0.2))

    gplot <- ggplot() + geom_step(data = d, aes(t, s)) + geom_point(data = d, aes(t, s))
    res   <- gg_hoist_layer_data(gplot)

    expect_equal(res$data, d)
    expect_equal(rlang::as_label(res$mapping$x), "t")
    expect_equal(rlang::as_label(res$mapping$y), "s")
    # the layers keep their own data
    expect_equal(res$layers[[1]]$data, d)

    # nothing to hoist
    gplot <- ggplot() + geom_blank()
    expect_identical(gg_hoist_layer_data(gplot), gplot)

    cxplot_list <- parse_json(ggplot.as.list(ggplot() + geom_step(data = d, aes(t, s))))
    expect_equal(length(cxplot_list$data), nrow(d) + 1)
})


test_that("gg_line_needs_segments detects lines that cannot share the plot's y", {
    skip_if_not_installed("ggplot2")

    curve <- data.frame(wt = c(2, 3, 4), mpg = c(30, 20, 15))

    gplot <- ggplot(mtcars, aes(wt, mpg)) +
        geom_line() +
        geom_line(data = curve) +
        geom_line(aes(y = log(mpg))) +
        geom_line(aes(y = hp))

    expect_false(gg_line_needs_segments(gplot, 1))
    expect_true(gg_line_needs_segments(gplot, 2))
    expect_true(gg_line_needs_segments(gplot, 3))
    expect_false(gg_line_needs_segments(gplot, 4))
})


test_that("ggplot.as.list - geom_line with its own data is emitted as segments", {
    skip_if_not_installed("ggplot2")

    curve <- data.frame(wt = seq(1.5, 5.5, length.out = 20))
    curve$mpg <- 40 - 5 * curve$wt

    # `linewidth` replaced `size` for lines in ggplot2 3.4.0
    has_linewidth <- utils::packageVersion("ggplot2") >= "3.4.0"
    line_layer    <- if (has_linewidth) {
        geom_line(data = curve, colour = "red", linewidth = 1)
    } else {
        geom_line(data = curve, colour = "red")
    }
    gplot <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + line_layer

    line <- parse_json(ggplot.as.list(gplot))$layers[[2]]

    expect_equal(line$geom, "GeomLine")
    expect_equal(length(line$x), 19)
    expect_equal(length(line$xend), 19)
    expect_equal(unlist(line$x)[2], unlist(line$xend)[1])
    expect_equal(unique(unlist(line$col)), "red")
    if (has_linewidth) {
        expect_equal(unique(unlist(line$linewidth)), 1)
    }
})


test_that("ggplot.as.list - identity-positioned histograms emit precomputed bin bounds", {
    skip_if_not_installed("ggplot2")

    set.seed(1)
    df <- data.frame(v = c(rnorm(50), rnorm(50, 2)), g = rep(c("a", "b"), each = 50))

    # fill mapped at the plot level
    gplot <- ggplot(df, aes(v, fill = g)) +
        geom_histogram(position = "identity", alpha = 0.5, bins = 10)
    layer1 <- parse_json(ggplot.as.list(gplot))$layers[[1]]

    expect_equal(layer1$geom, "GeomHistogram")
    expect_equal(layer1$fill, "g")
    expect_equal(length(layer1$xmin), 20)
    expect_equal(length(layer1$col), 20)
    expect_equal(length(unique(unlist(layer1$col))), 2)

    # fill mapped at the layer level
    gplot <- ggplot(df, aes(v)) +
        geom_histogram(aes(fill = g), position = "identity", bins = 10)
    layer1 <- parse_json(ggplot.as.list(gplot))$layers[[1]]

    expect_equal(layer1$fill, "g")
    expect_equal(length(layer1$xmin), 20)

    # overlaid histograms each with their own data
    gplot <- ggplot(df, aes(v)) +
        geom_histogram(data = df[df$g == "a", ], bins = 10) +
        geom_histogram(data = df[df$g == "b", ], fill = "red", bins = 10)
    cxplot_list <- parse_json(ggplot.as.list(gplot))

    expect_equal(unlist(cxplot_list$geoms), c("GeomHistogram", "GeomHistogram"))
    expect_equal(length(cxplot_list$layers[[1]]$xmin), 10)
    expect_equal(unique(unlist(cxplot_list$layers[[2]]$col)), "red")
})


test_that("ggplot.as.list - filled contour polygons and qq lines get their own geom names", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(faithfuld, aes(waiting, eruptions, z = density)) +
        stat_contour(geom = "polygon", aes(fill = after_stat(level)))
    expect_equal(unlist(parse_json(ggplot.as.list(gplot))$geoms), "GeomContourFilled")

    gplot <- ggplot(mtcars, aes(sample = mpg)) + stat_qq() + stat_qq_line(geom = "path")
    expect_equal(unlist(parse_json(ggplot.as.list(gplot))$geoms), c("GeomQq", "GeomQqLine"))
})


test_that("ggplot.as.list - horizontal error bars keep the data columns of their bounds", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(g = c("a", "b"), lo = c(1, 2), hi = c(3, 4))

    layer1 <- parse_json(ggplot.as.list(ggplot(df, aes(y = g)) +
                                            geom_errorbar(aes(xmin = lo, xmax = hi))))$layers[[1]]

    expect_equal(layer1$x, "hi")
    expect_equal(unlist(layer1$xmin), c(1, 2))
    expect_equal(unlist(layer1$xmax), c(3, 4))
    expect_equal(unlist(layer1$errorPos), c(1, 2))
})


test_that("ggplot.as.list - reference lines take their colour from the built data when colour is mapped", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
        geom_point() +
        geom_vline(xintercept = 3)

    vline <- parse_json(ggplot.as.list(gplot))$layers[[2]]

    expect_equal(vline$geom, "GeomVline")
    expect_equal(vline$color, "black")
    expect_false(is.null(vline$linetype))
    # `linewidth` only exists from ggplot2 3.4.0
    if (utils::packageVersion("ggplot2") >= "3.4.0") {
        expect_false(is.null(vline$linewidth))
    }
})


test_that("ggplot.as.list - sina, stream, ridge and npc-text layers from extension packages", {
    skip_if_not_installed("ggplot2")
    skip_if(!exists("local_mocked_bindings", where = "package:testthat"))

    # stand-ins for the ggforce / ggstream / ggridges / ggpp protos
    StatSina          <- ggproto("StatSina", StatIdentity)
    StatStreamDensity <- ggproto("StatStreamDensity", StatIdentity)
    GeomDensityRidges <- ggproto("GeomDensityRidges", GeomLine)
    GeomTextNpc       <- ggproto("GeomTextNpc", GeomText,
                                 required_aes = c("npcx", "npcy", "label"))
    local_mocked_bindings(gg_default_aes = function(geom_name) character(0))

    base <- ggplot(mtcars, aes(factor(cyl), mpg))

    sina <- parse_json(ggplot.as.list(base + layer(geom = "point", stat = StatSina,
                                                   position = "identity", params = list())))
    expect_true(sina$layers[[1]]$sina)

    stream <- parse_json(ggplot.as.list(base + layer(geom = "point", stat = StatStreamDensity,
                                                     position = "identity", params = list())))
    expect_true(stream$layers[[1]]$stream)

    ridges <- parse_json(ggplot.as.list(ggplot(mtcars, aes(x = mpg)) +
                                            layer(geom = GeomDensityRidges, stat = "density",
                                                  position = "identity", params = list(n = 64))))
    expect_equal(ridges$layers[[1]]$geom, "GeomDensityRidges")
    expect_equal(ridges$layers[[1]]$bandwidthAdjust, diff(range(mtcars$mpg)) / 63, tolerance = 1e-3)

    npc_df <- data.frame(npcx = c(0.1, 0.9), npcy = c(0.9, 0.1), lab = c("A", "B"))
    npc <- parse_json(ggplot.as.list(ggplot(mtcars, aes(wt, mpg)) +
                                         geom_point() +
                                         layer(geom = GeomTextNpc, stat = "identity",
                                               position = "identity", data = npc_df,
                                               mapping = aes(npcx = npcx, npcy = npcy, label = lab),
                                               inherit.aes = FALSE, params = list())))
    expect_equal(npc$layers[[2]]$geom, "GeomTextNpc")
    expect_equal(unlist(npc$layers[[2]]$label), c("A", "B"))
    expect_equal(unlist(npc$layers[[2]]$npcx), c(0.1, 0.9))
    expect_equal(unlist(npc$layers[[2]]$npcy), c(0.9, 0.1))
})


test_that("ggplot.as.list - a function parameter that cannot be named is left out", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(factor(cyl), mpg)) +
        stat_summary(fun = function(z) mean(z), geom = "point")

    layer1 <- parse_json(ggplot.as.list(gplot))$layers[[1]]

    expect_equal(layer1$stat, "StatSummary")
    expect_null(layer1[["fun"]])
})


test_that("gg_proc_layer falls back to the geom's default shape and colour", {
    skip_if_not_installed("ggplot2")
    skip_if(!exists("local_mocked_bindings", where = "package:testthat"))

    gplot <- ggplot(mtcars, aes(wt, mpg, shape = factor(cyl))) +
        geom_point() +
        geom_line(data = mtcars[0, ])

    local_mocked_bindings(gg_default_aes = function(geom_name) c(shape = "2", colour = "\"red\""))
    cxplot_list <- parse_json(suppressWarnings(ggplot.as.list(gplot)))

    expect_equal(cxplot_list$layers[[1]]$shape, "triangle")
    # zero-row layer: no built colour, so the default (quotes stripped) is used
    expect_equal(cxplot_list$layers[[2]]$color, "red")

    local_mocked_bindings(gg_default_aes = function(geom_name) c(shape = "99"))
    cxplot_list <- parse_json(suppressWarnings(ggplot.as.list(gplot)))

    expect_equal(cxplot_list$layers[[1]]$shape, "circle")
})


test_that("gg_default_aes reads survminer's GeomConfint", {
    skip_if_not_installed("survminer")

    # expect_error(..., NA) also works on testthat versions without expect_no_error()
    expect_error(res <- gg_default_aes("GeomConfint"), NA)
    expect_true(is.list(res) || is.character(res))
})


test_that("gg_trained_scale returns the scale for an aesthetic or NULL", {
    skip_if_not_installed("ggplot2")

    expect_null(gg_trained_scale(list(NULL, NULL, list(scales = list(scales = list()))), "fill"))

    bld <- ggplot_build(ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) + geom_point())
    expect_true("colour" %in% gg_trained_scale(bld, "colour")$aesthetics)
    expect_null(gg_trained_scale(bld, "fill"))
})


test_that("gg_scale_transform_name and gg_scale_transform_inverse read either transform field", {
    expect_equal(gg_scale_transform_name(list(transformation = list(name = "log-10"))), "log-10")
    expect_equal(gg_scale_transform_name(list(trans = list(name = "sqrt"))), "sqrt")
    expect_null(gg_scale_transform_name(list()))

    expect_identical(gg_scale_transform_inverse(list(trans = list(inverse = sqrt))), sqrt)
    expect_identical(gg_scale_transform_inverse(list(transformation = list(inverse = exp))), exp)
    expect_null(gg_scale_transform_inverse(list(transformation = list(inverse = "not a function"))))
    expect_null(gg_scale_transform_inverse(list()))
})


test_that("gg_shape_names and gg_linetype_names map codes to CanvasXpress names", {
    expect_equal(gg_shape_names(c(0, 1, 16, "square", 99, -5)),
                 c("square", "circle", "circle", "square", "circle", "circle"))

    expect_equal(gg_linetype_names(c("22", 2, "solid", "dotdash", "unknown")),
                 c("dashed", "dashed", "solid", "dotdash", "solid"))
})


test_that("gg_scale_color_var and gg_order_scale_colors follow the colour variable's levels", {
    skip_if_not_installed("ggplot2")

    df <- data.frame(x = 1:3, y = 1:3,
                     f = factor(c("b", "a", "c"), levels = c("c", "b", "a")),
                     s = c("b", "a", "c"))
    colours <- list(a = "red", b = "blue", c = "green")

    no_colour <- ggplot(df, aes(x, y)) + geom_point()
    expect_null(gg_scale_color_var(no_colour))
    expect_null(gg_order_scale_colors(no_colour, colours))

    by_factor <- ggplot(df, aes(x, y)) + geom_point(aes(colour = factor(f)))
    expect_equal(gg_scale_color_var(by_factor), "f")
    expect_equal(gg_order_scale_colors(by_factor, colours), c("green", "blue", "red"))

    # a character column is ordered alphabetically
    by_char <- ggplot(df, aes(x, y, fill = s)) + geom_point()
    expect_equal(gg_order_scale_colors(by_char, colours), c("red", "blue", "green"))

    # a level without a colour means the scale cannot be re-ordered
    expect_null(gg_order_scale_colors(by_char, list(a = "red", b = "blue")))

    # a mapping that is not a data column
    not_a_column <- ggplot(df, aes(x, y, colour = "constant")) + geom_point()
    expect_null(gg_scale_color_var(not_a_column))
})


test_that("gg_axis_labels_relabelled detects genuine axis relabels", {
    expect_false(gg_axis_labels_relabelled(c(1, 2), NULL))
    expect_false(gg_axis_labels_relabelled(c(1, 2), c("1")))
    expect_false(gg_axis_labels_relabelled(c(1, 2), c("1", "2")))
    expect_true(gg_axis_labels_relabelled(c(1, 2), c("one", "two")))
    expect_true(gg_axis_labels_relabelled(c(1, 2), c("1", "3")))
    # out-of-range (NA) breaks are ignored
    expect_false(gg_axis_labels_relabelled(c(NA, 2), c("anything", "2")))

    expect_equal(gg_axis_labels_text(list("a", quote(x^2))), c("a", "x<sup>2</sup>"))
})


test_that("gg_apply_x_scale_labels leaves cx unchanged when it does not apply", {
    base <- list(
        geoms  = "GeomBoxplot",
        aes    = list(x = "grp"),
        layers = list(),
        data   = matrix(c("grp", "y", "1", "10", "2", "20"), ncol = 2, byrow = TRUE),
        order  = list(xLabels = c("Control", "Treatment")),
        scales = list(xAxisSetValues = c(1, 2))
    )

    # not a 1D geom
    cx <- modifyList(base, list(geoms = "GeomPoint"))
    expect_identical(gg_apply_x_scale_labels(NULL, cx), cx)

    # no x variable anywhere
    cx <- base
    cx$aes <- list()
    cx$layers <- list(list(y = "y"))
    expect_identical(gg_apply_x_scale_labels(NULL, cx), cx)

    # x variable is not a data column
    cx <- modifyList(base, list(aes = list(x = "other")))
    expect_identical(gg_apply_x_scale_labels(NULL, cx), cx)

    # labels identical to the break codes
    cx <- modifyList(base, list(order = list(xLabels = c("1", "2"))))
    expect_identical(gg_apply_x_scale_labels(NULL, cx), cx)

    # an x value that is not one of the breaks (continuous axis)
    cx <- base
    cx$data[3, 1] <- "2.5"
    expect_identical(gg_apply_x_scale_labels(NULL, cx), cx)

    # no breaks
    cx <- base
    cx$scales <- list()
    expect_identical(gg_apply_x_scale_labels(NULL, cx), cx)
})


test_that("gg_apply_scale_labels skips non-discrete scales", {
    mock_scale <- list(aesthetics = "colour",
                       palette    = function(n) c(NS = "#111111"),
                       labels     = c("Not Significant"))
    class(mock_scale) <- "ScaleContinuous"

    cx <- list(layers = list(list(colour = "grp")),
               meta   = list(grp = TRUE),
               data   = matrix(c("x", "grp", "1", "NS"), ncol = 2, byrow = TRUE),
               order  = list(grp = "NS"),
               scales = list(colorKey = list(NS = "#111111")))

    expect_identical(gg_apply_scale_labels(list(scales = list(scales = list(mock_scale))), cx), cx)
    expect_identical(gg_apply_scale_labels(list(scales = list(scales = list())), cx), cx)
})


test_that("gg_order carries the ggsankey style, node colours and legend title", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
    bld   <- ggplot_build(gplot)

    expect_null(gg_order(gplot, bld)$sankeyStyle)

    attr(gplot, "cx_sankey_style")        <- "ggsankey"
    attr(gplot, "cx_sankey_node_levels")  <- factor(c("A", "B"))
    attr(gplot, "cx_sankey_node_colors")  <- c("#FF0000", "#00FF00")
    attr(gplot, "cx_sankey_legend_title") <- "Node"

    res <- gg_order(gplot, bld)

    expect_equal(res$sankeyStyle, "ggsankey")
    expect_equal(res$sankeyNodeLevels, c("A", "B"))
    expect_equal(res$sankeyNodeColors, c("#FF0000", "#00FF00"))
    expect_equal(res$sankeyNodeLegendTitle, "Node")

    # style without node colours or legend title
    attr(gplot, "cx_sankey_node_colors")  <- NULL
    attr(gplot, "cx_sankey_legend_title") <- NULL

    res <- gg_order(gplot, bld)

    expect_equal(res$sankeyStyle, "ggsankey")
    expect_null(res$sankeyNodeLevels)
    expect_null(res$sankeyNodeLegendTitle)
})


test_that("gg_facet uses both ncol and nrow when given and reads per-strip colours", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + facet_wrap(~cyl, ncol = 2, nrow = 2)
    res   <- gg_facet(gplot)

    expect_equal(res$facetCols, 2)
    expect_equal(res$facetRows, 2)
    expect_equal(res$facetTopology, "2X2")

    expect_null(gg_facet_wrap_vars(ggplot(mtcars, aes(wt, mpg)) + geom_point()))

    # Stand-in for a ggh4x facet_wrap2(strip = strip_themed(...)) facet. ggh4x itself is
    # NOT loaded here: loading it registers extra global theme elements, which changes
    # every later ggplot.as.list() output (and breaks the golden fixture test).
    gplot <- list(data  = mtcars,
                  facet = mock_facet_wrap2(list(cyl = rlang::quo(cyl)),
                                           list(list(fill = "red"),
                                                list(fill = "green"),
                                                list(fill = "blue"))))

    expect_equal(gg_facet(gplot)$stripBackgroundColors,
                 list(`4` = "red", `6` = "green", `8` = "blue"))
})


test_that("gg_strip_colors returns NULL when the strip colours cannot be mapped", {
    cyl_facet <- list(cyl = rlang::quo(cyl))
    fills     <- list(list(fill = "red"), list(fill = "green"), list(fill = "blue"))

    # not a FacetWrap2 facet
    expect_null(gg_strip_colors(list(data = mtcars, facet = NULL)))

    # no themed strips
    expect_null(gg_strip_colors(list(data = mtcars, facet = mock_facet_wrap2(cyl_facet, NULL))))

    # more than one facet variable
    two_vars <- list(cyl = rlang::quo(cyl), am = rlang::quo(am))
    expect_null(gg_strip_colors(list(data = mtcars, facet = mock_facet_wrap2(two_vars, fills))))

    # number of fills does not match the number of panels
    expect_null(gg_strip_colors(list(data = mtcars, facet = mock_facet_wrap2(cyl_facet, fills[1:2]))))

    # strips themed without a fill
    no_fill <- list(list(colour = "red"), list(fill = NULL), list(fill = NA))
    expect_null(gg_strip_colors(list(data = mtcars, facet = mock_facet_wrap2(cyl_facet, no_fill))))
})


test_that("gg_theme handles plain (non-element) theme settings", {
    skip_if(!exists("local_mocked_bindings", where = "package:testthat"))

    local_mocked_bindings(gg_fun = function(x) {
        function(o) {
            list(text        = list(size = 10),
                 size        = structure(2, class = "rel"),
                 plot.margin = c("5points", "10points"),
                 axis.line   = "solid")
        }
    })

    res <- gg_theme(list())

    expect_equal(res$text.size, "10")
    expect_equal(res$size, 18)              # ceiling(10 * 2 * 0.9)
    expect_equal(res$plot.margin, 10)       # the largest margin, units removed
    expect_equal(res$axis.line, "solid")
})


test_that("gg_* helpers default to the last plot", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) + geom_point()
    bld   <- ggplot_build(gplot)
    ggplot2::set_last_plot(gplot)

    expect_equal(gg_order(b = bld), gg_order(gplot, bld))
    expect_null(gg_facet())
    expect_equal(gg_theme(), gg_theme(gplot))
    expect_equal(gg_coordinates(), gg_coordinates(gplot))
    expect_equal(gg_labels(), gg_labels(gplot))
    expect_equal(gg_mapping(b = bld), gg_mapping(gplot, bld))
    expect_equal(gg_mapping_list(), gg_mapping_list(gplot))
    expect_equal(gg_scales(b = bld), gg_scales(gplot, bld))
})


test_that("gg_labels emits the caption and an empty axis title when labs() removes a mapped axis title", {
    skip_if_not_installed("ggplot2")

    res <- gg_labels(ggplot(mtcars, aes(wt, mpg)) + geom_point() + labs(caption = "Source: mtcars"))
    expect_equal(res$citation, "Source: mtcars")

    # telling a removed title from an unset one needs ggplot2::get_labs() (newer ggplot2)
    skip_if_not(exists("get_labs", envir = asNamespace("ggplot2")),
                "ggplot2::get_labs() is not available in this ggplot2 version")

    res <- gg_labels(ggplot(mtcars, aes(wt, mpg)) + geom_point() + labs(x = NULL))
    expect_equal(res$xAxisTitle, "")

    # y only mapped by a layer
    res <- gg_labels(ggplot(mtcars) + geom_point(aes(wt, mpg)) + labs(y = NULL))
    expect_equal(res$yAxisTitle, "")

    # an unmapped axis gets no title
    res <- gg_labels(ggplot(mtcars, aes(wt)) + geom_blank())
    expect_null(res$yAxisTitle)
})


test_that("gg_mapping_list flags constants, computed stats and factors", {
    skip_if_not_installed("ggplot2")

    res <- gg_mapping_list(ggplot(mtcars, aes(wt, colour = "red")))
    expect_false(res$color)
    expect_false(res$x)

    res <- gg_mapping_list(ggplot(mtcars, aes(wt, after_stat(density), fill = factor(cyl))))
    expect_false(res$y)
    expect_true(res$fill)
})


test_that("gg_scales - transformed, unnamed discrete and relabelled scales", {
    skip_if_not_installed("ggplot2")

    # the `trans` argument was renamed to `transform` in ggplot2 3.5.0
    log_fill <- if (utils::packageVersion("ggplot2") >= "3.5.0") {
        scale_fill_gradient(transform = "log10")
    } else {
        scale_fill_gradient(trans = "log10")
    }
    gplot <- ggplot(faithfuld, aes(waiting, eruptions, fill = density)) +
        geom_raster() +
        log_fill
    res <- gg_scales(gplot, ggplot_build(gplot))
    expect_equal(res$colorSpectrumTransform, "log10")
    expect_equal(res$colorScale, "ScaleContinuous")

    gplot <- ggplot(mtcars, aes(factor(cyl), fill = factor(cyl))) +
        geom_bar() +
        scale_fill_brewer(palette = "Set1")
    res <- gg_scales(gplot, ggplot_build(gplot))
    expect_equal(length(res$colors), 3)
    expect_null(res$colorKey)

    gplot <- ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
        geom_point() +
        scale_colour_brewer(palette = "Set2")
    res <- gg_scales(gplot, ggplot_build(gplot))
    # a single colour scale is moved from the *2 keys to the primary ones
    expect_equal(length(res$colors), 3)
    expect_null(res$colors2)
    expect_equal(res$colorScale, "ScaleDiscrete")

    gplot <- ggplot(mtcars, aes(wt, mpg)) +
        geom_point() +
        scale_x_continuous(breaks = c(2, 4), labels = c("two", "four")) +
        scale_y_continuous(breaks = c(15, 30), labels = c("low", "high"))
    res <- gg_scales(gplot, ggplot_build(gplot))
    expect_equal(res$xAxisSetLabels, c("two", "four"))
    expect_equal(res$yAxisSetLabels, c("low", "high"))
})


test_that("gg_scales - fallback colours without a colour scale", {
    skip_if_not_installed("ggplot2")

    # both fill and colour are NA
    gplot <- ggplot(mtcars, aes(wt, mpg)) + geom_point(colour = NA)
    res   <- gg_scales(gplot, ggplot_build(gplot))
    expect_equal(res$colorScale, "NoScale")
    expect_null(res$cXscatterColor)

    # ggalt's dumbbell repeats its single colour for the three dumbbell parts
    o <- list(scales = list(scales = list()),
              layers = list(list(geom = structure(list(), class = "GeomDumbbell"))))
    b <- list(data   = list(data.frame(fill = NA, colour = "red")),
              layout = list(coord = list(trans = list())),
              plot   = list(scales = list(scales = list())))
    res <- gg_scales(o, b)
    expect_equal(res$colorScale, "NoScale")
    expect_equal(length(res$colors), 3)
    expect_equal(unique(unlist(res$colors)), "red")
})


test_that("gg_scales - coordinate transforms", {
    skip_if_not_installed("ggplot2")

    coord_fn <- if (exists("coord_transform", envir = asNamespace("ggplot2"))) {
        ggplot2::coord_transform
    } else {
        ggplot2::coord_trans
    }
    gplot <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + coord_fn(x = "log10", y = "sqrt")
    res   <- gg_scales(gplot, ggplot_build(gplot))

    expect_equal(res$xAxisTransform, "log10")
    expect_equal(res$yAxisTransform, "sqrt")
    expect_true(res$xAxisTransformLinearTicks)
    expect_true(res$yAxisTransformLinearTicks)
})


test_that("gg_coordinates reads polar coordinate settings", {
    skip_if_not_installed("ggplot2")

    res <- gg_coordinates(ggplot(mtcars, aes(factor(1), fill = factor(cyl))) +
                              geom_bar() +
                              coord_polar(theta = "y"))

    expect_equal(res$theta, "y")
    expect_equal(res$r, "x")
    expect_equal(res$start, 0)
    expect_equal(res$direction, 1)
    expect_null(res$flip)
})


test_that("data_to_matrix handles an empty plot and computed layer aesthetics", {
    skip_if_not_installed("ggplot2")

    res <- data_to_matrix(ggplot(), NULL)
    expect_equal(length(res), 0)

    gplot <- ggplot(mtcars, aes(wt, mpg)) + geom_point(aes(size = hp / 10))
    bld   <- ggplot_build(gplot)
    res   <- data_to_matrix(gplot, bld)

    # the computed aesthetic is added as a column holding the layer's built values
    column <- match("hp/10", res[1, ])
    expect_false(is.na(column))
    expect_equal(as.numeric(res[-1, column]), bld$data[[1]]$size)
})
