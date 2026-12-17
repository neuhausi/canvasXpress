context("internal functionality - comprehensive tests")

# -------------------------------------------------------------------------
# assertDataCorrectness
# -------------------------------------------------------------------------

test_that("assertDataCorrectness skips validation for ggplot, ggsurvplot, and ggmatrix", {
    skip_if_not_installed("ggplot2")

    gplot <- ggplot2::ggplot(mtcars, ggplot2::aes(x = wt, y = mpg)) +
        ggplot2::geom_point()
    expect_silent(assertDataCorrectness(data = gplot, graphType = "NotARealType", config = list()))

    surv_obj <- structure(list(), class = "ggsurvplot")
    expect_silent(assertDataCorrectness(data = surv_obj, graphType = NULL, config = list()))

    mat_obj <- structure(list(), class = "ggmatrix")
    expect_silent(assertDataCorrectness(data = mat_obj, graphType = NULL, config = list()))
})

test_that("assertDataCorrectness validates graphType", {
    expect_error(
        assertDataCorrectness(data = mtcars, graphType = NULL, config = list()),
        regexp = "graphType cannot be NULL"
    )
    expect_error(
        assertDataCorrectness(data = mtcars, graphType = "Scatter", config = list()),
        regexp = "graphType is invalid"
    )
    expect_error(
        assertDataCorrectness(data = mtcars, graphType = "InvalidType", config = list()),
        regexp = "graphType is invalid"
    )

    for (type in c("Scatter2D", "Histogram", "Line", "Boxplot", "Bar", "Heatmap")) {
        expect_silent(
            assertDataCorrectness(data = mtcars, graphType = type, config = list())
        )
    }
})

test_that("assertDataCorrectness handles noDataNecessary and Genome graphTypes", {
    expect_silent(assertDataCorrectness(data = NULL, graphType = "Map", config = list()))
    expect_message(
        assertDataCorrectness(data = list(), graphType = "Genome", config = list()),
        regexp = "Genome graphType is an advanced chart"
    )
})

test_that("assertDataCorrectness validates standard data and list structures", {
    expect_error(
        assertDataCorrectness(data = NULL, graphType = "Scatter2D", config = list()),
        regexp = "data cannot be NULL"
    )
    expect_error(
        assertDataCorrectness(data = c(1, 2, 3), graphType = "Scatter2D", config = list()),
        regexp = "data must be a data.frame, matrix, or named list"
    )
    expect_error(
        assertDataCorrectness(data = list(), graphType = "Scatter2D", config = list()),
        regexp = "data specified as a list must contain at least one item"
    )
    expect_error(
        assertDataCorrectness(data = list(mtcars, mtcars), graphType = "Scatter2D", config = list()),
        regexp = "named elements"
    )
    expect_error(
        assertDataCorrectness(data = list(a = mtcars, b = mtcars), graphType = "Scatter2D", config = list()),
        regexp = "contain a <y> element"
    )
    expect_error(
        assertDataCorrectness(data = list(y = mtcars, bad = "not_df"), graphType = "Scatter2D", config = list()),
        regexp = "not data.frame or matrix elements"
    )

    expect_silent(
        assertDataCorrectness(
            data = list(y = data.frame(x = 1:5, y = 2:6)),
            graphType = "Scatter2D",
            config = list()
        )
    )
    expect_silent(
        assertDataCorrectness(
            data = list(iqr1 = 1, qtl1 = 2, median = 3, qtl3 = 4, iqr3 = 5),
            graphType = "Boxplot",
            config = list()
        )
    )

    box_by_row <- matrix(
        1:5,
        nrow = 5,
        ncol = 1,
        dimnames = list(c("iqr1", "qtl1", "median", "qtl3", "iqr3"), "s1")
    )
    expect_silent(
        assertDataCorrectness(data = box_by_row, graphType = "Boxplot", config = list())
    )

    expect_silent(
        assertDataCorrectness(
            data = list(mean = 10, stdev = 2),
            graphType = "Bar",
            config = list()
        )
    )
})

