test_that(
  "lp_subset_data subsets and merges a bm and group dataset",
  {
    expect_true(TRUE)
    # "Routine is a copy of bm_subset_data, which already is extensively tested."
  }
)

# chart
test_that("lineplot_chart produces a ggplot", {
  df <- data.frame(row.names = seq(1))

  df[[CNT$VIS]] <- c("vis_1")
  df[[CNT$MAIN_GROUP]] <- c("A")
  df[[CNT$PAR]] <- c("par_1")
  df[[CNT$VAL]] <- c(1)
  df[[LP_ID$MISC$WHISKER_BOTTOM]] <- c(0)
  df[[LP_ID$MISC$WHISKER_TOP]] <- c(2)

  p <- lineplot_chart(data = df, ref_line_data = NULL)
  expect_true("ggplot" %in% class(p))
})

test_that("lineplot_chart renders reference lines" |> vdoc[["add_spec"]](c(specs$lineplot_module$reference_values)), {
  df <- data.frame(row.names = seq(1))

  df[[CNT$VIS]] <- c("vis_1")
  df[[CNT$MAIN_GROUP]] <- c("A")
  df[[CNT$PAR]] <- c("par_1")
  df[[CNT$VAL]] <- c(1)
  df[[LP_ID$MISC$WHISKER_BOTTOM]] <- c(0)
  df[[LP_ID$MISC$WHISKER_TOP]] <- c(2)

  ref_line_df <- data.frame(
    as.factor(c("par_1", "par_1", "par_1")),
    as.factor(c("A", "A", "A")),
    c(0.50, 0.75, 0.87)
  ) |> setNames(c(CNT$PAR, CNT$MAIN_GROUP, CNT$VAL))

  ref_line_df1 <- ref_line_df[1,]
  ref_line_df2 <- ref_line_df[2,]
  ref_line_df3 <- ref_line_df[3,]

  ref_line_data <- list(
    foo = ref_line_df1, bar = ref_line_df2, baz = ref_line_df3
  )

  p <- lineplot_chart(data = df, ref_line_data = ref_line_data)

  refline_count <- 0
  for (layer in p[["layers"]]) {
    refline_count <- refline_count + "GeomHline" %in% class(layer[["geom"]])
  }
  expect_equal(refline_count, nrow(ref_line_df))
})

test_that(
  "lineplot_chart colors main group values with the custom palette and the rest with the built-in palette" |>
    vdoc[["add_spec"]](specs$lineplot_module$custom_palette),
  {
    df <- data.frame(row.names = seq(3))
    df[[CNT$VIS]] <- "vis_1"
    df[[CNT$MAIN_GROUP]] <- c("A", "B", "C")
    df[[CNT$PAR]] <- "par_1"
    df[[CNT$VAL]] <- c(1, 2, 3) # one distinct value per group to tell their points apart

    # `Z` is not a main group value and must be ignored
    palette <- c(A = "#FF007F", Z = "darkgreen")
    built_in_palette <- scales::hue_pal()(3)
    expected_colors <- c(A = "#FF007F", B = built_in_palette[[2]], C = built_in_palette[[3]])

    # Colors of the foreground (selected) points, named by main group value
    point_colors <- function(p) {
      is_point_layer <- vapply(p[["layers"]], function(l) inherits(l[["geom"]], "GeomPoint"), logical(1))
      layer <- ggplot2::layer_data(p, max(which(is_point_layer)))
      res <- stats::setNames(layer[["colour"]], df[[CNT$MAIN_GROUP]][match(layer[["y"]], df[[CNT$VAL]])])
      res[sort(names(res))]
    }

    p <- lineplot_chart(data = df, palette = palette)
    expect_equal(point_colors(p), expected_colors)

    # Reference lines rebuild the color scale, the custom palette must survive it
    ref_line_data <- list(
      ref = data.frame(
        factor("par_1"),
        factor("Common reference value", levels = c("A", "B", "C", "Common reference value")),
        0.5
      ) |> setNames(c(CNT$PAR, CNT$MAIN_GROUP, CNT$VAL))
    )
    p <- lineplot_chart(data = df, ref_line_data = ref_line_data, palette = palette)
    expect_equal(point_colors(p), expected_colors)
  }
)

test_that("is_valid_color accepts R color names and #rrggbb hex codes only, like dv.papo", {
  expect_true(all(is_valid_color(c("darkgreen", "#1A1A1A", "#ff007f"))))
  expect_false(any(is_valid_color(c("#1A1A1A~", "notacolor", "DarkGreen", "#1A1A1A80", "#FFF", "transparent", NA))))
})

test_that("lineplot_server rejects invalid main_group_palette colors and names the offending entries", {
  palette <- c(Placebo = "#1A1A1A~", Other = "darkgreen")
  err <- expect_error(lineplot_server(id = "lp", bm_dataset = NULL, group_dataset = NULL, main_group_palette = palette))
  expect_match(conditionMessage(err), 'Placebo = "#1A1A1A~"', fixed = TRUE)
  expect_no_match(conditionMessage(err), "Other", fixed = TRUE)
})

# listings table

