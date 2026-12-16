# ---------------------------------------------------------------------------
# cx_dashboard(): build a CanvasXpress dashboard from a plain-English prompt by
# calling a canvasxpress-mcp server (canvasxpress.org by default). No LLM runs
# in R and no API key is needed: the server holds the key and does the work.
# ---------------------------------------------------------------------------

# Default public canvasxpress-mcp server (holds the LLM key server-side).
.CX_MCP_SERVER <- "https://www.canvasxpress.org"

# Origin that serves the engine + dashboards bundle for the local render.
.CX_ENGINE_BASE <- "https://www.canvasxpress.org"

# Bundled sample datasets the server knows by name, with the aliases it accepts,
# so a bare prompt like "penguins dashboard" resolves without supplying data.
.CX_BUNDLED <- list(
    penguins = c("penguins", "penguin", "palmer penguins", "palmerpenguins",
                 "palmer-penguins", "palmer_penguins"),
    iris     = c("iris"),
    mtcars   = c("mtcars", "mt cars"))

#' Detect a bundled dataset name inside a free-text prompt.
#' @param prompt The user's plain-English request.
#' @return The canonical dataset name ("penguins"/"iris"/"mtcars") or NULL.
#' @noRd
.cx_detect_dataset <- function(prompt) {
    low <- tolower(paste(prompt, collapse = " "))
    for (canonical in names(.CX_BUNDLED)) {
        for (alias in .CX_BUNDLED[[canonical]]) {
            if (grepl(alias, low, fixed = TRUE)) {
                return(canonical)
            }
        }
    }
    NULL
}

#' Resolve a bundled dataset name to a local data.frame (for the chart-by-chart
#' path, which needs real rows to bind into each panel).
#' @param name "penguins", "iris" or "mtcars".
#' @return A data.frame, or NULL for an unknown name.
#' @noRd
.cx_resolve_bundled <- function(name) {
    if (identical(name, "penguins")) {
        if (!requireNamespace("palmerpenguins", quietly = TRUE)) {
            stop("The penguins dataset needs the 'palmerpenguins' package; ",
                 "install it or pass a data.frame via `data`.", call. = FALSE)
        }
        return(as.data.frame(palmerpenguins::penguins))
    }
    if (identical(name, "iris")) {
        return(datasets::iris)
    }
    if (identical(name, "mtcars")) {
        df <- datasets::mtcars
        df <- cbind(model = rownames(df), df)
        rownames(df) <- NULL
        return(df)
    }
    NULL
}

#' Turn a data.frame into the list-of-lists table the MCP tools accept: the
#' first inner list is the column names, then one inner list per row.
#' @param df A data.frame.
#' @return A list of lists ready for jsonlite to emit as a JSON array of arrays.
#' @noRd
.cx_df_to_table <- function(df) {
    header <- as.list(names(df))
    rows <- lapply(seq_len(nrow(df)), function(i) {
        as.list(unname(as.list(df[i, , drop = FALSE])))
    })
    c(list(header), rows)
}

#' A "col=type,..." string for the /generate endpoint (numeric columns are
#' "numeric", everything else "string"). The endpoint rejects the object form.
#' @param df A data.frame.
#' @return A single comma-separated "name=type" string.
#' @noRd
.cx_df_types <- function(df) {
    types <- vapply(df, function(col) {
        if (is.numeric(col)) "numeric" else "string"
    }, character(1))
    paste(sprintf("%s=%s", names(df), types), collapse = ",")
}

#' Split one free-text prompt into individual chart descriptions. A character
#' vector is returned trimmed (one element per chart); a single string is cut on
#' newlines, semicolons and the common joiners ("plus", "and also", "also").
#' @param charts A character vector or single string of chart descriptions.
#' @return A character vector, one chart description per element.
#' @noRd
.cx_split_charts <- function(charts) {
    if (length(charts) > 1L) {
        parts <- trimws(charts)
    } else {
        pattern <- "\\s*(\n|;|,?\\s+and\\s+also\\s+|\\s+plus\\s+|,?\\s+also\\s+)\\s*"
        parts <- trimws(unlist(strsplit(charts, pattern, perl = TRUE)))
    }
    parts[nzchar(parts)]
}