test_that("assertDataCorrectness validates Venn and Network graphTypes", {
    expect_error(
        assertDataCorrectness(data = NULL, graphType = "Venn", config = list()),
        regexp = "vennData cannot be NULL"
    )
    expect_error(
        assertDataCorrectness(
            data = list(a = data.frame(x = 1), b = data.frame(x = 2)),
            graphType = "Venn",
            config = list(vennLegend = list(), vennGroups = list())
        ),
        regexp = "Venn diagrams do not support multiple datasets"
    )
    expect_error(
        assertDataCorrectness(
            data = list(NULL),
            graphType = "Venn",
            config = list(vennLegend = list(), vennGroups = list())
        ),
        regexp = "vennData cannot be NULL"
    )
    expect_error(
        assertDataCorrectness(
            data = data.frame(a = 1:2),
            graphType = "Venn",
            config = list()
        ),
        regexp = "vennLegend.*vennGroups"
    )
    expect_silent(
        assertDataCorrectness(
            data = NULL,
            graphType = "Venn",
            config = list(
                vennData = data.frame(a = 1:2),
                vennLegend = list(),
                vennGroups = list()
            )
        )
    )

    expect_error(
        assertDataCorrectness(data = list(), graphType = "Network", config = list()),
        regexp = "nodeData.*edgeData"
    )
    expect_error(
        assertDataCorrectness(
            data = list(nodeData = NULL, edgeData = data.frame(from = "n1", to = "n1")),
            graphType = "Network",
            config = list()
        ),
        regexp = "nodeData cannot be NULL"
    )
    expect_error(
        assertDataCorrectness(
            data = list(nodeData = data.frame(id = "n1"), edgeData = NULL),
            graphType = "Network",
            config = list()
        ),
        regexp = "edgeData cannot be NULL"
    )
    expect_silent(
        assertDataCorrectness(
            data = NULL,
            graphType = "Network",
            config = list(
                nodeData = data.frame(id = "n1"),
                edgeData = data.frame(from = "n1", to = "n1")
            )
        )
    )
})

# -------------------------------------------------------------------------
# assignCanvasXpressColnames & assignCanvasXpressRownames
# -------------------------------------------------------------------------

test_that("assignCanvasXpressColnames returns existing or default column names", {
    m_named <- matrix(1:6, nrow = 2, ncol = 3, dimnames = list(NULL, c("a", "b", "c")))
    expect_equal(assignCanvasXpressColnames(m_named), c("a", "b", "c"))

    m_unnamed <- matrix(1:6, nrow = 2, ncol = 3)
    expect_equal(assignCanvasXpressColnames(m_unnamed), c("V1", "V2", "V3"))

    # seq(length = 0) yields c(1, 0) in R, so paste("V", ...) yields "V1"
    m_zero <- matrix(nrow = 2, ncol = 0)
    expect_equal(assignCanvasXpressColnames(m_zero), "V")

    df <- data.frame(x = c(1, 2), y = c(3, 4))
    expect_equal(assignCanvasXpressColnames(df), c("x", "y"))
})

test_that("assignCanvasXpressRownames returns existing or default row names", {
    df_unnamed <- data.frame(a = c(1, 2), b = c(3, 4))
    expect_equal(assignCanvasXpressRownames(df_unnamed), c("1", "2"))

    m_named <- matrix(1:6, nrow = 2, ncol = 3, dimnames = list(c("r1", "r2"), NULL))
    expect_equal(assignCanvasXpressRownames(m_named), c("r1", "r2"))

    m_unnamed <- matrix(1:6, nrow = 3, ncol = 2)
    expect_equal(assignCanvasXpressRownames(m_unnamed), c("V1", "V2", "V3"))

    m_zero <- matrix(nrow = 0, ncol = 2)
    expect_equal(assignCanvasXpressRownames(m_zero), "V")

    df_null_rn <- df_unnamed
    rownames(df_null_rn) <- NULL
    expect_equal(assignCanvasXpressRownames(df_null_rn), c("1", "2"))

    df_unnamed <- data.frame(a = c(1, 2), b = c(3, 4))
    expect_equal(assignCanvasXpressRownames(df_unnamed), c("1", "2"))

    df_null_rn <- df_unnamed
rownames(df_null_rn) <- NULL
expect_equal(assignCanvasXpressRownames(df_null_rn), c("1", "2"))
})

# -------------------------------------------------------------------------
# convertRowsToList
# -------------------------------------------------------------------------

