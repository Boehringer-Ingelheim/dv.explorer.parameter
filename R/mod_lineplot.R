# LINEPLOT
LP_ID <- poc(
  PAR_BUTTON = "par_button",
  GRP_BUTTON = "grp_button",
  VIS_BUTTON = "vis_button",
  PAR = "par",
  PAR_VALUE_TRANSFORM = "par_value",
  PAR_VISIT_COL = "par_visit_col",
  PAR_VISIT = "par_visit",
  ANLFL_FILTER = "anlfl_filter",
  VISIT_VAR_SELECTOR_RENDERUI = "visit_var_selector_renderui",
  TWEAKS_BUTTON = "tweaks_button",
  PLOT_BUTTON = "plot_button",
  PLOT_CENTRALITY_AND_DISPERSION = "plot_centrality_and_dispersion",
  TITLE_RENDERUI = "title_renderui",
  CHART_RENDERUI = "chart_renderui",
  CHART = "chart",
  TAB_TABLES = "tab_tables",
  SUBJECT_LISTING = "table_listing",
  COUNT_LISTING = "table_count",
  SUMMARY_LISTING = "table_summary",
  CHART_CLICK = "click",
  CHART_BRUSH = "brush",
  MAIN_GRP = "main_group",
  SUB_GRP = "sub_group",
  MISC = poc(
    WHISKER_BOTTOM = "whisker_bottom",
    WHISKER_TOP = "whisker_top",
    DODGE_WIDTH = 0.5, # TODO? Dehardcode
    ERROR_BAR_WIDTH = 0.5
  ),
  TWEAK_TRANSPARENCY = "transparency",
  TWEAK_Y_AXIS_PROJECTION = "y_axis_projection",
  SHOW_ALL_REFERENCE_VALUES = "show_all_reference_values",
  SELECTED_SUBJECT = "selected_subject",
  LINE_HIGHLIGHT_MASK = "line_highlight_mask",
  OVERLAP_WARNING = "overlap_warning"
)

LP_MSG <- poc(
  LABEL = poc(
    PAR_BUTTON = "Parameter",
    VIS_BUTTON = "Visit",
    PAR = "Parameter",
    CAT = "Category",
    PAR_VALUE_TRANSFORM = "Value and transform",
    PAR_VISIT_COL = "Visit variable",
    PAR_VISIT = "Visits",
    ANLFL_FILTER = "Analysis Flag Filter",
    GRP_BUTTON = "Grouping",
    PLOT_BUTTON = "Plot type",
    MAIN_GRP = "Group",
    SUB_GRP = "Subgroup",
    PAGE_GRP = "Page Group",
    OTHER_BUTTON = "Other",
    TABLE_CORRELATION_LISTING = "Correlation Listing",
    SUBJECT_LISTING = "Subject-level listing",
    COUNT_LISTING = "Data Count",
    SUMMARY_LISTING = "Summary listing",
    TABLE_SIGNIFICANCE = "Data Significance",
    TWEAK_TRANSPARENCY = "Transparency",
    SHOW_ALL_REFERENCE_VALUES = "Show all reference values"
  ),
  VALIDATE = poc(
    NO_CAT_SEL = "Select a category",
    NO_PAR_SEL = " Select a parameter",
    NO_VALUE_SEL = "Value selection does not exist",
    UKNOWN_VALUE_SEL = "Select a value",
    NO_VISIT_SEL = "Select a visit",
    NO_MAIN_GROUP_SEL = "Select a group",
    NO_SUB_GROUP_SEL = "(Subgroup) Select a group",
    NO_PAGE_GROUP_SEL = "(Page group) Select a group",
    BM_TOO_MANY_ROWS = "(Biomarker) The selection returns more than 1 row per subject and cannot be plotted",
    GROUP_TOO_MANY_ROWS = "(Group) The selection returns more than 1 row per subject and cannot be plotted",
    GROUP_COL_REPEATED = "(Group) Selected group is already a column in resp or pred datasets",
    NOT_INVARIANT_N_SBJ = "The number of subjects differ between datasets",
    NO_ROWS = "Current selection returns 0 rows",
    NON_POS_SIZE = "Figure size must be positive",
    X_COL_METRICS_NOT_IN_DS = "The selected column for the metrics X axis does not exist in the metrics dataset",
    N_SUBJECT_EMPTY_RESPONSES = function(x) {
      paste(x, "subjects with empty responses!")
    }
  )
)

LP_CNT <- poc(
  PLOT_TYPE_SUBJECT_LEVEL = "Subject-level",
  CENTRALITY = "centrality",
  DISPERSION = "dispersion",
  SINGLE_PLOT_HEIGHT_PX = 600,
  MULTI_PLOT_HEIGHT_PX = 400
)

# Changes from the original:
# - Transform/val now specified through columns on the dataset
# - Group filtering should be done through global filter
# TODO:
# - More pleasant facet strips?

# UI and server functions

#' Lineplot UI function
#' @inheritParams lineplot_server
#' @keywords developers
#' @export
lineplot_UI <- function(id) {
  # UI ----
  ns <- shiny::NS(id)

  table_heading <- shiny::uiOutput(outputId = ns(LP_ID$TITLE_RENDERUI))

  # Charts and tables ----

  chart <- shiny::uiOutput(outputId = ns(LP_ID$CHART_RENDERUI))

  tables <- shiny::tabsetPanel(
    id = ns(LP_ID$TAB_TABLES),
    shiny::tabPanel(
      LP_MSG$LABEL$SUBJECT_LISTING,
      shiny::br(),
      DT::DTOutput(ns(LP_ID$SUBJECT_LISTING))
    ),
    shiny::tabPanel(
      LP_MSG$LABEL$SUMMARY_LISTING,
      shiny::br(),
      DT::DTOutput(ns(LP_ID$SUMMARY_LISTING))
    ),
    shiny::tabPanel(
      LP_MSG$LABEL$COUNT_LISTING,
      shiny::br(),
      DT::DTOutput(ns(LP_ID$COUNT_LISTING))
    )
  )

  # main_ui ----

  main_ui <- shiny::tagList(fontawesome::fa_html_dependency(), table_heading, chart, tables)

  if (..__is_db()) {
    ..__db_UI(ns("debug"), main_ui, stacked = TRUE) # Debugging
  } else {
    main_ui
  }
}

# This function is a companion to lineplot chart
# It helps populate the LP_ID$LINE_HIGHLIGHT_MASK column with TRUE/FALSE depending on
# the grouping variables present in selected points
lp_selected_line_mask <- function(data, selected_points) {
  res <- FALSE
  grouping_vars <- intersect(c(CNT$SBJ, CNT$MAIN_GROUP, CNT$SUB_GROUP), names(selected_points))
  if (length(grouping_vars) > 0) {
    res <- !is.na(match(data.frame(t(data[grouping_vars])), data.frame(t(selected_points[grouping_vars]))))
  }
  res
}