#' POST a JSON body to a canvasxpress-mcp REST endpoint and return parsed JSON.
#' @param server Base URL of the MCP server.
#' @param path Endpoint path, e.g. "/call/suggest_canvasxpress_dashboard".
#' @param body A list serialised as the JSON request body.
#' @param token Optional bearer token (only an authed server needs one).
#' @param timeout Seconds before the request is abandoned.
#' @return The parsed JSON response as an R list.
#' @noRd
.cx_mcp_post <- function(server, path, body, token = NULL, timeout = 90) {
    headers <- c("Content-Type" = "application/json")
    if (!is.null(token) && nzchar(token)) {
        headers["Authorization"] <- paste("Bearer", token)
    }
    json <- jsonlite::toJSON(body, auto_unbox = TRUE, null = "null", na = "null")
    resp <- httr::POST(paste0(sub("/$", "", server), path),
                       httr::add_headers(.headers = headers),
                       body = json,
                       httr::timeout(timeout))
    txt <- httr::content(resp, as = "text", encoding = "UTF-8")
    parsed <- tryCatch(jsonlite::fromJSON(txt, simplifyVector = FALSE),
                       error = function(e) NULL)
    if (is.null(parsed)) {
        stop(sprintf("MCP server %s returned a non-JSON (HTTP %s) response:\n%s",
                     path, httr::status_code(resp), substr(txt, 1, 400)),
             call. = FALSE)
    }
    # Attach the HTTP status and any Retry-After (seconds) so callers can tell a
    # 429 throttle apart from a tool-level error and honour the server's backoff.
    retry_after <- suppressWarnings(as.numeric(httr::headers(resp)[["retry-after"]]))
    attr(parsed, "cx_status") <- httr::status_code(resp)
    attr(parsed, "cx_retry_after") <- if (length(retry_after) &&
                                           is.finite(retry_after)) retry_after else NA_real_
    parsed
}

#' Reassemble a held dashboard result (fetched in parts) into its full spec.
#' suggest returns a short result with result_id + parts; the full result (spec
#' + data) is held on the server and pulled piece by piece, exactly as the
#' server's own dashboard view does.
#' @param server Base URL of the MCP server.
#' @param short The short result from suggest (carrying result_id/parts).
#' @param token Optional bearer token.
#' @return The full result list, including `$spec`.
#' @noRd
.cx_fetch_full_result <- function(server, short, token = NULL) {
    result_id <- short$result_id
    parts <- short$parts
    if (is.null(result_id) || is.null(parts)) {
        stop("Server did not return a result_id/parts to fetch the spec.",
             call. = FALSE)
    }
    buf <- character(0)
    for (p in seq_len(parts) - 1L) {
        buf <- c(buf, .cx_fetch_part(server, result_id, p, token = token))
    }
    jsonlite::fromJSON(paste0(buf, collapse = ""), simplifyVector = FALSE)
}

#' Fetch one held-result part, retrying through a rate-limit throttle.
#' A large result is pulled in many small requests, so a burst can trip the
#' server's per-minute cap and come back as a 429 (no `result` in the body).
#' That is transient, so retry it with backoff (honouring Retry-After when the
#' server sends one) instead of failing the whole dashboard; a genuine
#' tool-level error (`res$error`) or an exhausted retry budget still stops.
#' @param server Base URL of the MCP server.
#' @param result_id The held-result id from suggest.
#' @param p The 0-based part index to fetch.
#' @param token Optional bearer token.
#' @param max_tries Attempts before giving up on a throttled part.
#' @return The part's text (a character scalar).
#' @noRd
.cx_fetch_part <- function(server, result_id, p, token = NULL, max_tries = 5L) {
    for (try in seq_len(max_tries)) {
        piece <- .cx_mcp_post(server, "/call/get_canvasxpress_dashboard_result",
                              list(result_id = result_id, part = p), token = token)
        res <- piece$result
        if (!is.null(res) && is.null(res$error)) {
            return(res$text)
        }
        # A tool-level error (unknown/expired id) is permanent: stop now.
        if (!is.null(res) && !is.null(res$error)) {
            stop(sprintf("Fetching dashboard spec part %d failed: %s", p, res$error),
                 call. = FALSE)
        }
        # No `result` in the body: a 429 throttle (or similar transient gap).
        # Back off and retry unless the budget is spent.
        if (try >= max_tries) {
            status <- attr(piece, "cx_status")
            detail <- if (!is.null(piece$detail)) piece$detail
                      else if (!is.null(piece$error)) piece$error
                      else "no result"
            stop(sprintf(paste0("Fetching dashboard spec part %d failed after %d ",
                                "tries: %s%s. The dataset is large enough to be ",
                                "fetched in many pieces and the server is rate-",
                                "limiting the burst; retry shortly or pass a ",
                                "smaller/aggregated data.frame."),
                         p, max_tries, detail,
                         if (!is.null(status)) sprintf(" (HTTP %s)", status) else ""),
                 call. = FALSE)
        }
        retry_after <- attr(piece, "cx_retry_after")
        wait <- if (!is.null(retry_after) && is.finite(retry_after) && retry_after > 0)
                    retry_after else 2^(try - 1L)   # 1, 2, 4, 8 ... seconds
        Sys.sleep(min(wait, 30))
    }
    character(0)   # unreachable: the loop returns or stops
}