test_that("convertRowsToList converts rows to named list elements", {
    df <- data.frame(a = c(1, 2), b = c(3, 4), row.names = c("r1", "r2"))
    res <- convertRowsToList(df)

    expect_type(res, "list")
    expect_equal(names(res), c("r1", "r2"))
    expect_length(res, 2)

    m <- matrix(1:4, nrow = 2, ncol = 2, dimnames = list(c("m1", "m2"), c("c1", "c2")))
    res_m <- convertRowsToList(m)
    expect_equal(names(res_m), c("m1", "m2"))
    expect_length(res_m, 2)

    df_empty <- data.frame(matrix(nrow = 0, ncol = 0))
    expect_equal(convertRowsToList(df_empty), stats::setNames(list(), character(0)))
})

# -------------------------------------------------------------------------
# setup_y, setup_x, setup_z
# -------------------------------------------------------------------------

test_that("setup_y builds vars, smps, and data for matrices, data frames, and lists", {
    m <- matrix(1:6, nrow = 2, ncol = 3,
                dimnames = list(c("var1", "var2"), c("smp1", "smp2", "smp3")))
    res_m <- setup_y(m)
    expect_equal(res_m$vars, list("var1", "var2"))
    expect_equal(res_m$smps, list("smp1", "smp2", "smp3"))
    expect_true(is.matrix(res_m$data))

    single_df <- data.frame(s1 = 10, s2 = 20, row.names = "only_row")
    res_single <- setup_y(single_df)
    expect_equal(res_single$vars, list("only_row"))
    expect_equal(res_single$smps, list("s1", "s2"))

    single_list <- list(matrix(1:4, nrow = 2, ncol = 2,
                               dimnames = list(c("g1", "g2"), c("a", "b"))))
    res_one_elem <- setup_y(single_list)
    expect_equal(res_one_elem$vars, list("g1", "g2"))
    expect_equal(res_one_elem$smps, list("a", "b"))
    expect_true(is.matrix(res_one_elem$data))

    y_df <- data.frame(s1 = c(1, 2), s2 = c(3, 4), row.names = c("g1", "g2"))
    res_list <- setup_y(list(y = y_df, extra = y_df))
    expect_null(res_list$y)
    expect_true(is.matrix(res_list$data))
    expect_true(is.matrix(res_list$extra))
    expect_equal(res_list$vars, list("g1", "g2"))
    expect_equal(res_list$smps, list("s1", "s2"))
})

test_that("setup_x and setup_z validate, transpose when needed, and format annotations", {
    y_smps <- list("A", "B")
    expect_null(setup_x(y_smps, NULL))

    smpAnnot <- data.frame(group = c("ctrl", "trt"), row.names = c("A", "B"),
                           stringsAsFactors = FALSE)
    res_x <- setup_x(y_smps, smpAnnot)
    expect_type(res_x, "list")
    expect_equal(names(res_x), "group")

    # Transposed annotation where sample IDs are columns in the input
    transposed_smp <- data.frame(A = c("ctrl", "high"), B = c("trt", "low"),
                                 row.names = c("group", "dose"),
                                 stringsAsFactors = FALSE)
    res_x_t <- setup_x(y_smps, transposed_smp)
    expect_type(res_x_t, "list")
    expect_equal(names(res_x_t), c("group", "dose"))

    bad_smp <- data.frame(group = c("ctrl", "trt"), row.names = c("X", "Y"))
    expect_error(
        setup_x(y_smps, bad_smp),
        regexp = "Row names in smpAnnot are different"
    )

    y_vars <- list("var1", "var2")
    expect_null(setup_z(y_vars, NULL))

    varAnnot <- data.frame(pathway = c("p1", "p2"), row.names = c("var1", "var2"),
                           stringsAsFactors = FALSE)
    res_z <- setup_z(y_vars, varAnnot)
    expect_type(res_z, "list")
    expect_equal(names(res_z), "pathway")

    transposed_var <- data.frame(var1 = "p1", var2 = "p2",
                                 row.names = "pathway",
                                 stringsAsFactors = FALSE)
    res_z_t <- setup_z(y_vars, transposed_var)
    expect_type(res_z_t, "list")
    expect_equal(names(res_z_t), "pathway")

    bad_var <- data.frame(pathway = c("p1", "p2"), row.names = c("w1", "w2"))
    expect_error(
        setup_z(y_vars, bad_var),
        regexp = "Row names in varAnnot are different"
    )
})