lineplot_chart <- function(data, title = NULL, ref_line_data = NULL, log_project_y_axis = FALSE, time_var_is_cdisc = FALSE,
                           alpha = 1, palette = NULL) {
  trace_grp1 <- CNT$PAR
  if (CNT$MAIN_GROUP %in% names(data)) trace_grp1 <- CNT$MAIN_GROUP
  if (CNT$SBJ %in% names(data)) trace_grp1 <- CNT$SBJ

  unselected_color <- "grey85"
  # Custom color palette (mimics R original and adds `unselected_color` on top)
  if (CNT$MAIN_GROUP %in% names(data)) {
    # TODO: Leave only `levels` option once adoption of dv.manager 2.1.10 is widespread
    #       That version maps all character columns to factor
    main_group_unique_vals <- unique(data[[CNT$MAIN_GROUP]])
    if (is.factor(data[[CNT$MAIN_GROUP]])) main_group_unique_vals <- levels(data[[CNT$MAIN_GROUP]])

    color_palette <- c(scales::hue_pal()(length(main_group_unique_vals)), unselected_color)
    names(color_palette) <- c(main_group_unique_vals, unselected_color)

    custom_vals <- intersect(names(palette), main_group_unique_vals)
    color_palette[custom_vals] <- palette[custom_vals]
  }else {
    color_palette <- unselected_color
  }

  trace_grp2 <- NULL
  if (CNT$SUB_GROUP %in% names(data)) trace_grp2 <- CNT$SUB_GROUP

  original_numeric_x_labels <- sort(unique(data[[CNT$VIS]]))
  if (is.numeric(data[[CNT$VIS]]) && isTRUE(time_var_is_cdisc)) {
    data[[CNT$VIS]] <- CD$from_CDISC_days(data[[CNT$VIS]])
  }

  x_label <- get_lbl_robust(data, CNT$VIS)
  y_label <- get_lbl_robust(data, CNT$VAL)

  plot_aesthetic <- ggplot2::aes(
    x = .data[[CNT$VIS]], y = .data[[CNT$VAL]],
    group = .data[[trace_grp1]]
  )

  # Highlight whole lines containing any point tagged as "to highlight"
  # If no highlight column is provided, add one set to FALSE
  matching_rows <- data.frame()
  if (LP_ID$LINE_HIGHLIGHT_MASK %in% names(data)) {
    matching_rows <- data[data[[LP_ID$LINE_HIGHLIGHT_MASK]], ]
  }
  data[[LP_ID$LINE_HIGHLIGHT_MASK]] <- lp_selected_line_mask(data, matching_rows)

  if (CNT$MAIN_GROUP %in% names(data)) {
    plot_aesthetic <- utils::modifyList(
      plot_aesthetic,
      ggplot2::aes(
        color = .data[[CNT$MAIN_GROUP]]
      )
    )
  }

  if (CNT$SUB_GROUP %in% names(data)) {
    plot_aesthetic <- utils::modifyList(
      plot_aesthetic,
      ggplot2::aes(
        linetype = .data[[CNT$SUB_GROUP]]
      )
    )
  }

  if (!is.null(trace_grp2)) {
    plot_aesthetic <- utils::modifyList(
      plot_aesthetic,
      ggplot2::aes(
        group = interaction(.data[[trace_grp1]], .data[[trace_grp2]])
      )
    )
  }

  draw_whiskers <- LP_ID$MISC$WHISKER_BOTTOM %in% names(data)

  dodge_width <- 0
  if (draw_whiskers) {
    dodge_width <- LP_ID$MISC$DODGE_WIDTH
  }

  # Separate data to selected and unselected
  if (any(data[[LP_ID$LINE_HIGHLIGHT_MASK]])) {
    data_selected <- data[data[[LP_ID$LINE_HIGHLIGHT_MASK]], ]
    data_unselected <- data[!data[[LP_ID$LINE_HIGHLIGHT_MASK]], ]
  } else {
    data_selected <- data
    data_unselected <- data[0, ]
  }

  fig <- ggplot2::ggplot(data = data, mapping = plot_aesthetic) +
    ggplot2::geom_line(
      data = data_unselected,
      linewidth = 1.1, # more readable for stippled lines
      ggplot2::aes(color = unselected_color), alpha = alpha,
      position = ggplot2::position_dodge(width = dodge_width)
    ) +
    ggplot2::geom_point(
      data = data_unselected,
      size = 3,
      ggplot2::aes(color = unselected_color), alpha = alpha,
      position = ggplot2::position_dodge(width = dodge_width),
    ) +
    ggplot2::xlab(x_label) +
    ggplot2::ylab(y_label) +
    ggplot2::labs(color = NULL, linetype = NULL) +
    ggplot2::theme_bw() +
    ggplot2::theme(
      plot.title = ggplot2::element_text(hjust = 0.5, size = STYLE$PLOT_TITLE_SIZE),
      axis.title = ggplot2::element_text(size = STYLE$AXIS_TITLE_SIZE),
      axis.text.x = ggplot2::element_text(angle = 15, size = STYLE$AXIS_TEXT_SIZE, hjust = 1),
      axis.text.y = ggplot2::element_text(size = STYLE$AXIS_TEXT_SIZE),
      strip.text.x = ggplot2::element_text(size = STYLE$STRIP_TEXT_SIZE),
      strip.text.y = ggplot2::element_text(size = STYLE$STRIP_TEXT_SIZE)
    ) +
    ggplot2::guides(
      color = ggplot2::guide_legend(override.aes = list(alpha = 1)),
      alpha = "none" # Excludes LINE_HIGHLIGHT_MASK column from the legend, because posit grammars are very intuitive
    )

  # Ensure that data for selected subjects are displayed using their existing color always, when grouping variables are used
  fig <- fig + ggplot2::scale_color_manual(
    values = color_palette,
    breaks = setdiff(names(color_palette), unselected_color)
  )
  if (!(CNT$MAIN_GROUP %in% names(data))) fig <- fig + ggplot2::guides(color = "none")

  # Add the selected lines so they appear in the foreground
  fig <- fig +
    ggplot2::geom_line(
      data = data_selected,
      linewidth = 1.1,
      position = ggplot2::position_dodge(width = dodge_width),
      alpha = alpha
    ) +
    ggplot2::geom_point(
      data = data_selected,
      size = 3,
      position = ggplot2::position_dodge(width = dodge_width),
      alpha = alpha
    )

  # Ticks for continuous time variable
  if (is.numeric(data[[CNT$VIS]])) {
    fig <- fig + ggplot2::scale_x_continuous(
      breaks = sort(unique(data[[CNT$VIS]])),
      minor_breaks = NULL,
      labels = original_numeric_x_labels
    )
  } else {
    fig <- fig + ggplot2::scale_x_discrete(drop = FALSE)
  }

  # Error bars
  if (draw_whiskers) {
    errorbar_aesthetic <- ggplot2::aes(
      ymin = .data[[LP_ID$MISC$WHISKER_BOTTOM]],
      ymax = .data[[LP_ID$MISC$WHISKER_TOP]]
    )
    fig <- fig + ggplot2::geom_errorbar(
      mapping = errorbar_aesthetic,
      width = LP_ID$MISC$ERROR_BAR_WIDTH,
      position = ggplot2::position_dodge(width = dodge_width)
    )
  }

  # Reference lines
  for (entry_name in names(ref_line_data)){
    fig <- local({ # local because of NSE symbol capture
      ref_line_var_data <- ref_line_data[[entry_name]]

      label_col_name <- paste0(CNT$VAL, "_label")
      ref_line_var_data[[label_col_name]] <- entry_name
      colors <- ref_line_var_data[[CNT$MAIN_GROUP]]

      args <- list(
        data = ref_line_var_data,
        ggplot2::aes(
          yintercept = .data[[CNT$VAL]],
          linetype = .data[[label_col_name]],
          color = colors
        )
      )

      fig <- fig + do.call(ggplot2::geom_hline, args)
      return(fig)
    })
  }

  if (length(ref_line_data)) {
    # extra black level to indicate a reference line common to all groups
    # https://web.archive.org/web/20250130090454/https://ggplot2.tidyverse.org/reference/scale_manual.html says
    # "It's recommended to use a named vector"
    # (miguel) I can confirm that the colors sometimes come out wrong when there is a large level count (255).
    extra_levels <- setdiff(levels(ref_line_data[[1]][[CNT$MAIN_GROUP]]), names(color_palette))

    merged_palette <- c(color_palette, stats::setNames(rep("#000000", length(extra_levels)), extra_levels))
    fig <- fig +
      ggplot2::scale_color_manual(
        values = merged_palette,
        breaks = setdiff(names(merged_palette), unselected_color)
      )
  }

  fig <- fig + ggplot2::ggtitle(title)

  # Facetting
  fig <- fig + ggplot2::facet_grid(
    rows = ggplot2::vars(.data[[CNT$PAR]]),
    scales = "free_y"
  )

  # Optional log projection
  if (isTRUE(log_project_y_axis)) {
    # we use the deprecated `trans` argument instead of `transform`
    # because the latter is only supported in ggplot2 >= 3.5.0
    fig <- fig + ggplot2::scale_y_continuous(trans = pseudo_log_projection(base = 10))
  }
  # NOTE: Hook to generate documentation screenshots
  # ggplot2::ggsave("/tmp/ggplot.png", plot = fig, width = 2000, height = 1200, unit = "px") # nolint

  fig
}

lp_listings_table <- function(df, selection, target_subject_input_id = NULL) {
  checkmate::assert_data_frame(selection, min.rows = 1)
  checkmate::check_subset(c(CNT$PAR, CNT$VIS), names(selection))

  columns_to_remove <- c(CNT$VAL, setdiff(names(selection), names(df)))
  selection <- selection[setdiff(names(selection), columns_to_remove)]

  result <- dplyr::left_join(selection, df, by = names(selection))

  visit_order <- order(result[[CNT$VIS]])
  result <- result[visit_order, ]

  labels <- get_lbls_robust(df)
  labels <- stats::setNames(make.unique(unlist(labels)), names(labels))
  labels[labels == ""] <- ".0" # make.unique will miss empty labels, so we special-case them
  result <- rename_with_list(result, labels)

  if (!is.null(target_subject_input_id) && CNT$SBJ %in% names(selection)) {
    # Read subject IDs after sorting (so they match the row order) and before renaming (which changes the column name)
    subject_ids <- result[[CNT$SBJ]]
    
    col <- "Details"
    result[[col]] <- ""
    # TODO: vectorize
    for (i in seq_len(nrow(result))) {
      subject_id <- subject_ids[[i]]
      result[col][i, ] <- as.character(shiny::tags[["button"]](
        class = "",
        shiny::icon("address-card"),
        onclick = sprintf(
          "Shiny.setInputValue('%s', %s, {priority:'event'});",
          target_subject_input_id, js_string_literal(subject_id)
        )
      ))
    }
  }

  result
}

lp_summary_listing <- function(selection) {
  target_cols <- c(
    CNT$VIS, CNT$MAIN_GROUP, CNT$SUB_GROUP, CNT$CAT, CNT$PAR, CNT$VAL,
    LP_ID$MISC$WHISKER_BOTTOM, LP_ID$MISC$WHISKER_TOP
  )

  present_cols <- names(selection)
  table_cols <- intersect(target_cols, present_cols)

  result <- selection[table_cols]

  result
}

lp_count_table <- function(df) {
  group_cols <- setdiff(names(df), c(CNT$SBJ, CNT$VAL))
  df <- dplyr::group_by(df, dplyr::across(dplyr::all_of(group_cols))) |> dplyr::count(name = "n")
  df <- tidyr::pivot_wider(df, names_from = CNT$VIS, values_from = "n", values_fill = 0)
  df <- dplyr::ungroup(df)

  labels <- get_lbls_robust(df)
  labels <- stats::setNames(make.unique(unlist(labels)), names(labels))
  labels[labels == ""] <- ".0"
  df <- rename_with_list(df, labels)
  df
}

# Light wrapper around bp_subset_data that allows for visit to be a numerical variable
lp_subset_data <- function(cat, cat_col, par, par_col, val_col, vis, vis_col,
                           group_vect, bm_ds, group_ds, subj_col, anlfl_col = NULL) {
  numerical_visit <- is.numeric(bm_ds[[vis_col]])
  if (numerical_visit) {
    attrs <- attributes(bm_ds[[vis_col]])
    bm_ds[[vis_col]] <- as.factor(bm_ds[[vis_col]])
  }
  res <- bp_subset_data(
    cat, cat_col, par, par_col, val_col, vis, vis_col,
    group_vect, bm_ds, group_ds, subj_col, anlfl_col = anlfl_col
  )
  if (numerical_visit) {
    res[[CNT$VIS]] <- as.numeric(as.character(res[[CNT$VIS]]))
    attributes(res[[CNT$VIS]]) <- attrs
  }
  return(res)
}

lp_ci <- function(x) {
  result <- NA
  ci_level <- 0.95
  if (dplyr::n() > 1) {
    se <- stats::sd(x, na.rm = TRUE) / sqrt(dplyr::n())
    multiplier <- stats::qt(ci_level / 2 + .5, dplyr::n() - 1)
    result <- se * multiplier
  }
  result
}

#' Default lineplot summary functions
#'
#' @name default_lineplot_functions
#'
NULL

