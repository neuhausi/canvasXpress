context("locus plots - internal helpers and public function")

# -------------------------------------------------------------------------
# .cxLocusColumn
# -------------------------------------------------------------------------

test_that(".cxLocusColumn returns explicit column name when present", {
    df <- data.frame(pos = c(100, 200), chrom = "chr1", snp = c("rs1", "rs2"),
                     stringsAsFactors = FALSE)

    expect_equal(.cxLocusColumn(df, name = "pos", what = "pos"), "pos")
    expect_equal(.cxLocusColumn(df, name = "snp", what = "labs"), "snp")
})

test_that(".cxLocusColumn infers common locuszoomr column names", {
    df <- data.frame(
        chromosome = c("chr7", "chr7"),
        bp_pos     = c(1000, 2000),
        pval       = c(1e-4, 1e-9),
        rsid       = c("rs100", "rs200"),
        r2         = c(0.2, 1.0),
        stringsAsFactors = FALSE
    )

    expect_equal(.cxLocusColumn(df, name = NULL, what = "chrom"), "chromosome")
    expect_equal(.cxLocusColumn(df, name = NULL, what = "pos"), "bp_pos")
    expect_equal(.cxLocusColumn(df, name = NULL, what = "p"), "pval")
    expect_equal(.cxLocusColumn(df, name = NULL, what = "labs"), "rsid")
})

test_that(".cxLocusColumn respects required flag and throws clear errors", {
    df <- data.frame(x = 1:5)

    expect_null(.cxLocusColumn(df, name = NULL, what = "chrom", required = FALSE))
    expect_error(
        .cxLocusColumn(df, name = NULL, what = "pos", required = TRUE),
        regexp = "could not infer the pos column"
    )
    expect_error(
        .cxLocusColumn(df, name = "missing_col", what = "chrom", required = TRUE),
        regexp = "cx_locus: column 'missing_col' is not in the data"
    )
})

# -------------------------------------------------------------------------
# .cxLocusBin
# -------------------------------------------------------------------------

test_that(".cxLocusBin assigns LD r2 values to expected bins and NA", {
    r2_vals <- c(0.0, 0.2, 0.21, 0.4, 0.5, 0.6, 0.75, 0.8, 0.95, NA_real_)
    bins <- .cxLocusBin(r2_vals)

    expect_type(bins, "character")
    expect_equal(
        bins,
        c(
            "0.0 - 0.2",
            "0.0 - 0.2",
            "0.2 - 0.4",
            "0.2 - 0.4",
            "0.4 - 0.6",
            "0.4 - 0.6",
            "0.6 - 0.8",
            "0.6 - 0.8",
            "0.8 - 1.0",
            "NA"
        )
    )
})

# -------------------------------------------------------------------------
# .cxLocusGeneTrack
# -------------------------------------------------------------------------

test_that(".cxLocusGeneTrack returns NULL for empty or NULL genes", {
    expect_null(.cxLocusGeneTrack(NULL))
    expect_null(.cxLocusGeneTrack(data.frame(gene = character(0), start = numeric(0), end = numeric(0))))
})

test_that(".cxLocusGeneTrack validates required gene columns", {
    bad_genes <- data.frame(gene = "GENE1", start = 100)
    expect_error(
        .cxLocusGeneTrack(bad_genes),
        regexp = "genes needs at least the columns gene, start and end"
    )
})

test_that(".cxLocusGeneTrack builds a box track with highlight, strand, biotype, and exons", {
    genes <- data.frame(
        gene     = c("GENE_A", "GENE_B"),
        start    = c(100, 1000),
        end      = c(500, 2000),
        strand   = c("+", "-"),
        biotype  = c("protein_coding", "lncRNA"),
        stringsAsFactors = FALSE
    )
    genes$exons <- list(
        matrix(c(100, 300, 200, 500), ncol = 2),
        NULL
    )

    track <- .cxLocusGeneTrack(genes, highlight = "GENE_B", height = 20)

    expect_type(track, "list")
    expect_equal(track$name, "Genes")
    expect_equal(track$type, "box")
    expect_equal(track$height, 20)
    expect_true(track$connect)
    expect_length(track$data, 2)

    # First feature: non-highlighted, right strand, explicit exon intervals
    expect_equal(track$data[[1]]$id, "GENE_A")
    expect_equal(track$data[[1]]$dir, "right")
    expect_equal(track$data[[1]]$fill, "rgb(0,0,139)")
    expect_equal(track$data[[1]]$geneType, "protein_coding")
    expect_equal(track$data[[1]]$data, list(list(100, 200), list(300, 500)))

    # Second feature: highlighted, left strand, falls back to gene start/end
    expect_equal(track$data[[2]]$id, "GENE_B")
    expect_equal(track$data[[2]]$dir, "left")
    expect_equal(track$data[[2]]$fill, "rgb(220,20,60)")
    expect_equal(track$data[[2]]$geneType, "lncRNA")
    expect_equal(track$data[[2]]$data, list(list(1000, 2000)))
})

# -------------------------------------------------------------------------
# cx_locus
# -------------------------------------------------------------------------

test_that("cx_locus returns a canvasXpress widget for default and optional inputs", {
    gwas <- data.frame(
        chrom = rep("chr1", 4),
        pos   = c(1000, 1500, 2000, 2500),
        p     = c(1e-3, 1e-9, 1e-6, 0.5),
        rsid  = c("rs1", "rs2", "rs3", "rs4"),
        r2    = c(0.1, 1.0, 0.5, 0.05),
        stringsAsFactors = FALSE
    )
    genes <- data.frame(
        gene   = "LOCUS1",
        start  = 1100,
        end    = 2400,
        strand = "+",
        stringsAsFactors = FALSE
    )
    recomb <- data.frame(
        pos  = c(1000, 1750, 2500),
        rate = c(2, 45, 10)
    )

    w <- cx_locus(
        data      = gwas,
        genes     = genes,
        recomb    = recomb,
        ld        = "r2",
        index_snp = "rs3",
        xrange    = c(1000, 2500),
        unit      = "bp",
        frame     = "box",
        title     = "Test Locus"
    )

    expect_s3_class(w, "canvasXpress")
})

test_that("cx_locus validates window and index_snp arguments", {
    gwas <- data.frame(
        chrom = c("chr1", "chr1"),
        pos   = c(1000, 2000),
        p     = c(1e-4, 1e-7),
        rsid  = c("rs1", "rs2"),
        stringsAsFactors = FALSE
    )

    expect_error(
        cx_locus(gwas, xrange = c(5000, 6000)),
        regexp = "cx_locus: no SNPs in the window"
    )
    expect_error(
        cx_locus(gwas, index_snp = "rs999"),
        regexp = "cx_locus: index SNP 'rs999' is not in the data"
    )
})