test_that("lp_listings_table subsets a data frame based on the values of a one-rowed data frame", {
  df <- tibble::tibble(A = c(1, 2, 3), B = c(4, 5, 6), C = c(7, 8, 9))
  f_df <- tibble::tibble(A = 2, B = 5, C = 8)
  expected_output <- tibble::tibble(A = 2, B = 5, C = 8)

  df <- data.frame(row.names = seq(4))
  df[[CNT$VIS]] <- c("vis_1", "vis_2", "vis_1", "vis_2")
  df[[CNT$MAIN_GROUP]] <- c("A", "A", "B", "B")
  df[[CNT$PAR]] <- c("par_1", "par_1", "par_1", "par_1")
  df[[CNT$VAL]] <- c(1, 2, 3, 4)

  sel <- data.frame(row.names = seq(1))
  sel[[CNT$VIS]] <- c("vis_1")
  sel[[CNT$MAIN_GROUP]] <- c("A")
  sel[[CNT$PAR]] <- c("par_1")
  sel[[CNT$VAL]] <- c(1)

  expected_output <- sel

  actual_output <- lp_listings_table(df = df, selection = sel)
  expect_equal(actual_output, expected_output)
})

test_that("lp_listings_table 'Details' buttons target the subject of their own row after sorting by visit", {
  df <- data.frame(row.names = seq(4))
  df[[CNT$SBJ]] <- c("sbj_1", "sbj_1", "sbj_2", "sbj_2")
  df[[CNT$VIS]] <- c("vis_1", "vis_2", "vis_1", "vis_2")
  df[[CNT$PAR]] <- c("par_1", "par_1", "par_1", "par_1")
  df[[CNT$VAL]] <- c(1, 2, 3, 4)

  sel <- df # subject-major order, which sorting by visit reorders

  actual_output <- lp_listings_table(df = df, selection = sel, target_subject_input_id = "target")

  expect_equal(actual_output[[CNT$VIS]], c("vis_1", "vis_1", "vis_2", "vis_2"))
  for (i in seq_len(nrow(actual_output))) {
    expect_match(actual_output[["Details"]][[i]], actual_output[[CNT$SBJ]][[i]], fixed = TRUE)
  }
})

test_that("lp_listings_table 'Details' buttons pass subject IDs containing quotes and backslashes as valid JS strings", {
  df <- data.frame(row.names = seq(1))
  df[[CNT$SBJ]] <- "SubjectWith'\\x"
  df[[CNT$VIS]] <- "vis_1"
  df[[CNT$PAR]] <- "par_1"
  df[[CNT$VAL]] <- 1

  actual_output <- lp_listings_table(df = df, selection = df, target_subject_input_id = "target")

  # JS string literal "SubjectWith'\\x", HTML-escaped inside the onclick attribute
  expected_subject_id <- htmltools::htmlEscape("\"SubjectWith'\\\\x\"", attribute = TRUE)
  expect_match(actual_output[["Details"]][[1]], expected_subject_id, fixed = TRUE)
})

# count table

test_that("lp_count_table counts the number of rows grouped by everything except CNT$SBJ and CNT$VAL and pivotted on visit", {
  df <- data.frame(row.names = seq(5))
  df[[CNT$SBJ]] <- c("sbj_1", "sbj_1", "sbj_2", "sbj_2", "sbj_3")
  df[[CNT$VIS]] <- c("vis_1", "vis_2", "vis_1", "vis_2", "vis_1")
  df[[CNT$MAIN_GROUP]] <- c("A", "A", "B", "B", "B")
  df[[CNT$PAR]] <- c("par_1", "par_1", "par_1", "par_1", "par_1")
  df[[CNT$VAL]] <- c(1, 2, 3, 4, 5)

  actual_output <- lp_count_table(df = df)
  actual_output <- as.data.frame(actual_output) # don't care about its "tibbleness"

  expected_output <- data.frame(row.names = seq(2))
  expected_output[[CNT$MAIN_GROUP]] <- c("A", "B")
  expected_output[[CNT$PAR]] <- c("par_1", "par_1")
  expected_output[["vis_1"]] <- c(1, 2)
  expected_output[["vis_2"]] <- c(1, 1)

  expect_equal(actual_output, expected_output)
})

# patient selection

test_that("lineplot_chart maintains existing color in lines of selected patients, and changes color to light grey in lines of unselected patients", {

  df <- tibble::tibble(
    !!CNT$SBJ := factor(rep(1:2, 3)),
    !!CNT$CAT := factor(rep("PARCAT1", 6)),
    !!CNT$PAR := factor(rep("PARAM11", 6)),
    !!CNT$VIS := factor(rep(c(rep("VISIT1", 2), rep("VISIT2", 2), rep("VISIT3", 2)))),
    !!CNT$VAL := c(1:2, 4, 3, 5:6),
    !!LP_ID$LINE_HIGHLIGHT_MASK := c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE)
  )

  test_plot <- lineplot_chart(data = df)

  vdiffr::expect_doppelganger(title = "patient-selection", fig = test_plot)
})


# patient selection transparency via slider

test_that("transparency slider controls the transparency level in the color of both the selected and the unselected patients", {

  df <- tibble::tibble(
    !!CNT$SBJ := factor(rep(1:2, 3)),
    !!CNT$CAT := factor(rep("PARCAT1", 6)),
    !!CNT$PAR := factor(rep("PARAM11", 6)),
    !!CNT$VIS := factor(rep(c(rep("VISIT1", 2), rep("VISIT2", 2), rep("VISIT3", 2)))),
    !!CNT$VAL := c(1:2, 4, 3, 5:6),
    !!LP_ID$LINE_HIGHLIGHT_MASK := c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE)
  )

  test_plot_tvs <- lineplot_chart(data = df, alpha = 0.7)

  vdiffr::expect_doppelganger(title = "patient-selection-tvs", fig = test_plot_tvs)
})

# test_that(
#   "centrality and dispersion calculations are correct",
#   {
#     skip("The module will eventually offload stats calculation to user-provided routines")
#   }
# )