#' @describeIn default_lineplot_functions Default mean functions
#' @export
lp_mean_summary_fns <- list(
  fn = function(x) base::mean(x, na.rm = TRUE),
  dispersion = list(
    # `No error bar` implicit
    `Standard deviation` = list(
      top = function(x) base::mean(x, na.rm = TRUE) + stats::sd(x, na.rm = TRUE),
      bottom = function(x) base::mean(x, na.rm = TRUE) - stats::sd(x, na.rm = TRUE)
    ),
    `Standard error` = list(
      top = function(x) base::mean(x, na.rm = TRUE) + stats::sd(x, na.rm = TRUE) / sqrt(dplyr::n()),
      bottom = function(x) base::mean(x, na.rm = TRUE) - stats::sd(x, na.rm = TRUE) / sqrt(dplyr::n())
    ),
    `CI 0.95` = list(
      top = function(x) base::mean(x, na.rm = TRUE) + lp_ci(x),
      bottom = function(x) base::mean(x, na.rm = TRUE) - lp_ci(x)
    )
  ),
  y_prefix = "Mean "
)

lp_quantile_type <- 2 # From original EBAS # TODO: Figure out if this is a user requirement
#' @describeIn default_lineplot_functions Default median functions
#' @export
lp_median_summary_fns <- list(
  fn = function(x) stats::median(x, na.rm = TRUE),
  dispersion = list(
    # `No error bar` implicit
    `Quartile` = list(
      top = function(x) stats::quantile(x, 0.75, type = lp_quantile_type, na.rm = TRUE),
      bottom = function(x) stats::quantile(x, 0.25, type = lp_quantile_type, na.rm = TRUE)
    ),
    `Median absolute deviation` = list(
      top = function(x) stats::median(x, na.rm = TRUE) + stats::mad(x, na.rm = TRUE),
      bottom = function(x) stats::median(x, na.rm = TRUE) - stats::mad(x, na.rm = TRUE)
    )
  ),
  y_prefix = "Median "
)

append_extra_vars <- function(left, right, right_extra_vars) {
  common_vars <- c(CNT$SBJ, CNT$CAT, CNT$PAR, CNT$VIS)
  right <- right[, c(common_vars, right_extra_vars)]
  res <- dplyr::left_join(left, right, by = common_vars)
  for (col in common_vars) attr(res[[col]], "label") <- attr(right[[col]], "label") # recover labels dropped by dplyr
  return(res)
}

generate_ref_line_data <- function(df, show_all_ref_vals) {
  checkmate::assert_subset(CNT$PAR, names(df))
  checkmate::assert_logical(show_all_ref_vals, len = 1)

  originally_grouped <- (CNT$MAIN_GROUP %in% names(df))

  # Introduce artificial grouping. It is removed from the result before exiting this function
  if (!originally_grouped) df[[CNT$MAIN_GROUP]] <- as.factor("Common reference value")

  # Introduce extra level to customize color of reference lines that would otherwise overlap
  df[[CNT$MAIN_GROUP]] <- factor(df[[CNT$MAIN_GROUP]],
                                 levels = union(levels(df[[CNT$MAIN_GROUP]]), "Common reference value"))
  if (show_all_ref_vals) { # Make all lines apply to all groups
    df[[CNT$MAIN_GROUP]] <- factor("Common reference value", levels = levels(df[[CNT$MAIN_GROUP]]))
  }

  common_vars <- c(CNT$PAR, CNT$MAIN_GROUP)
  ref_line_vars <- setdiff(names(df), common_vars)

  res <- list() # one data.frame per ref_line_var indicating which ref lines to draw for each parameter

  for (var in ref_line_vars){
    entry_name <- get_lbl_robust(df, var)
    if (show_all_ref_vals) entry_name <- paste0(entry_name, "\n(all ref. values)")
    var_df <- unique(df[c(common_vars, var)])
    names(var_df)[names(var_df) == var] <- CNT$VAL

    res[[entry_name]] <- var_df[FALSE, ] # data.frame without rows
    for (param in unique(df[[CNT$PAR]])){
      var_param_df <- var_df[var_df[[CNT$PAR]] == param, ]

      if (length(unique(var_param_df[[CNT$VAL]])) == 1) {
        # All groups share the same reference value so we group them as one
        row <- var_param_df[1, ]
        row[1, CNT$MAIN_GROUP] <- "Common reference value"
        res[[entry_name]] <- rbind(res[[entry_name]], row)
      } else if (show_all_ref_vals) {
        res[[entry_name]] <- rbind(res[[entry_name]], var_param_df)
      } else {
        # Collect all group levels with a single assigned reference value
        for (group in unique(var_param_df[[CNT$MAIN_GROUP]])){
          mask <- (var_param_df[[CNT$MAIN_GROUP]] == group)
          if (sum(mask) == 1) {
            res[[entry_name]] <- rbind(res[[entry_name]], var_param_df[mask, ])
          }
        }
      }
    }
    if (nrow(res[[entry_name]]) == 0) res[[entry_name]] <- NULL # Drop empty ref_line_vars
  }

  if (!originally_grouped) for (i in seq_along(res)) res[[i]][[CNT$MAIN_GROUP]] <- NULL

  return(res)
}

compute_overlap_of_ref_line_data <- function(ref_line_data) {
  overlap_info <- list()
  for (name in names(ref_line_data)){
    element <- ref_line_data[[name]]
    if (CNT$MAIN_GROUP %in% names(element)) {

      repeat_mask <- duplicated(element[c(CNT$PAR, CNT$VAL)])
      repeat_vals_per_par <- unique(element[c(CNT$PAR, CNT$VAL)][repeat_mask, ])

      for (i_row in seq_len(nrow(repeat_vals_per_par))){
        row <- repeat_vals_per_par[i_row, ]
        mask <- element[[CNT$PAR]] == row[[CNT$PAR]] & element[[CNT$VAL]] == row[[CNT$VAL]]
        repeat_groups <- element[mask, CNT$MAIN_GROUP]
        if (length(repeat_groups)) {
          overlap_info[[length(overlap_info) + 1]] <- list(parameter = row[[CNT$PAR]], value = row[[CNT$VAL]],
                                                           groups = repeat_groups)
        }
      }
    }
  }
  return(overlap_info)
}