#' Build a whole linked dashboard from a dataset (deterministic suggest path).
#' @noRd
.cx_dashboard_suggest <- function(prompt, data, title, theme, server, token) {
    args <- list()
    if (!is.null(title)) args$title <- title
    if (!is.null(theme)) args$theme <- theme
    if (!is.null(data)) {
        args$data <- .cx_df_to_table(data)
        args$total_rows <- nrow(data)
        if (is.null(title)) args$title <- "Dashboard"
    } else {
        dataset <- .cx_detect_dataset(prompt)
        if (is.null(dataset)) {
            stop("No data given and no bundled dataset (penguins, iris, mtcars) ",
                 "named in the prompt. Pass a data.frame via `data`, or name a ",
                 "bundled dataset in the prompt.", call. = FALSE)
        }
        args$dataset <- dataset
    }
    resp <- .cx_mcp_post(server, "/call/suggest_canvasxpress_dashboard", args,
                         token = token)
    if (!is.null(resp$error)) {
        stop(sprintf("MCP server error: %s", resp$error), call. = FALSE)
    }
    short <- resp$result
    if (is.null(short)) stop("MCP server returned no result.", call. = FALSE)
    if (!isTRUE(short$suggested) || is.null(short$result_id)) {
        reason <- if (!is.null(short$reason)) short$reason else "no template fit"
        stop(sprintf("The server did not build a dashboard: %s", reason),
             call. = FALSE)
    }
    full <- .cx_fetch_full_result(server, short, token = token)
    if (is.null(full$spec)) stop("The server result carried no spec.", call. = FALSE)
    list(spec = full$spec, summary = short)
}

#' Build a dashboard chart-by-chart: the server LLM turns each chart description
#' into a config (/generate), then compose_canvasxpress_dashboard assembles the
#' panels. Every panel is bound to the one table, so selections cross-link.
#' @noRd
.cx_dashboard_charts <- function(prompt, data, charts, title, theme, columns,
                                 server, token) {
    df <- data
    if (is.null(df)) {
        dataset <- .cx_detect_dataset(c(prompt, charts))
        if (is.null(dataset)) {
            stop("The chart-by-chart path needs data: pass a data.frame via ",
                 "`data`, or name a bundled dataset (penguins, iris, mtcars) in ",
                 "the prompt.", call. = FALSE)
        }
        df <- .cx_resolve_bundled(dataset)
    }
    if (!is.data.frame(df)) stop("`data` must be a data.frame.", call. = FALSE)

    descriptions <- .cx_split_charts(charts)
    if (!length(descriptions)) {
        stop("`charts` did not contain any chart descriptions.", call. = FALSE)
    }
    headers <- paste(names(df), collapse = ",")
    types <- .cx_df_types(df)

    configs <- list()
    failed <- character(0)
    for (desc in descriptions) {
        gen <- .cx_mcp_post(server, "/generate",
                            list(description = desc, headers = headers,
                                 column_types = types),
                            token = token)
        if (isTRUE(gen$valid) && !is.null(gen$config)) {
            configs[[length(configs) + 1L]] <- list(config = gen$config, title = desc)
        } else {
            failed <- c(failed, desc)
        }
    }
    if (!length(configs)) {
        stop("The server could not turn any chart description into a chart: ",
             paste(failed, collapse = "; "), call. = FALSE)
    }
    if (length(failed)) {
        warning("Skipped chart description(s) the server could not resolve: ",
                paste(failed, collapse = "; "), call. = FALSE)
    }

    table <- .cx_df_to_table(df)
    panels <- lapply(configs, function(c) {
        list(data = table, config = c$config, title = c$title)
    })
    args <- list(title = title %||% "Dashboard", panels = panels,
                 columns = columns)
    if (!is.null(theme)) args$theme <- theme
    resp <- .cx_mcp_post(server, "/call/compose_canvasxpress_dashboard", args,
                         token = token)
    if (!is.null(resp$error)) {
        stop(sprintf("MCP server error: %s", resp$error), call. = FALSE)
    }
    res <- resp$result
    if (is.null(res) || is.null(res$spec)) {
        errs <- if (!is.null(res$errors)) paste(unlist(res$errors), collapse = "; ") else "no spec"
        stop(sprintf("compose did not return a dashboard: %s", errs), call. = FALSE)
    }
    list(spec = res$spec,
         summary = list(template = "chart-by-chart",
                        charts = vapply(configs, function(c) c$title, character(1)),
                        skipped = failed))
}