#' Lineplot server function
#'
#' @param id Shiny ID `[character(1)]`
#'
#' @param bm_dataset `[data.frame()]`
#'
#' An ADBM-like dataset similar in structure to the one in
#' [this example](https://www.cdisc.org/kb/examples/adam-basic-data-structure-bds-using-paramcd-80288192),
#' with one record per subject per parameter per analysis visit.
#'
#' It should have, at least, the columns specified by the parameters `subjid_var`, `cat_var`,
#' `par_var`, `visit_vars` and `value_vars`.
#' The semantics of these columns are as described in the CDISC standard for variables
#' USUBJID, PARCAT, PARAM, AVISIT and AVAL, respectively.
#'
#' Optional columns specified by `ref_line_vars` should contain the same numeric value for all
#' records of the same parameter for any given subject.
#'
#' @param group_dataset `[data.frame()]`
#'
#' An ADSL-like dataset similar in structure to the one in
#' [this example](https://www.cdisc.org/kb/examples/adam-subject-level-analysis-adsl-dataset-80283806),
#' with one record per subject.
#'
#' It should contain, at least, the column specified by the parameter `subjid_var`.
#'
#' @param summary_fns `[list()]`
#'
#' Each element of this named list contains a summary function (e.g. a mean) and a collection of dispersion functions
#' (e.g. standard deviation) defining ranges around the values returned by the summary function.
#'
#' The structure of each element is then a named list with the following elements:
#' - `fn`: Function that takes a numeric vector as its sole parameter and produces a scalar number.
#' - `dispersion`: Named list of pairs functions that return the *top* and *bottom* dispersion ranges. They also take
#'   a numeric vector as input and return a single numeric scalar
#' - `y_prefix`: Prefix that will be prepended the Y axis label of the generated plot
#'
#' For an example, see `dv.explorer.parameter::lp_mean_summary_fns`.
#'
#' @param subjid_var `[character(1)]`
#'
#' Column corresponding to the subject ID
#'
#' @param cat_var,par_var,visit_vars `[character(1)]`
#'
#' Columns from `bm_dataset` that correspond to the parameter category, parameter and visit
#'
#' @param cdisc_visit_vars `[character(1)]`
#'
#' Column from `bm_dataset` that correspond to the parameter visit and is interpreted as a CDISC
#' Visit Days (skipping day 0; jumping from value -1 to value 1 in the X axis)
#'
#' @param anlfl_vars `[character(n)]`
#'
#' Columns from `bm_dataset` that correspond to analysis flags
#'
#' @param value_vars `[character(n)]`
#'
#' Columns from `bm_dataset` that correspond to values of the parameters
#'
#' @param additional_listing_vars `[character(n)]`
#'
#' Columns from `bm_dataset` that will be appended to the single-subject listing
#'
#' @param ref_line_vars `[character(n)]`
#'
#' Columns for `bm_dataset` specifying reference values for parameters.
#' See [this article](../articles/lineplot_reference_values.html) for more details
#'
#' @param on_sbj_click `[function()]`
#'
#' Function to invoke when a subject is clicked in the single-subject listing
#'
#' @param default_cat,default_par,default_visit_var,default_main_group `[character(1)|NULL]`
#'
#' Default values for the selectors
#'
#' @param default_sub_group,default_val,default_centrality_fn,default_dispersion_fn `[character(1)|NULL]`
#'
#' Default values for the selectors
#'
#' @param default_visit_val `list([character(n)|numeric(n)])`
#'
#' Named list of default values associated to specific `visit_var`s, e.g.
#' `default_visit_val = list(VISIT = c('VISIT1', 'VISIT2'), AVISITN = c(1, 2))`
#'
#' @param default_transparency `[numeric(1)]`
#'
#' Default values for the selectors
#'
#' @param default_y_axis_projection `["Linear"|"Logarithmic"]`
#'
#' Default projection for the Y axis
#'
#' @param main_group_palette `[named character(n)|NULL]`
#'
#' Colors for the values of the main grouping variable, e.g. `c(Placebo = "#FF007F", "Low Dose" = "darkgreen")`.
#' This mapping takes precedence over the built-in palette. Colors can be specified either as R color names
#' (as listed by `grDevices::colors()`) or as HTML hex codes (#rrggbb).
#'
#' @keywords developers
#'
#' @export
#'
lineplot_server <- function(id,
                            bm_dataset,
                            group_dataset,
                            summary_fns = list(
                              `Mean` = lp_mean_summary_fns,
                              `Median` = lp_median_summary_fns
                            ),
                            subjid_var = "USUBJID",
                            cat_var = "PARCAT",
                            par_var = "PARAM",
                            visit_vars = c("AVISIT"),
                            cdisc_visit_vars = character(0),

                            #####################################
                            anlfl_vars = NULL,

                            value_vars = "AVAL",
                            additional_listing_vars = character(0),
                            ref_line_vars = character(0),
                            on_sbj_click = NULL,
                            default_centrality_fn = NULL,
                            default_dispersion_fn = NULL,
                            default_cat = NULL,
                            default_par = NULL,
                            default_val = NULL,
                            default_visit_var = NULL,
                            default_visit_val = NULL,
                            default_main_group = NULL,
                            default_sub_group = NULL,
                            default_transparency = 1.,
                            default_y_axis_projection = "Linear",
                            main_group_palette = NULL) {
  ac <- checkmate::makeAssertCollection()
  # non reactive asserts

  ###############################################
  checkmate::assert_character(anlfl_vars, min.chars = 1, null.ok = TRUE,
                              any.missing = FALSE, unique = TRUE, add = ac)

  checkmate::assert_string(cat_var, min.chars = 1, add = ac)
  checkmate::assert_string(par_var, min.chars = 1, add = ac)
  checkmate::assert_character(additional_listing_vars, min.chars = 1, add = ac)
  checkmate::assert_string(default_centrality_fn, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_string(default_dispersion_fn, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_character(default_cat, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_character(default_par, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_string(default_visit_var, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_list(default_visit_val,
    types = c("character", "numeric"), names = "unique", null.ok = TRUE,
    add = ac
  )
  checkmate::assert_string(default_main_group, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_string(default_sub_group, min.chars = 1, add = ac, null.ok = TRUE)
  checkmate::assert_choice(default_y_axis_projection, choices = c("Linear", "Logarithmic"))
  checkmate::assert_string(subjid_var, min.chars = 1, add = ac)
  checkmate::assert_character(main_group_palette, any.missing = FALSE, names = "unique", null.ok = TRUE, add = ac)
  if (!all(is_valid_color(main_group_palette))) ac$push(invalid_color_msg("main_group_palette", main_group_palette))

  checkmate::reportAssertions(ac)

  # module constants ----
  VAR <- poc( # Parameters from the function that will be considered constant across the function
    CAT = cat_var,
    PAR = par_var,
    VAL = value_vars,
    VIS = visit_vars,
    VIS_CDISC = cdisc_visit_vars,
    SBJ = subjid_var
  )

  module <- function(input, output, session) {
    # sessions ----
    ns <- session[["ns"]]

    # argument asserts ----

    # dataset validation ----
    v_group_dataset <- shiny::reactive(
      {
        ac <- checkmate::makeAssertCollection()
        checkmate::assert_data_frame(group_dataset(), .var.name = ns("group_dataset"), add = ac)
        checkmate::assert_names(
          names(group_dataset()),
          type = "unique",
          must.include = c(VAR$SBJ), .var.name = ns("group_dataset"),
          add = ac
        )

        checkmate::assert_factor(group_dataset()[[VAR$SBJ]], add = ac, .var.name = ns("group_dataset"))
        checkmate::reportAssertions(ac)

        shiny::validate(
          shiny::need(
            nrow(group_dataset()) > 0,
            "Group dataset has 0 rows"
          )
        )

        group_dataset()
      },
      label = ns(" v_group_dataset")
    )

    v_bm_dataset <- shiny::reactive(
      {
        df <- bm_dataset()
        # NOTE: None of these checks should never fail because the CM$module wrapper should prevent them
        ac <- checkmate::makeAssertCollection()
        checkmate::assert_data_frame(df, .var.name = ns("bm_dataset"), add = ac)
        checkmate::assert_names(
          names(df),
          type = "unique",
          must.include = c(
            VAR$CAT, VAR$PAR, VAR$SBJ, VAR$VIS, VAR$VIS_CDISC, VAR$VAL, ref_line_vars
          ),
          .var.name = ns("bm_dataset"),
          add = ac
        )

        if (nrow(bm_dataset()) > 0) {
          unique_par_names <- df |>
            dplyr::distinct(dplyr::across(c(VAR$CAT, VAR$PAR))) |>
            dplyr::group_by(dplyr::across(c(VAR$PAR))) |>
            dplyr::tally() |>
            dplyr::pull(.data[["n"]]) |>
            max()

          unique_par_names <- unique_par_names == 1
          checkmate::assert_true(unique_par_names, .var.name = ns("bm_dataset"), add = ac)
        }
        checkmate::assert_factor(df[[VAR$SBJ]], .var.name = ns("subject column"), add = ac)

        checkmate::reportAssertions(ac)
        shiny::validate(
          shiny::need(
            nrow(df) > 0,
            "Parameter dataset has 0 rows"
          )
        )

        df
      },
      label = ns("v_bm_dataset")
    )

    input_lp <- list()
    input_lp[[LP_ID$PAR]] <- parameter_server(
      id = LP_ID$PAR,
      data = v_bm_dataset,
      cat_var = VAR$CAT,
      par_var = VAR$PAR,
      default_cat = default_cat,
      default_par = default_par,
      multi_cat = TRUE,
      multi_par = TRUE
    )
    input_lp[[LP_ID$PAR_VALUE_TRANSFORM]] <- col_menu_server(
      id = LP_ID$PAR_VALUE_TRANSFORM,
      data = v_bm_dataset,
      label = LP_MSG$LABEL$PAR_VALUE_TRANSFORM,
      include_func = function(val, name) {
        name %in% VAR$VAL
      },
      include_none = FALSE,
      default = default_val
    )
    input_lp[[LP_ID$PAR_VISIT_COL]] <- col_menu_server(
      id = LP_ID$PAR_VISIT_COL,
      data = v_bm_dataset,
      label = LP_MSG$LABEL$PAR_VISIT_COL,
      include_func = function(val, name) {
        name %in% c(VAR$VIS, VAR$VIS_CDISC)
      },
      include_none = FALSE,
      default = default_visit_var
    )
    input_lp[[LP_ID$PAR_VISIT]] <- val_menu_server(
      id = LP_ID$PAR_VISIT,
      label = LP_MSG$LABEL$PAR_VISIT,
      data = v_bm_dataset,
      var = input_lp[[LP_ID$PAR_VISIT_COL]],
      defaults_per_var = default_visit_val,
      multiple = TRUE,
      all_on_change = FALSE,
      use_picker = TRUE
    )
    input_lp[[LP_ID$MAIN_GRP]] <- col_menu_server(
      id = LP_ID$MAIN_GRP,
      data = v_group_dataset,
      label = "Select a grouping variable",
      include_func = function(x) {
        is.factor(x) || is.character(x)
      },
      default = default_main_group
    )
    input_lp[[LP_ID$SUB_GRP]] <- col_menu_server(
      id = LP_ID$SUB_GRP,
      data = v_group_dataset,
      label = "Select a sub grouping variable",
      include_func = function(x) {
        is.factor(x) || is.character(x)
      },
      default = default_sub_group
    )

    # analysis flag filter input ----
    if (!is.null(anlfl_vars) && length(anlfl_vars) > 0) {
      input_lp[[LP_ID$ANLFL_FILTER]] <- col_menu_server(
        id = LP_ID$ANLFL_FILTER,
        data = v_bm_dataset,
        label = LP_MSG$LABEL$ANLFL_FILTER,
        include_func = function(x, name) name %in% anlfl_vars,
        include_none = FALSE,
        default = anlfl_vars[1]
      )
    }

    # input validation ----
    v_input_subset <- shiny::reactive(
      {
        shiny::validate(
          shiny::need(
            param_iv$is_valid() && visit_iv$is_valid() && group_iv$is_valid(),
            "Selection cannot produce an output. Please, review menu feedback."
          )
        )
        input_lp
      },
      label = ns("input_lp")
    )

    # data reactives ----

    data_subset <- shiny::reactive({
      l_input_lp <- v_input_subset()

      group_vect <- c()
      group_vect[[CNT$MAIN_GROUP]] <- l_input_lp[[LP_ID$MAIN_GRP]]()
      group_vect[[CNT$SUB_GROUP]] <- l_input_lp[[LP_ID$SUB_GRP]]()

      group_vect <- drop_nones(unlist(group_vect))

      # Only pass analysis flags if the input has been defined
      if (!is.null(l_input_lp[[LP_ID$ANLFL_FILTER]])) {
        anlfl_col <- l_input_lp[[LP_ID$ANLFL_FILTER]]()
      } else {
        anlfl_col <- NULL
      }

      lp_subset_data(
        cat = l_input_lp[[LP_ID$PAR]][["cat"]](),
        par = l_input_lp[[LP_ID$PAR]][["par"]](),
        val_col = l_input_lp[[LP_ID$PAR_VALUE_TRANSFORM]](),
        vis = l_input_lp[[LP_ID$PAR_VISIT]](),
        group_vect = group_vect,
        bm_ds = v_bm_dataset(),
        group_ds = v_group_dataset(),
        subj_col = VAR$SBJ,
        cat_col = VAR$CAT,
        par_col = VAR$PAR,
        vis_col = shiny::reactive({
          col <- l_input_lp[[LP_ID$PAR_VISIT_COL]]()
          shiny::req(col)
          col
        })(),
        anlfl_col = anlfl_col
      )
    })

    plot_data <- shiny::reactive({
      ds <- data_subset()
      y_label <- get_lbl_robust(ds, CNT$VAL)

      y_label_prefix <- ""

      grp_1 <- CNT$MAIN_GROUP
      if (!(grp_1 %in% names(ds))) grp_1 <- NULL
      grp_2 <- CNT$SUB_GROUP
      if (!(grp_2 %in% names(ds))) grp_2 <- NULL

      r_centrality <- centrality()
      r_dispersion <- dispersion()
      shiny::req(r_centrality)
      shiny::req(r_dispersion)
      if (r_centrality == LP_CNT$PLOT_TYPE_SUBJECT_LEVEL) {
        NULL
      } else {
        functions <- list(center = summary_fns[[r_centrality]][["fn"]])
        if (r_dispersion != "None") {
          disp_f <- summary_fns[[r_centrality]][["dispersion"]][[r_dispersion]]
          functions[[LP_ID$MISC$WHISKER_TOP]] <- disp_f[["top"]]
          functions[[LP_ID$MISC$WHISKER_BOTTOM]] <- disp_f[["bottom"]]
        }

        ds <- dplyr::group_by(ds, dplyr::across(c(CNT$VIS, grp_1, grp_2, CNT$PAR)))
        ds <- dplyr::summarize(ds, dplyr::across(CNT$VAL, functions, .names = "{.fn}"))
        if ("center" %in% names(ds)) {
          names(ds)[names(ds) == "center"] <- CNT$VAL
        }

        try(
          {
            attr(ds[[LP_ID$MISC$WHISKER_BOTTOM]], "label") <- paste(r_dispersion, "lower limit")
            attr(ds[[LP_ID$MISC$WHISKER_TOP]], "label") <- paste(r_dispersion, "upper limit")
          },
          silent = TRUE
        )

        y_label_prefix <- summary_fns[[r_centrality]][["y_prefix"]]
      }

      ds <- set_lbl(ds, CNT$VAL, paste0(y_label_prefix, y_label))

      ds
    })

    ref_line_data <- shiny::reactive({
      visit_var <- input_lp[[LP_ID$PAR_VISIT_COL]]()

      rename_list <- stats::setNames(
        c(CNT$SBJ, CNT$CAT, CNT$PAR, CNT$VIS),
        c(VAR$SBJ, VAR$CAT, VAR$PAR, visit_var)
      )
      bm_dataset_with_internal_names <- rename_with_list(bm_dataset(), rename_list)
      df <- data_subset()
      show_all_ref_vals <- isTRUE(input[[LP_ID$SHOW_ALL_REFERENCE_VALUES]])

      res <- shiny::maskReactiveContext({
        df <- append_extra_vars(df, bm_dataset_with_internal_names, ref_line_vars)
        keep_cols <- intersect(c(CNT$PAR, CNT$MAIN_GROUP, ref_line_vars), names(df))
        lbls <- get_lbls_robust(df)
        df <- unique(df[keep_cols]) # Unique removes labels
        df <- possibly_set_lbls(df, lbls)
        generate_ref_line_data(df, show_all_ref_vals)
      })
      return(res)
    })

    plot_height <- shiny::reactive({
      params <- v_input_subset()[[LP_ID$PAR]][["par"]]()
      param_count <- length(params)
      plot_height_ <- if (param_count == 1) LP_CNT$SINGLE_PLOT_HEIGHT_PX else LP_CNT$MULTI_PLOT_HEIGHT_PX
      res <- max(100, param_count * plot_height_)
    })

    output[[LP_ID$CHART_RENDERUI]] <- shiny::renderUI({
      plot <- shiny::plotOutput(
        outputId = ns(LP_ID$CHART),
        click = ns(LP_ID$CHART_CLICK),
        brush = ns(LP_ID$CHART_BRUSH),
        height = paste0(plot_height(), "px")
      )

      # TODO(miguel): Candidate for shared util? Give visibility to this recurrent problem
      fix_brush_position_under_mm <- function(elem) {
        shiny::div(style = "position:relative", shiny::div(elem))
      }

      fix_brush_position_under_mm(plot)
    })

    # Clear brush when switching Y-axis projection
    shiny::observe({
      shiny::req(input[[LP_ID$TWEAK_Y_AXIS_PROJECTION]])
      brush <- shiny::isolate(input[[LP_ID$CHART_BRUSH]])
      shiny::req(brush)
      session$resetBrush(brush[["brushId"]])
    })

    compute_group_text <- function(df, main_group, sub_group) {
      groups <- c(main_group, sub_group) |>
        setdiff("None") |>
        unique()
      group_names <- get_lbls_robust(df[groups])
      res <- NULL
      if (length(group_names)) res <- paste(group_names, collapse = " and ")
      res
    }

    chart_arguments <- shiny::reactive({
      list(
        ds = plot_data(),
        ref_line_data = ref_line_data(),
        last_selection = last_selection(),
        alpha = input[[LP_ID$TWEAK_TRANSPARENCY]],
        visit_col = input_lp[[LP_ID$PAR_VISIT_COL]](),
        y_axis_projection = input[[LP_ID$TWEAK_Y_AXIS_PROJECTION]]
      )
    })

    output[[LP_ID$CHART]] <- shiny::renderPlot({
      r_chart_arguments <- chart_arguments()
      ds <- r_chart_arguments[["ds"]]
      ref_line_data <- r_chart_arguments[["ref_line_data"]]
      alpha <- r_chart_arguments[["alpha"]]
      selected_points <- r_chart_arguments[["last_selection"]][["points"]]
      visit_col <- r_chart_arguments[["visit_col"]]
      last_visit_col <- r_chart_arguments[["last_selection"]][["visit_col"]]
      y_axis_projection <- r_chart_arguments[["y_axis_projection"]]

      if (
        !setequal(names(ds), names(selected_points)) ||
          !identical(last_visit_col, visit_col)
      ) {
        selected_points <- data.frame() # selection was made based on different, incompatible plot data
      }

      ds[[LP_ID$LINE_HIGHLIGHT_MASK]] <- lp_selected_line_mask(ds, selected_points)

      should_log_project <- identical(y_axis_projection, "Logarithmic")
      time_var_is_cdisc <- (visit_col %in% VAR$VIS_CDISC)

      plot <- shiny::maskReactiveContext(
        lineplot_chart(
          data = ds,
          title = NULL,
          ref_line_data = ref_line_data,
          log_project_y_axis = should_log_project,
          time_var_is_cdisc = time_var_is_cdisc,
          alpha = alpha,
          palette = main_group_palette
        )
      )

      repeat_info <- compute_overlap_of_ref_line_data(ref_line_data)
      for (i in seq_along(repeat_info)){
        e <- repeat_info[[i]]
        msg <- sprintf("Reference lines for parameter %s and groups %s overlap on value %s.",
                       e$parameter, paste(e$groups, collapse = ", "), e$value)
        shiny::showNotification(ui = msg, duration = NULL, closeButton = TRUE, type = "warning",
                                id = paste0(LP_ID$OVERLAP_WARNING, i))
      }

      plot
    })

    # reactiveVal instead of reactive because selection depends on plot and plot on selection
    # we break the reactive cycle here
    last_selection <- shiny::reactiveVal(list(points = data.frame(), visit_col = NULL))
    shiny::observe({
      click <- input[[LP_ID$CHART_CLICK]]
      brush <- input[[LP_ID$CHART_BRUSH]]

      should_log_project <- identical(shiny::isolate(input[[LP_ID$TWEAK_Y_AXIS_PROJECTION]]), "Logarithmic")
      time_var_is_cdisc <- (shiny::isolate(input_lp[[LP_ID$PAR_VISIT_COL]]()) %in% VAR$VIS_CDISC)

      # order matters because brush implies click
      points <- data.frame()
      df <- shiny::isolate(plot_data())
      if (!is.null(brush)) {
        points <- get_selected_points(df, "brush", brush, should_log_project, time_var_is_cdisc)
      } else if (!is.null(click)) {
        points <- get_selected_points(df, "click", click, should_log_project, time_var_is_cdisc)
      }

      visit_col <- input_lp[[LP_ID$PAR_VISIT_COL]]()

      if (nrow(points)) {
        last_selection(list(points = points, visit_col = visit_col))
      } else if (!is.null(click)) {
        # empty selection after a brush/click clears selection
        last_selection(list(points = data.frame(), visit_col = NULL))
      }
    })

    get_selected_points <- function(df, interaction_type, interaction_data, should_log_project, time_var_is_cdisc) {
      checkmate::assert_subset(interaction_type, c("click", "brush"))

      xvar <- CNT$VIS
      parameter <- interaction_data[["panelvar1"]]

      df <- local({ # filter out unrelated records
        indices <- df[[CNT$PAR]] == parameter
        shiny::req(any(indices)) # User may have removed plot last_selection refers to
        df[indices, ]
      })

      should_dodge <- LP_ID$MISC$WHISKER_BOTTOM %in% names(df)
      if (should_dodge) {
        # To make the graph readable when whiskers are present, we dodge the position of points in the x axis.
        # But shiny::nearPoints doesn't know how to deal with dodged points when every visit has a potentially
        # different amount of categories in it, because the dodge distance stops being constant across visits.
        # Here we give nearPoints a hand by adding a "dodged_x" column to the data frame.

        interaction_data[["domain"]][["discrete_limits"]] <- NULL # interpret as numeric instead of factor
        # How to interpret DODGE_WIDTH:
        # https://stackoverflow.com/questions/34889766/what-is-the-width-argument-in-position-dodge

        df_has_main_group <- CNT$MAIN_GROUP %in% names(df)
        df_has_sub_group <- CNT$SUB_GROUP %in% names(df)

        if (!df_has_main_group) df[[CNT$MAIN_GROUP]] <- 1.
        if (!df_has_sub_group) df[[CNT$SUB_GROUP]] <- 1.

        # add extra column with dodged coordinates to use inside nearPoints -- hack territory
        df[["dodged_x"]] <- 0.

        # Unique instead of levels to avoid visit levels with no rows
        for (visit in unique(df[[CNT$VIS]])) {
          visit_indices <- df[[CNT$VIS]] == visit
          subset <- df[visit_indices, ]
          total_group_count <- max(nrow(subset), 1)
          # The `max(..., 1)` on the line above guards against the edge case of `subset` having zero rows.
          # Logic preciding this loop makes that possibility unlikely but it doesn't prevent it completely.
          # By enforcing a minimum `total_group_count` of at least one, we make sure `offsets` will take
          # finite values.
          first_offset <- -LP_ID$MISC$DODGE_WIDTH / 2 + (LP_ID$MISC$DODGE_WIDTH / total_group_count) / 2
          last_offset <- abs(first_offset)
          offsets <- seq(from = first_offset, to = last_offset, length.out = total_group_count)

          plot_order <- order(subset[[CNT$SUB_GROUP]])
          subset[plot_order, ][["dodged_x"]] <- as.numeric(subset[plot_order, ][[xvar]]) + offsets

          df[visit_indices, ][["dodged_x"]] <- subset[["dodged_x"]]
        }

        if (!df_has_main_group) df[CNT$MAIN_GROUP] <- list(NULL)
        if (!df_has_sub_group) df[CNT$SUB_GROUP] <- list(NULL)

        xvar <- "dodged_x"
      }

      y_var <- CNT$VAL
      log_projection_col_name <- character(0)
      if (should_log_project) {
        log_projection_col_name <- "_pseudolog_projection"
        df[[log_projection_col_name]] <- pseudo_log(df[[y_var]])
        y_var <- log_projection_col_name
      }

      if (time_var_is_cdisc) {
        df[[CNT$VIS]] <- CD$from_CDISC_days(df[[CNT$VIS]])
      }

      if (interaction_type == "click") {
        points <- shiny::nearPoints(df = df, coordinfo = interaction_data, xvar = xvar, yvar = y_var)
      } else {
        stopifnot(interaction_type == "brush")
        points <- shiny::brushedPoints(df = df, brush = interaction_data, xvar = xvar, yvar = y_var)
      }

      if (should_log_project) {
        points <- drop_columns_by_name(points, log_projection_col_name)
      }

      points
    }

    # Interactive title selector interface ----
    title_ui <- local({
      drop_menu_helper <- function(id, label, ...) { # NOTE: not the drop_menu_helper in R/util-selectors.R
        shiny::tagAppendAttributes(
          shinyWidgets::dropMenu(
            shiny::actionButton(id, label),
            ...,
            arrow = TRUE
          ),
          style = "display:inline"
        )
      }

      parameter_menu <- drop_menu_helper(
        ns(LP_ID$PAR_BUTTON), LP_MSG$LABEL$PAR_BUTTON,
        parameter_UI(id = ns(LP_ID$PAR)),
        col_menu_UI(ns(LP_ID$PAR_VALUE_TRANSFORM)),
        col_menu_UI(ns(LP_ID$ANLFL_FILTER))
      )

      visit_menu <- drop_menu_helper(
        ns(LP_ID$VIS_BUTTON), LP_MSG$LABEL$VIS_BUTTON,
        col_menu_UI(ns(LP_ID$PAR_VISIT_COL)),
        val_menu_UI(ns(LP_ID$PAR_VISIT))
      )

      group_menu <- drop_menu_helper(
        ns(LP_ID$GRP_BUTTON), LP_MSG$LABEL$GRP_BUTTON,
        col_menu_UI(id = ns(LP_ID$MAIN_GRP)),
        col_menu_UI(id = ns(LP_ID$SUB_GRP))
      )

      plot_kind_menu <- drop_menu_helper(
        ns(LP_ID$PLOT_BUTTON), LP_MSG$LABEL$PLOT_BUTTON,
        parameter_UI(
          id = ns(LP_ID$PLOT_CENTRALITY_AND_DISPERSION)
        )
      )

      tweaks_menu <- drop_menu_helper(
        ns(LP_ID$TWEAKS_BUTTON),
        shiny::icon("cog"),
        shiny::sliderInput(
          inputId = ns(LP_ID$TWEAK_TRANSPARENCY),
          label = LP_MSG$LABEL$TWEAK_TRANSPARENCY,
          min = 0.05,
          max = 1,
          value = default_transparency,
          step = 0.05,
          ticks = FALSE
        ),
        shiny::radioButtons(
          ns(LP_ID$TWEAK_Y_AXIS_PROJECTION),
          "Y-axis projection",
          choices = c("Linear", "Logarithmic"),
          selected = default_y_axis_projection,
          inline = TRUE
        ),
        shiny::checkboxInput(
          ns(LP_ID$SHOW_ALL_REFERENCE_VALUES),
          LP_MSG$LABEL$SHOW_ALL_REFERENCE_VALUES,
          value = FALSE
        )
      )

      title_ui <- it_interactive_title(
        "Line plot of ",
        plot_kind_menu,
        parameter_menu,
        "on visit",
        visit_menu,
        "grouped by",
        group_menu,
        shiny::HTML("&emsp;\u2014&emsp;"),
        tweaks_menu # TODO: Move outside of interactive title and under settings cog dropdown
      )
      title_ui
    })

    centrality_dispersion <- local({
      summary_fn_df <- local({
        res <- data.frame(Centrality = LP_CNT$PLOT_TYPE_SUBJECT_LEVEL, Dispersion = "None")
        for (i_f in seq_along(summary_fns)) {
          sum_name <- names(summary_fns)[[i_f]]
          dispersion_fns <- summary_fns[[i_f]][["dispersion"]]
          res <- rbind(res, c(sum_name, "None")) # None
          for (j_f in seq_along(dispersion_fns)) {
            disp_name <- names(dispersion_fns)[[j_f]]
            res <- rbind(res, c(sum_name, disp_name))
          }
        }

        res[["Centrality"]] <- factor(res[["Centrality"]], levels = unique(res[["Centrality"]]))
        res[["Dispersion"]] <- factor(res[["Dispersion"]], levels = unique(res[["Dispersion"]]))
        res
      })

      parameter_server(
        id = LP_ID$PLOT_CENTRALITY_AND_DISPERSION,
        data = shiny::reactive(summary_fn_df),
        cat_var = "Centrality",
        par_var = "Dispersion",
        cat_label = "Centrality",
        par_label = "Dispersion",
        multi_cat = FALSE,
        multi_par = FALSE,
        default_cat = default_centrality_fn,
        default_par = default_dispersion_fn
      )
    })
    centrality <- centrality_dispersion[["cat"]]
    dispersion <- centrality_dispersion[["par"]]

    output[[LP_ID$TITLE_RENDERUI]] <- shiny::renderUI({
      title_ui
    })
    shiny::outputOptions(output, LP_ID$TITLE_RENDERUI, suspendWhenHidden = FALSE)

    # Input validators and button renaming ----
    # Plot type
    it_relabel_button(
      id = LP_ID$PLOT_BUTTON,
      is_valid = shiny::reactive(test_not_empty(centrality())),
      label_if_valid = shiny::reactive(centrality())
    )

    # Reactivity must be solved inside otherwise the function does not depend on the value # TODO: Take this into account for the centrality relabelling?
    sv_not_empty <- function(input, ..., msg) {
      function(x) {
        if (test_not_empty(input())) NULL else msg
      }
    }

    # Parameters
    param_iv <- shinyvalidate::InputValidator$new()
    param_iv$add_rule(
      get_id(
        input_lp[[LP_ID$PAR]]
      )[["cat"]],
      sv_not_empty(input_lp[[LP_ID$PAR]][["cat"]],
        msg = "Select at least one category"
      )
    )
    param_iv$add_rule(
      get_id(
        input_lp[[LP_ID$PAR]]
      )[["par"]],
      sv_not_empty(input_lp[[LP_ID$PAR]][["par"]],
        msg = "Select at least one parameter"
      )
    )
    param_iv$add_rule(
      get_id(
        input_lp[[LP_ID$PAR_VALUE_TRANSFORM]]
      ),
      sv_not_empty(input_lp[[LP_ID$PAR_VALUE_TRANSFORM]],
        msg = "Select one value transform"
      )
    )
    param_iv$enable()

    it_relabel_button(
      id = LP_ID$PAR_BUTTON,
      is_valid = shiny::reactive({
        param_iv$is_valid()
      }),
      label_if_valid = shiny::reactive({
        val_col <- get_lbl_robust(v_bm_dataset(), input_lp[[LP_ID$PAR_VALUE_TRANSFORM]]())
        params <- it_selection_to_label(input_lp[[LP_ID$PAR]][["par"]]())
        paste(val_col, "of", params)
      }),
      label_if_not_valid = shiny::reactive({
        "[select parameters]"
      })
    )

    # Visits
    visit_iv <- shinyvalidate::InputValidator$new()
    visit_iv$add_rule(
      get_id(input_lp[[LP_ID$PAR_VISIT_COL]]),
      sv_not_empty(input_lp[[LP_ID$PAR_VISIT_COL]],
        msg = "Select a visit variable"
      )
    )
    visit_iv$add_rule(
      get_id(input_lp[[LP_ID$PAR_VISIT]]),
      sv_not_empty(input_lp[[LP_ID$PAR_VISIT]],
        msg = "Select at least one visit value"
      )
    )
    visit_iv$enable()

    it_relabel_button(
      id = LP_ID$VIS_BUTTON,
      is_valid = shiny::reactive({
        visit_iv$is_valid()
      }),
      label_if_valid = shiny::reactive({
        it_selection_to_label(input_lp[[LP_ID$PAR_VISIT]]())
      }),
      label_if_not_valid = shiny::reactive({
        "[select visits]"
      })
    )

    # Grouping
    group_iv <- shinyvalidate::InputValidator$new()
    group_iv$add_rule(
      get_id(input_lp[[LP_ID$MAIN_GRP]]),
      sv_not_empty(input_lp[[LP_ID$MAIN_GRP]],
        msg = "Select a group"
      )
    )
    group_iv$add_rule(
      get_id(input_lp[[LP_ID$SUB_GRP]]),
      sv_not_empty(input_lp[[LP_ID$SUB_GRP]],
        msg = "Select a sub group"
      )
    )
    group_iv$enable()

    it_relabel_button(
      id = LP_ID$GRP_BUTTON,
      is_valid = shiny::reactive({
        group_iv$is_valid()
      }),
      label_if_valid = shiny::reactive({
        res <- "None"
        group_text <- compute_group_text(
          group_dataset(), input_lp[[LP_ID$MAIN_GRP]](), input_lp[[LP_ID$SUB_GRP]]()
        )
        if (!is.null(group_text)) res <- group_text
        res
      }),
      label_if_not_valid = shiny::reactive({
        "[select grouping]"
      })
    )

    format_table_title <- function(title) {
      htmltools::tags$caption(
        style = sprintf("caption-side: top; text-align: center; font-size:%spx;", STYLE$PLOT_TITLE_SIZE),
        title
      )
    }

    placeholder_table <- function(title, message) {
      res <- DT::datatable(
        data.frame(a = message),
        caption = format_table_title(title),
        colnames = c(""), selection = "none", rownames = FALSE, escape = FALSE,
        options = list(
          dom = "t", ordering = FALSE, processing = FALSE,
          columnDefs = list(
            list(targets = c(0), class = "dt-center")
          )
        )
      )
      return(res)
    }

    # listings table ----
    subject_listing_contents <- shiny::reactive({
      if (!identical(last_selection()[["visit_col"]], input_lp[[LP_ID$PAR_VISIT_COL]]())) {
        return(NULL)
      }

      points <- last_selection()[["points"]]

      target_subject_input_id <- NULL
      if (!is.null(on_sbj_click)) target_subject_input_id <- ns(LP_ID$SELECTED_SUBJECT)

      result <- NULL
      if ((nrow(points) > 0)) {
        df <- data_subset()

        visit_var <- input_lp[[LP_ID$PAR_VISIT_COL]]()
        time_var_is_cdisc <- (visit_var %in% VAR$VIS_CDISC)
        if (time_var_is_cdisc) {
          points[["visit"]] <- CD$to_CDISC_days(points[["visit"]])
        }

        centrality <- centrality()
        shiny::req(centrality)
        if (centrality == LP_CNT$PLOT_TYPE_SUBJECT_LEVEL) {
          # NOTE(miguel): If we decide to generalize this feature to other modules, the natural
          # place for the appending of columns would be lp_subset_data when no grouping is active
          rename_list <- stats::setNames(
            c(CNT$SBJ, CNT$CAT, CNT$PAR, CNT$VIS),
            c(VAR$SBJ, VAR$CAT, VAR$PAR, visit_var)
          )

          bm_dataset_with_internal_names <- rename_with_list(v_bm_dataset(), rename_list)

          df <- shiny::maskReactiveContext(
            append_extra_vars(df, bm_dataset_with_internal_names, additional_listing_vars)
          )
        }

        result <- shiny::maskReactiveContext(
          lp_listings_table(
            df = df, selection = points,
            target_subject_input_id = target_subject_input_id
          )
        )
      }
      result
    })

    output[[LP_ID$SUBJECT_LISTING]] <- DT::renderDT({
      shiny::req(subject_listing_contents())
      DT::datatable(
        subject_listing_contents(),
        escape = FALSE,
        caption = format_table_title(
          "Listing of data records contributing to points selected on the chart"
        )
      )
    })

    output[[LP_ID$SUMMARY_LISTING]] <- DT::renderDT({
      res <- NULL

      centrality <- centrality()
      shiny::req(centrality)

      placeholder_caption <- LP_MSG$LABEL$SUMMARY_LISTING
      if (centrality == LP_CNT$PLOT_TYPE_SUBJECT_LEVEL) {
        res <- placeholder_table(
          title = placeholder_caption,
          message = paste0(
            "Select a centrality measure other than '",
            LP_CNT$PLOT_TYPE_SUBJECT_LEVEL, "' to populate this listing"
          )
        )
        return(res)
      }

      points <- last_selection()[["points"]]
      if (nrow(points) == 0) {
        res <- placeholder_table(
          title = placeholder_caption,
          message = paste0("Click or brush points in the plot to populate this listing")
        )
        return(res)
      }

      res <- lp_summary_listing(points)

      column_indices_to_round <- NULL
      column_names_to_round <- intersect(c(CNT$VAL, LP_ID$MISC$WHISKER_BOTTOM, LP_ID$MISC$WHISKER_TOP), names(res))
      if (length(column_names_to_round) > 0) column_indices_to_round <- match(column_names_to_round, names(res))

      res <- DT::datatable(
        res,
        caption = format_table_title(placeholder_caption), escape = FALSE,
        colnames = unname(unlist(get_lbls_robust(res)))
      )
      res <- DT::formatRound(res, column_indices_to_round, digits = 2)

      res
    })

    count_listing_contents <- shiny::reactive({
      df <- data_subset()
      res <- lp_count_table(df)
      res
    })
    output[[LP_ID$COUNT_LISTING]] <- DT::renderDT({
      shiny::req(count_listing_contents())
      group_text <- compute_group_text(
        group_dataset(), input_lp[[LP_ID$MAIN_GRP]](), input_lp[[LP_ID$SUB_GRP]]()
      )
      title_text <- paste("Subject count per visit", group_text)
      DT::datatable(count_listing_contents(), caption = format_table_title(title_text))
    })

    # debug tab ----
    if (..__is_db()) {
      ..__db_server(
        id = "debug",
        debug_list = list(
          list(
            name = "Data subset",
            ui = DT::dataTableOutput,
            server = DT::renderDataTable({
              data_subset()
            })
          )
        )
      )
    }

    # test values ----

    encode_df_for_export <- function(df) {
      res <- df
      if (is.data.frame(res)) {
        res <- list(
          col_names = colnames(df),
          contents = df |> as.matrix() |> unname()
        )
      }
      res
    }

    shiny::exportTestValues(
      chart_arguments = chart_arguments,
      subject_listing_contents = subject_listing_contents() |> encode_df_for_export(),
      summary_listing_contents = lp_summary_listing(last_selection()[["points"]]) |> encode_df_for_export(),
      count_listing_contents = count_listing_contents() |> encode_df_for_export(),
      data_subset = data_subset()
    )

    mod_return_value <- NULL
    if (!is.null(on_sbj_click)) {
      shiny::observe({
        shiny::req(!is.null(input[[LP_ID$SELECTED_SUBJECT]]))
        on_sbj_click()
      })
      mod_return_value <- list(subj_id = shiny::reactive(input[[LP_ID$SELECTED_SUBJECT]])) # to papo
    }

    return(mod_return_value)
  }

  shiny::moduleServer(id, module)
}

#' Line plot module
#'
#' Display line plots of raw or summary data over time. Summaries include measures of central tendency
#' (mean, median) and optional deviation and confidence estimators.
#'
#' @param module_id Shiny ID `[character(1)]`
#'
#' Module identifier
#'
#' @param bm_dataset_name,group_dataset_name `[character(1)]`
#'
#' Dataset names
#'
#' @param receiver_id `[character(1)]`
#'
#' Shiny ID of the module receiving the selected subject ID in the single subject listing. This ID must
#' be present in the app or be NULL.
#'
#' @inheritParams lineplot_server
#'
#' @name mod_lineplot
#'
#' @keywords main
#'
#' @export
#'
mod_lineplot <- function(module_id,
                         bm_dataset_name,
                         group_dataset_name,
                         receiver_id = NULL,
                         summary_fns = list(
                           `Mean` = lp_mean_summary_fns,
                           `Median` = lp_median_summary_fns
                         ),
                         subjid_var = "USUBJID",
                         cat_var = "PARCAT",
                         par_var = "PARAM",
                         visit_vars = c("AVISIT"),
                         cdisc_visit_vars = character(0),
                         anlfl_vars = NULL,
                         value_vars = "AVAL",
                         additional_listing_vars = character(0),
                         ref_line_vars = character(0),
                         default_centrality_fn = NULL,
                         default_dispersion_fn = NULL,
                         default_cat = NULL,
                         default_par = NULL,
                         default_val = NULL,
                         default_visit_var = NULL,
                         default_visit_val = NULL,
                         default_main_group = NULL,
                         default_sub_group = NULL,
                         default_transparency = 1.,
                         default_y_axis_projection = "Linear",
                         main_group_palette = NULL) {
  mod <- list(
    ui = function(mod_id) {
      lineplot_UI(id = mod_id)
    },
    server = function(afmm) {
      on_sbj_click_fun <- NULL
      if (!is.null(receiver_id)) {
        on_sbj_click_fun <- function() afmm[["utils"]][["switch2mod"]](receiver_id)
      }

      lineplot_server(
        id = module_id,
        bm_dataset = shiny::reactive(afmm[["filtered_dataset_list"]]()[[bm_dataset_name]]),
        group_dataset = shiny::reactive(afmm[["filtered_dataset_list"]]()[[group_dataset_name]]),
        on_sbj_click = on_sbj_click_fun,
        summary_fns = summary_fns,
        subjid_var = subjid_var,
        cat_var = cat_var,
        par_var = par_var,
        visit_vars = visit_vars,
        cdisc_visit_vars = cdisc_visit_vars,
        anlfl_vars = anlfl_vars,
        value_vars = value_vars,
        additional_listing_vars = additional_listing_vars,
        ref_line_vars = ref_line_vars,
        default_centrality_fn = default_centrality_fn,
        default_dispersion_fn = default_dispersion_fn,
        default_cat = default_cat,
        default_par = default_par,
        default_val = default_val,
        default_visit_var = default_visit_var,
        default_visit_val = default_visit_val,
        default_main_group = default_main_group,
        default_sub_group = default_sub_group,
        default_transparency = default_transparency,
        default_y_axis_projection = default_y_axis_projection,
        main_group_palette = main_group_palette
      )
    },
    module_id = module_id,
    meta = list(
      dataset_info = list(all = unique(c(bm_dataset_name, group_dataset_name)), subject_level = group_dataset_name),
      check_mod_fn = function(afmm, datasets) {
        check_mod_lineplot(
          afmm, datasets, module_id, bm_dataset_name, group_dataset_name, receiver_id, summary_fns,
          subjid_var, cat_var, par_var, visit_vars, cdisc_visit_vars, anlfl_vars,
          value_vars, additional_listing_vars, ref_line_vars,
          default_centrality_fn, default_dispersion_fn, default_cat, default_par,
          default_val, default_visit_var, default_visit_val, default_main_group, default_sub_group,
          default_transparency, default_y_axis_projection, main_group_palette)
      }
    )
  )
  return(mod)
}

# Lineplot module interface description ----
mod_lineplot_API_docs <- list(
  "Line Plot",
  module_id = "",
  bm_dataset_name = "",
  group_dataset_name = "",
  receiver_id = "",
  summary_fns = list(
    "",
    fn = "",
    dispersion = list(
      "",
      top = "",
      bottom = ""
    ),
    y_prefix = ""
  ),
  subjid_var = "",
  cat_var = "",
  par_var = "",
  visit_vars = "",
  cdisc_visit_vars = "",
  anlfl_vars = "",
  value_vars = "",
  additional_listing_vars = "",
  ref_line_vars = "",
  default_centrality_fn = "",
  default_dispersion_fn = "",
  default_cat = "",
  default_par = "",
  default_val = "",
  default_visit_var = "",
  default_visit_val = list(""),
  default_main_group = "",
  default_sub_group = "",
  default_transparency = "",
  default_y_axis_projection = "",
  main_group_palette = ""
)

# TODO: Complete
mod_lineplot_API_spec <- TC$group(
  module_id = TC$mod_ID(),
  bm_dataset_name = TC$dataset_name(),
  group_dataset_name = TC$dataset_name() |> TC$flag("subject_level_dataset_name"),
  receiver_id = TC$character() |> TC$flag("optional", "ignore"),
  summary_fns = TC$group(
    fn = TC$fn(arg_count = 1),
    dispersion = TC$group(
      top = TC$fn(arg_count = 1),
      bottom = TC$fn(arg_count = 1)
    ) |> TC$flag("zero_or_more", "named"),
    y_prefix = TC$character()
  ) |> TC$flag("optional", "named", "zero_or_more", "ignore"), # NOTE: ignored because we won't provide a function builder
  subjid_var = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("subjid_var", "map_character_to_factor"),
  cat_var = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("map_character_to_factor"),
  par_var = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("map_character_to_factor"),
  visit_vars = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor(), TC$numeric())) |> TC$flag("one_or_more", "map_character_to_factor"),
  cdisc_visit_vars = TC$col("bm_dataset_name", TC$numeric()) |> TC$flag("zero_or_more"),
  # FIXME: ? Interaction between visit_vars and cdisc_visit_vars; one needs to be specified
  anlfl_vars = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor())) |>
    TC$flag("zero_or_more", "optional"),
  value_vars = TC$col("bm_dataset_name", TC$numeric()) |> TC$flag("one_or_more"),
  additional_listing_vars = TC$col("bm_dataset_name", TC$anything()) |> TC$flag("zero_or_more", "optional"),
  ref_line_vars = TC$col("bm_dataset_name", TC$numeric()) |> TC$flag("zero_or_more", "optional"),
  default_centrality_fn = TC$character() |> TC$flag("optional", "ignore"), # TODO: TC$choice ?
  default_dispersion_fn = TC$character() |> TC$flag("optional", "ignore"), # TODO: TC$choice ?
  default_cat = TC$choice_from_col_contents("cat_var") |> TC$flag("zero_or_more", "optional"),
  default_par = TC$choice_from_col_contents("par_var") |> TC$flag("zero_or_more", "optional"),
  default_val = TC$choice("value_vars") |> TC$flag("optional"), # FIXME(miguel): Should be called default_value_var
  # FIXME: should allow selection across both visit_vars and cdisc_visit_vars (TC$choice("visit_vars", "cdisc_visit_vars"))
  # FIXME: for some reason, the contents of the selector don't update when "visit_vars" is modified
  default_visit_var = TC$choice("visit_vars") |> TC$flag("optional"),
  # FIXME: Can't represent this behavior right now
  default_visit_val = TC$group() |> TC$flag("named", "optional", "ignore"),
  default_main_group = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("optional"),
  default_sub_group = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("optional"),
  default_transparency = TC$numeric(min = 0.05, max = 1.) |> TC$flag("optional"),
  default_y_axis_projection = TC$character() |> TC$flag("optional", "ignore"), # FIXME: something like TC$enum(c())
  main_group_palette = TC$color() |> TC$flag("optional", "zero_or_more", "named", "as_array")
) |> TC$attach_docs(mod_lineplot_API_docs)

check_mod_lineplot <- function(
    afmm, datasets, module_id, bm_dataset_name, group_dataset_name, receiver_id, summary_fns,
    subjid_var, cat_var, par_var, visit_vars, cdisc_visit_vars, anlfl_vars,
    value_vars, additional_listing_vars, ref_line_vars,
    default_centrality_fn, default_dispersion_fn, default_cat, default_par,
    default_val, default_visit_var, default_visit_val, default_main_group, default_sub_group,
    default_transparency, default_y_axis_projection, main_group_palette) {
  err <- CM$container()

  # TODO: Replace this function with a generic one that performs the checks based on mod_corr_hm_API_spec.
  # Something along the lines of OK <- CM$check_API(mod_corr_hm_API_spec, args = match.call(), err)

  OK <- check_mod_lineplot_auto(
    afmm, datasets, module_id, bm_dataset_name, group_dataset_name, receiver_id, summary_fns,
    subjid_var, cat_var, par_var, visit_vars, cdisc_visit_vars, anlfl_vars, value_vars, additional_listing_vars,
    ref_line_vars, default_centrality_fn, default_dispersion_fn, default_cat, default_par, default_val,
    default_visit_var, default_visit_val, default_main_group, default_sub_group, default_transparency,
    default_y_axis_projection, main_group_palette, err
  )

  # Checks that API spec does not (yet?) capture
  palette_ok <- CM$assert(
    container = err,
    cond = checkmate::test_character(main_group_palette, any.missing = FALSE, names = "unique", null.ok = TRUE),
    msg = paste(
      "`main_group_palette` must be a vector of colors with unique names.",
      "Colors can be R color names (as listed by `grDevices::colors()`) or HTML hex codes (#rrggbb)."
    )
  )
  if (palette_ok) {
    CM$assert(
      container = err,
      cond = all(is_valid_color(main_group_palette)),
      msg = invalid_color_msg("main_group_palette", main_group_palette)
    )
  }

  if (OK[["subjid_var"]] && OK[["cat_var"]] && OK[["par_var"]] &&
      OK[["visit_vars"]] && OK[["cdisc_visit_vars"]] && OK[["anlfl_vars"]]) {
    for (visit_var in c(visit_vars, cdisc_visit_vars)) {
      check_unique_sub_cat_par_vis(
        datasets, "bm_dataset_name", bm_dataset_name,
        subjid_var, cat_var, par_var, visit_var, anlfl_vars,
        err = err
      )
    }
  }

  if (OK[["visit_vars"]] && OK[["cdisc_visit_vars"]]) {
    ds <- datasets[[bm_dataset_name]]
    for (visit_var in c(visit_vars, cdisc_visit_vars)) {
      var_data <- ds[[visit_var]]
      vals <- unique(var_data)

      if (is.character(vals)) {
        CM$assert(
          container = err,
          cond = all(nchar(trimws(vals)) > 0),
          msg = sprintf(
            paste(
              "The visit variable `<b>%s</b>` in dataset `<b>%s</b>` contains missing (blank) values.",
              "The lineplot module does not support those, since they lead to blank options in the visit selector",
              "and to missing X axis labels on the resulting plot, which may be puzzling to up users.<br>",
              "You can examine the affected variable with this command: <pre>unique(%s[['%s']])</pre>",
              "Notice the blank value in the resulting output:",
              "<pre>%s</pre>"
            ),
            visit_var,
            bm_dataset_name,
            bm_dataset_name,
            visit_var,
            paste(utils::capture.output(unique(ds[[visit_var]])), collapse = "\n")
          )
        )
      } else if (is.numeric(vals)) {
        CM$assert(
          container = err,
          cond = all(is.finite(vals)),
          msg = sprintf(
            paste(
              "The numeric visit variable `<b>%s</b>` in dataset `<b>%s</b>` contains non-finite (`NA`, `Inf`) values.",
              "The lineplot module does not support those, since they can't be placed along the X axis.<br>",
              "You can examine the affected variable with this command: <pre>unique(%s[['%s']])</pre>",
              "Notice the offending value in the resulting output:",
              "<pre>%s</pre>"
            ),
            visit_var,
            bm_dataset_name,
            bm_dataset_name,
            visit_var,
            paste(utils::capture.output(unique(ds[[visit_var]])), collapse = "\n")
          )
        )
      }
    }
  }

  # Validate default_visit_val contents
  if (OK[["visit_vars"]] && OK[["cdisc_visit_vars"]] && !is.null(default_visit_val)) {

    ds <- datasets[[bm_dataset_name]]

    CM$assert(
      container = err,
      cond = is.list(default_visit_val),
      msg = "default_visit_val must be a named list."
    )

    for (visit_var in names(default_visit_val)) {

      CM$assert(
        container = err,
        cond = visit_var %in% c(visit_vars, cdisc_visit_vars),
        msg = sprintf(
          "The visit variable '%s' specified in `default_visit_val` is not present in `visit_vars` or `cdisc_visit_vars`.",
          visit_var
        )
      )

      configured_values <- default_visit_val[[visit_var]]

      CM$assert(
        container = err,
        cond = !is.factor(configured_values),
        msg = sprintf(
          paste(
            "The default values supplied for visit variable '%s' in `default_visit_val` have been passed as a factor.",
            "The lineplot module expects character or numeric values.",
            "Please convert factors using <code>as.character()</code>."
          ),
          visit_var
        )
      )

    }
  }

  if (OK[["subjid_var"]] && OK[["par_var"]] && OK[["ref_line_vars"]]) {
    ds <- datasets[[bm_dataset_name]]

    for (ref_line_var in ref_line_vars){
      combinations <- unique(ds[c(subjid_var, par_var, ref_line_var)])
      # broad pass (any floating point difference is detected)
      dups <- duplicated(combinations[c(subjid_var, par_var)])
      if (any(dups)) {
        # narrow pass (floating point differences after the sixth decimal are dropped). Saves on float formatting
        combinations[[ref_line_var]] <- sprintf("%.6f", combinations[[ref_line_var]])
        combinations <- unique(combinations)
        dups <- (duplicated(combinations[c(subjid_var, par_var)]) |
                   duplicated(combinations[c(subjid_var, par_var)], fromLast = TRUE))
      }
      dup_df <- combinations[dups, ]


      CM$assert(
        container = err,
        cond = nrow(dup_df) == 0,
        msg = sprintf(
          paste(
            "The reference line variable `<b>%s</b>` in dataset `<b>%s</b>` is not constant for the following",
            "subjects and parameters:",
            "<pre>%s</pre>",
            "You can either remove the `<b>%s</b>` variable from the `ref_line_vars` parameter or preprocess the",
            "dataset to avoid this issue."
          ),
          ref_line_var,
          bm_dataset_name,
          paste(utils::capture.output(dup_df), collapse = "\n"),
          ref_line_var
        )
      )
    }
  }

  res <- err[["messages"]]
  return(res)
}