# A small null-coalescing helper (kept local to avoid a hard rlang dependency).
`%||%` <- function(a, b) if (is.null(a)) b else a

#' Render a dashboard spec as a self-contained, live, interactive HTML fragment,
#' mirroring the server's own dashboard view (engine CSS/JS + dashboards UMD +
#' CanvasXpressDashboards.renderDashboard).
#' @param spec The dashboard spec (an R list).
#' @param engine_base Origin serving the engine + dashboards bundle.
#' @param width,height CSS size of the dashboard container.
#' @param file Optional path to also write the HTML to.
#' @return An \code{htmltools::browsable} object (prints to the Viewer).
#' @noRd
.cx_render_spec <- function(spec, engine_base = .CX_ENGINE_BASE,
                            width = "100%", height = "960px", file = NULL) {
    spec_json <- jsonlite::toJSON(spec, auto_unbox = TRUE, null = "null",
                                  na = "null")
    base <- sub("/$", "", engine_base)
    id <- paste0("cxd-", as.integer(stats::runif(1, 1, 1e8)))
    js <- sprintf(paste0(
        "(function(){var spec=%s;function draw(){",
        "if(typeof CanvasXpressDashboards==='undefined'||",
        "typeof CanvasXpressDashboards.renderDashboard!=='function'){",
        "setTimeout(draw,50);return;}",
        "CanvasXpressDashboards.renderDashboard(spec,'%s');}draw();})();"),
        spec_json, id)
    tags <- htmltools::tagList(
        htmltools::tags$link(rel = "stylesheet",
                             href = paste0(base, "/dist/canvasXpress.css")),
        htmltools::tags$script(src = paste0(base, "/dist/canvasXpress.min.js")),
        htmltools::tags$script(
            src = paste0(base, "/dashboards/canvasxpress-dashboards.umd.js")),
        htmltools::tags$div(id = id,
                            style = sprintf("width:%s;min-height:%s;",
                                            width, height)),
        htmltools::tags$script(htmltools::HTML(js)))
    page <- htmltools::browsable(tags)
    if (!is.null(file)) {
        htmltools::save_html(tags, file = file)
    }
    page
}

#' Create a CanvasXpress dashboard from a plain-English prompt
#'
#' Builds a whole linked CanvasXpress dashboard from a natural-language prompt by
#' calling a \href{https://github.com/neuhausi/canvasxpress-mcp}{canvasxpress-mcp}
#' server (the public \url{https://www.canvasxpress.org} server by default). No
#' large-language-model runs in R and no API key is required: the server holds
#' the key and does the interpretation, so any user can call this against the
#' production server.
#'
#' Two ways to build:
#' \itemize{
#'   \item \strong{Whole dashboard from a dataset} (default): the server builds a
#'     filter panel plus the charts the data calls for, all bound to the one
#'     dataset so a selection in one panel selects the same rows in the others.
#'     Deterministic and instant.
#'   \item \strong{Chart-by-chart} (pass \code{charts}): the server's built-in LLM
#'     turns each chart description into a chart, and the charts are composed into
#'     one cross-linked dashboard.
#' }
#'
#' The returned dashboard renders locally as a live, interactive dashboard (in
#' the RStudio Viewer, a browser, or a knitr/Quarto document). With
#' \code{publish = TRUE} the spec is also saved to the dashboards app on the
#' server and an \code{open_url} to open it there is returned (this writes to the
#' server's dashboards install and requires that install to be configured).
#'
#' @param prompt Plain-English request, e.g.
#'   \code{"create a dashboard with the penguins dataset"}. When \code{data} is
#'   NULL, a bundled dataset named in the prompt (penguins, iris, mtcars) is used.
#' @param data Optional \code{data.frame} to build the dashboard from, instead of
#'   a bundled dataset. Numeric columns become measures, the rest factors.
#' @param charts Optional character vector of chart descriptions (or one string
#'   describing several charts, split on newlines/semicolons/"plus"/"also"). When
#'   given, the chart-by-chart LLM path is used instead of the whole-dashboard
#'   path.
#' @param title Optional dashboard title (default: the template's name).
#' @param theme Optional \code{"light"}, \code{"dark"} or \code{"auto"}.
#' @param columns Chart panels per row for the chart-by-chart path (1-4,
#'   default 2).
#' @param server Base URL of the canvasxpress-mcp server (default
#'   \url{https://www.canvasxpress.org}; override with the \code{CX_MCP_SERVER}
#'   environment variable).
#' @param token Optional bearer token for an authenticated server (default: the
#'   \code{CX_MCP_TOKEN} environment variable).
#' @param render Render the dashboard locally? Default TRUE. The rendered widget
#'   is returned as \code{$widget} and prints to the Viewer.
#' @param publish Also save the dashboard to the server's dashboards app and
#'   return a link to open it there? Default FALSE (publishing writes to the
#'   server).
#' @param visibility When \code{publish = TRUE}: \code{"private"} (default; opens
#'   in the Builder for the server account), \code{"auth"} (any signed-in viewer)
#'   or \code{"public"} (anyone with the link; mints a share link).
#' @param engine_base Origin serving the engine + dashboards bundle for the local
#'   render (default \url{https://www.canvasxpress.org}).
#' @param width,height CSS size of the rendered dashboard container (defaults
#'   \code{"100\%"} and \code{"960px"}).
#' @param file Optional path to also write the rendered HTML to.
#'
#' @return Invisibly, a list with \code{spec} (the dashboard spec), \code{summary}
#'   (what the server built), \code{widget} (the rendered dashboard, or NULL when
#'   \code{render = FALSE}), and, when \code{publish = TRUE}, \code{open_url} /
#'   \code{share_url} (links to open the dashboard on the server, or NULL with a
#'   warning when the server's dashboards app is not configured for publishing).
#'
#' @examples
#' \dontrun{
#'   # Whole dashboard from a bundled dataset
#'   cx_dashboard("create a dashboard with the penguins dataset")
#'
#'   # From your own data.frame
#'   cx_dashboard("dashboard of this", data = iris)
#'
#'   # Chart-by-chart via the server LLM, then a public link on the website
#'   cx_dashboard("penguins",
#'                charts = c("scatter of flipper length vs body mass by species",
#'                           "boxplot of body mass by island"),
#'                publish = TRUE, visibility = "public")
#' }
#'
#' @export
cx_dashboard <- function(prompt,
                         data = NULL,
                         charts = NULL,
                         title = NULL,
                         theme = NULL,
                         columns = 2,
                         server = Sys.getenv("CX_MCP_SERVER", .CX_MCP_SERVER),
                         token = Sys.getenv("CX_MCP_TOKEN", ""),
                         render = TRUE,
                         publish = FALSE,
                         visibility = c("private", "auth", "public"),
                         engine_base = .CX_ENGINE_BASE,
                         width = "100%",
                         height = "960px",
                         file = NULL) {
    for (pkg in c("httr", "jsonlite", "htmltools")) {
        if (!requireNamespace(pkg, quietly = TRUE)) {
            stop(sprintf("Package '%s' is required for cx_dashboard().", pkg),
                 call. = FALSE)
        }
    }
    if (!is.character(prompt) || length(prompt) != 1L || !nzchar(prompt)) {
        stop("`prompt` must be a single non-empty string.", call. = FALSE)
    }
    if (!is.null(data) && !is.data.frame(data)) {
        stop("`data` must be a data.frame or NULL.", call. = FALSE)
    }
    visibility <- match.arg(visibility)
    token <- if (nzchar(token)) token else NULL

    built <- if (!is.null(charts)) {
        .cx_dashboard_charts(prompt, data, charts, title, theme, columns,
                             server, token)
    } else {
        .cx_dashboard_suggest(prompt, data, title, theme, server, token)
    }
    spec <- built$spec

    out <- list(spec = spec, summary = built$summary, widget = NULL,
                open_url = NULL, share_url = NULL)

    if (isTRUE(publish)) {
        resp <- .cx_mcp_post(server, "/call/publish_canvasxpress_dashboard",
                             list(spec = spec, visibility = visibility),
                             token = token)
        res <- resp$result %||% resp
        if (isTRUE(res$published)) {
            out$open_url <- res$open_url %||% res$builder_url
            out$share_url <- res$share_url
            message(sprintf("Published to the dashboards app: %s",
                            out$share_url %||% out$open_url))
        } else {
            errs <- if (!is.null(res$errors)) {
                paste(unlist(res$errors), collapse = "; ")
            } else {
                res$error %||% resp$error %||% "unknown error"
            }
            warning("Could not publish the dashboard (the server's dashboards ",
                    "app may not be configured for publishing): ", errs,
                    call. = FALSE)
        }
    }

    if (isTRUE(render)) {
        out$widget <- .cx_render_spec(spec, engine_base = engine_base,
                                      width = width, height = height, file = file)
        print(out$widget)
    }

    invisible(out)
}
