# IDs
# BOXPLOT
BP <- poc( # nolint
  ID = poc( # nolint
    PAR_BUTTON = "par_button",
    PAR = "par",
    PAR_VALUE = "par_value",
    X_VAR = "x_var",
    X_VALS = "x_vals",
    ANLFL_FILTER = "anlfl_filter",
    PAR_TRANSFORM = "par_transform",
    GRP_BUTTON = "grp_button",
    MAIN_GRP = "main_grp",
    SUB_GRP = "sub_grp",
    PAGE_GRP = "page_grp",
    OTHER_BUTTON = "other_button",
    VIOLIN_CHECK = "violin_check",
    SHOW_POINTS_CHECK = "show_points_check",
    Y_PROJECTION_CHECK = "y_projection_check",
    RESIZE_CHECK = "resize_check",
    ZOOM_MULTIPLIER = "base_size",
    CHART = "chart",
    TAB_TABLES = "tab_tables",
    TABLE_PT_LISTING = "table_pt_listing",
    TABLE_BP_LISTING = "table_bp_listing",
    TABLE_COUNT = "table_count",
    TABLE_SUMMARY = "table_summary",
    TABLE_SIGNIFICANCE = "table_significance",
    SEL_SBJ_ID = "selected_subject_id",
    STORE = "store"
  ),
  VAL = poc( # nolint
    SUBSET_DEBOUNCE_TIME = 500
  ),
  MSG = poc( # nolint
    LABEL = poc(
      PAR_BUTTON = "Parameter",
      PAR = "Parameter",
      CAT = "Category",
      PAR_VALUE = "Value",
      X_VAR = "Select x-axis variable",
      X_VALS = "Select x-axis values",
      ANLFL_FILTER = "Analysis Flag Filter",
      PAR_TRANSFORM = "Transform",
      GRP_BUTTON = "Grouping",
      MAIN_GRP = "Group",
      SUB_GRP = "Subgroup",
      PAGE_GRP = "Page Group",
      OTHER_BUTTON = "Other",
      VIOLIN_CHECK = "Violin plot",
      SHOW_POINTS_CHECK = "Show individual points",
      Y_PROJECTION_CHECK = "Y-axis logarithmic projection",
      RESIZE_CHECK = "Resize plot to fit width",
      ZOOM_MULTIPLIER = "Zoom multiplier",
      TABLE_BP_LISTING = "Selected Boxplot Listing",
      TABLE_PT_LISTING = "Selected Participant Listing",
      TABLE_COUNT = "Data Count",
      TABLE_SUMMARY = "Data Summary",
      TABLE_SIGNIFICANCE = "Data Significance",
      STORE = "State"
    ),
    VALIDATE = poc(
      NO_CAT_SEL = "Select a category",
      NO_PAR_SEL = "Select a parameter",
      NO_VALUE_SEL = "Value selection does not exist",
      UKNOWN_VALUE_SEL = "Select a value",
      NO_X_VAR_SEL = "Select an x-axis variable",
      NO_X_AXIS_VAL_SEL = "Select one or more x-axis values",
      NO_MAIN_GROUP_SEL = "Select a group",
      NO_SUB_GROUP_SEL = "(Subgroup) Select a group",
      NO_PAGE_GROUP_SEL = "(Page group) Select a group",
      NOT_INVARIANT_N_SBJ = "The number of subjects differ between datasets",
      NON_POS_SIZE = "Figure size must be positive",
      X_COL_METRICS_NOT_IN_DS = "The selected column for the metrics X axis does not exist in the metrics dataset",
      N_SUBJECT_EMPTY_RESPONSES = function(x) {
        paste(x, "subjects with empty responses!")
      },
      CLICK_BP_LISTING = "Click on a boxplot to see listing",
      CLICK_PT_LISTING = "Click on a point to see listing"
    )
  )
)
# UI and server functions

#' Boxplot module
#'
#' @description
#'
#' `mod_boxplot` is a Shiny module prepared to display data with boxplot charts with different levels of grouping.
#' It also includes a set of listings with information about the population, distribution and statistical comparisons.
#'
#' @name mod_boxplot
#' @inheritParams boxplot_server
#'
#' @keywords main
#'
NULL

#' Boxplot UI function
#' @param id Shiny ID `[character(1)]`
#' @param allow_pvalue `[logical(1)]`
#'
#' If `FALSE`, the significance table (containing p-values comparing groups) is not displayed
#'
#' @param allow_violin `[logical(1)]`
#'
#' If `FALSE`, the violin plot option is not displayed
#'
#' @keywords developers
#' @export
boxplot_UI <- function(id, allow_pvalue = TRUE, allow_violin = TRUE) { # nolint
  # UI ----
  ns <- shiny::NS(id)

  parameter_menu <- drop_menu_helper(
    ns(BP$ID$PAR_BUTTON), BP$MSG$LABEL$PAR_BUTTON,
    parameter_UI(id = ns(BP$ID$PAR)),
    col_menu_UI(id = ns(BP$ID$PAR_VALUE)),
    col_menu_UI(id = ns(BP$ID$X_VAR)),
    val_menu_UI(id = ns(BP$ID$X_VALS)),
    col_menu_UI(id = ns(BP$ID$ANLFL_FILTER))
  )

  group_menu <- drop_menu_helper(
    ns(BP$ID$GRP_BUTTON), BP$MSG$LABEL$GRP_BUTTON,
    col_menu_UI(id = ns(BP$ID$MAIN_GRP)),
    col_menu_UI(id = ns(BP$ID$SUB_GRP)),
    col_menu_UI(id = ns(BP$ID$PAGE_GRP))
  )

  other_menu <- drop_menu_helper(
    ns(BP$ID$OTHER_BUTTON), BP$MSG$LABEL$OTHER_BUTTON,
    if (allow_violin) shiny::checkboxInput(inputId = ns(BP$ID$VIOLIN_CHECK), BP$MSG$LABEL$VIOLIN_CHECK),
    shiny::checkboxInput(inputId = ns(BP$ID$SHOW_POINTS_CHECK), BP$MSG$LABEL$SHOW_POINTS_CHECK),
    shiny::checkboxInput(inputId = ns(BP$ID$Y_PROJECTION_CHECK), BP$MSG$LABEL$Y_PROJECTION_CHECK),
    shiny::hr(),
    shiny::checkboxInput(inputId = ns(BP$ID$RESIZE_CHECK), BP$MSG$LABEL$RESIZE_CHECK, value = TRUE),
    shiny::sliderInput(
      inputId = ns(BP$ID$ZOOM_MULTIPLIER),
      label = BP$MSG$LABEL$ZOOM_MULTIPLIER,
      min = 0.3,
      max = 5.0,
      value = 1.0
    )
  )

  state_menu <- drop_menu_helper(
    ns(BP$ID$STORE), BP$MSG$LABEL$STORE,
    store_ui(ns("store"))
  )

  top_menu <- shiny::tagList(
    add_top_menu_dependency(),
    fontawesome::fa_html_dependency(),
    parameter_menu,
    group_menu,
    state_menu,
    other_menu
  )

  # Charts and tables ----

  chart <- shiny::div(
    #style = "height: 70vh",
    #style = "height: 70vh; overflow-y: auto; border: 1px solid #eee; padding: 10px;",
    style = "height: 70vh; overflow-x: auto; overflow-y: auto; border: 1px solid #eee; padding: 10px;",
    gdtools::liberationsansHtmlDependency(),
    #ggiraph::girafeOutput(outputId = ns(BP$ID$CHART), width = "100%", height = "100%")
    ggiraph::girafeOutput(outputId = ns(BP$ID$CHART), height = "100%")
  )

  tables <- shiny::tabsetPanel(
    id = ns(BP$ID$TAB_TABLES),
    shiny::tabPanel(
      BP$MSG$LABEL$TABLE_BP_LISTING,
      DT::DTOutput(ns(BP$ID$TABLE_BP_LISTING))
    ),
    shiny::tabPanel(
      BP$MSG$LABEL$TABLE_PT_LISTING,
      DT::DTOutput(ns(BP$ID$TABLE_PT_LISTING))
    ),
    shiny::tabPanel(
      BP$MSG$LABEL$TABLE_COUNT,
      DT::DTOutput(ns(BP$ID$TABLE_COUNT))
    ),
    shiny::tabPanel(
      BP$MSG$LABEL$TABLE_SUMMARY,
      DT::DTOutput(ns(BP$ID$TABLE_SUMMARY))
    ),
    if (allow_pvalue) {
      shiny::tabPanel(
        BP$MSG$LABEL$TABLE_SIGNIFICANCE,
        DT::DTOutput(ns(BP$ID$TABLE_SIGNIFICANCE))
      )
    }
  )

  #   # main_ui ----

  main_ui <- shiny::tagList(
    add_warning_mark_dependency(),
    shiny::div(top_menu, class = "bp_top_menu_bar"),
    chart,
    tables
  )

  if (..__is_db()) {
    ..__db_UI(ns("debug"), main_ui, stacked = TRUE) # Debugging
  } else {
    main_ui
  }

}

#' Boxplot server function
#' @keywords developers
#'
#' @description
#'
#' ## Input dataframes:
#'
#' ### bm_dataset
#'
#' It expects a dataset similar to
#' https://www.cdisc.org/kb/examples/adam-basic-data-structure-bds-using-paramcd-80288192 ,
#' 1 record per subject per parameter per value of the selected x-axis variable.
#'
#' It must contain, at least, the columns passed in the parameters, `subjid_var`, `cat_var`, `par_var`,
#' `x_axis_vars` and `value_vars`. These correspond respectively to the subject identifier,
#' parameter category, parameter, x-axis grouping variables, and parameter values.
#'
#' ### group_dataset
#'
#' It expects a dataset with an structure similar to
#' https://www.cdisc.org/kb/examples/adam-subject-level-analysis-adsl-dataset-80283806 ,
#' one record per subject.
#'
#' It must contain, at least, the column passed in the parameter, `subjid_var`.
#'
#' @param id Shiny ID `[character(1)]`
#'
#' @param bm_dataset,group_dataset `[data.frame()]`
#'
#' Dataframes as described in the `Input dataframes` section
#'
#' @param dataset_name `[shiny::reactive(*)]`
#'
#' a reactive indicating when the dataset has possibly changed its columns
#'
#' @param cat_var,par_var `[character(1)]`
#'
#' Columns from `bm_dataset` that correspond to the parameter category and parameter
#'
#' @param x_axis_vars `[character(n)]`
#'
#' Columns from `bm_dataset` that correspond to x-axis variables
#'
#' @param value_vars `[character(n)]`
#'
#' Columns from `bm_dataset` that correspond to values of the parameters
#'
#' @param anlfl_vars `[character(n)]`
#'
#' Columns from `bm_dataset` that correspond to analysis flags
#'
#' @param quantile_type `[integer(1)]`
#'
#' Quantile algorithm type passed to \code{\link[stats]{quantile}}
#' (an integer between 1 and 9, default 7).
#'
#' @param subjid_var `[character(1)]`
#'
#' Column corresponding to subject ID
#'
#' @param on_sbj_click `[function()]`
#'
#' Function to invoke when a subject is clicked in the single subject listing
#'
#' @param default_cat,default_par,default_x_axis_var,default_value,default_main_group,default_sub_group,default_page_group `[character(1)|NULL]`
#'
#' Default values for the selectors
#'
#' @param default_x_axis_vals  `[character(n)|NULL]`
#'
#' Default values for the x-axis variable
#'
#' @param allow_pvalue `[logical(1)]`
#'
#' If `FALSE`, the significance table (containing p-values comparing groups) is not displayed
#'
#' @param allow_violin `[logical(1)]`
#'
#' If `FALSE`, the violin plot option is not displayed and violin plots cannot be shown
#'
#' @export
#'
boxplot_server <- function(id,
                           bm_dataset,
                           group_dataset,
                           dataset_name = shiny::reactive(character(0)),
                           cat_var = "PARCAT",
                           par_var = "PARAM",
                           value_vars = "AVAL",
                           x_axis_vars = NULL,
                           anlfl_vars = NULL,
                           subjid_var = "USUBJID",
                           quantile_type = 7L,
                           allow_pvalue = TRUE,
                           allow_violin = TRUE,
                           default_cat = NULL,
                           default_par = NULL,
                           default_x_axis_var = NULL,
                           default_x_axis_vals = NULL,
                           default_value = NULL,
                           default_main_group = NULL,
                           default_sub_group = NULL,
                           default_page_group = NULL,
                           on_sbj_click = function(x) NULL) {
  # All these are covered by check_mod_boxplot_auto
  ac <- checkmate::makeAssertCollection()
  # id assert ---- It goes on its own as id is used to provide context to the other assertions
  checkmate::assert_string(id, min.chars = 1, add = ac)
  # non reactive asserts
  ###### Check types of reactive variables, pred_dataset, ...
  checkmate::assert_string(cat_var, min.chars = 1, add = ac)
  checkmate::assert_string(par_var, min.chars = 1, add = ac)
  checkmate::assert_character(anlfl_vars, min.chars = 1, null.ok = TRUE,
                              any.missing = FALSE, unique = TRUE, add = ac)
  checkmate::assert_character(default_cat, min.chars = 1, null.ok = TRUE, add = ac)
  checkmate::assert_character(default_par, min.chars = 1, null.ok = TRUE, add = ac)
  checkmate::assert_character(default_x_axis_vals, min.chars = 1, any.missing = FALSE, null.ok = TRUE, add = ac)
  checkmate::assert_string(default_value, min.chars = 1, null.ok = TRUE, add = ac)
  checkmate::assert_string(default_main_group, min.chars = 1, null.ok = TRUE, add = ac)
  checkmate::assert_string(default_sub_group, min.chars = 1, null.ok = TRUE, add = ac)
  checkmate::assert_string(default_page_group, min.chars = 1, null.ok = TRUE, add = ac)
  checkmate::assert_character(
    value_vars,
    min.chars = 1, any.missing = FALSE,
    all.missing = FALSE, unique = TRUE, min.len = 1, add = ac
  )
  checkmate::assert_character(x_axis_vars, min.chars = 1, any.missing = FALSE, null.ok = FALSE, add = ac)
  checkmate::assert_string(subjid_var, min.chars = 1, add = ac)
  checkmate::assert_logical(allow_pvalue, len = 1, any.missing = FALSE, add = ac)
  checkmate::assert_logical(allow_violin, len = 1, any.missing = FALSE, add = ac)

  checkmate::reportAssertions(ac)
  # module constants ----
  VAR <- poc( # nolint Parameters from the function that will be considered constant across the function
    CAT = cat_var,
    PAR = par_var,
    VAL = value_vars,
    XAX = x_axis_vars,
    SBJ = subjid_var
  )

  module <- function(input, output, session) {
    # sessions ----
    ns <- session[["ns"]]

    # Ensure font "Liberation Sans" is registered, so it can be used by {{ggiraph}}
    gdtools::register_liberationsans()

    # dataset validation ----

    v_group_dataset <- shiny::reactive(
      {
        # Covered by check_mod_boxplot_auto (except for min.rows, which is filter-dependent)
        ac <- checkmate::makeAssertCollection()
        checkmate::assert_data_frame(group_dataset(), .var.name = ns("group_dataset"))
        checkmate::assert_names(
          names(group_dataset()),
          type = "unique",
          must.include = c(VAR$SBJ),
          .var.name = ns("group_dataset")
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
        # Covered by check_mod_boxplot_auto (except for unique_par_names, which is _mostly_ covered by #ahwopu)
        ac <- checkmate::makeAssertCollection()
        checkmate::assert_data_frame(bm_dataset(), .var.name = ns("group_dataset"))
        checkmate::assert_names(
          names(bm_dataset()),
          type = "unique",
          must.include = c(
            VAR$CAT,
            VAR$PAR,
            VAR$SBJ,
            VAR$XAX,
            VAR$VAL
          ),
          .var.name = ns("bm_dataset")
        )

        if (nrow(bm_dataset()) > 0) {
          unique_par_names <- bm_dataset() |>
            dplyr::distinct(dplyr::across(c(VAR$CAT, VAR$PAR))) |>
            dplyr::group_by(dplyr::across(c(VAR$PAR))) |>
            dplyr::tally() |>
            dplyr::pull(.data[["n"]]) |>
            max()

          unique_par_names <- unique_par_names == 1
          checkmate::assert_true(unique_par_names, .var.name = ns("bm_dataset"))
        }

        checkmate::assert_factor(bm_dataset()[[VAR$SBJ]], .var.name = ns("bm_dataset"))

        checkmate::reportAssertions(ac)

        shiny::validate(
          shiny::need(
            nrow(bm_dataset()) > 0,
            "Parameter dataset has 0 rows"
          )
        )

        bm_dataset()
      },
      label = ns("v_bm_dataset")
    )

    # input

    inputs <- list()
    inputs[[BP$ID$X_VAR]] <- col_menu_server(
      id = BP$ID$X_VAR,
      data = v_bm_dataset,
      label = BP$MSG$LABEL$X_VAR,
      include_none = FALSE,
      include_func = function(x, name) {
        (is.factor(x) || is.character(x) || is.numeric(x)) && name %in% x_axis_vars
      },
      default = default_x_axis_var
    )

    inputs[[BP$ID$MAIN_GRP]] <- col_menu_server(
      id = BP$ID$MAIN_GRP,
      data = v_group_dataset,
      label = "Select a grouping variable",
      include_func = function(x) {
        is.factor(x) || is.character(x)
      },
      default = default_main_group
    )
    inputs[[BP$ID$SUB_GRP]] <- col_menu_server(
      id = BP$ID$SUB_GRP,
      data = v_group_dataset,
      label = "Select a sub grouping variable",
      include_func = function(x) {
        is.factor(x) || is.character(x)
      },
      default = default_sub_group
    )
    inputs[[BP$ID$PAGE_GRP]] <- col_menu_server(
      id = BP$ID$PAGE_GRP,
      data = v_group_dataset,
      label = "Select a page grouping variable",
      include_func = function(x) {
        is.factor(x) || is.character(x)
      },
      default = default_page_group
    )
    inputs[[BP$ID$PAR]] <- parameter_server(
      id = BP$ID$PAR,
      data = v_bm_dataset,
      cat_var = VAR$CAT,
      par_var = VAR$PAR,
      default_cat = default_cat,
      default_par = default_par
    )
    inputs[[BP$ID$X_VALS]] <- val_menu_server(
      id = BP$ID$X_VALS,
      label = BP$MSG$LABEL$X_VALS,
      data = v_bm_dataset,
      var = inputs[[BP$ID$X_VAR]],
      default = default_x_axis_vals,
      multiple = TRUE,
      use_picker = TRUE,
      all_on_change = FALSE
    )
    inputs[[BP$ID$PAR_VALUE]] <- col_menu_server(
      id = BP$ID$PAR_VALUE,
      data = v_bm_dataset,
      label = BP$MSG$LABEL$PAR_VALUE,
      include_func = function(val, name) {
        name %in% VAR$VAL
      },
      include_none = FALSE,
      default = default_value
    )

    # analysis flag filter input
    if (!is.null(anlfl_vars) && length(anlfl_vars) > 0) {
      inputs[[BP$ID$ANLFL_FILTER]] <- col_menu_server(
        id = BP$ID$ANLFL_FILTER,
        data = v_bm_dataset,
        label = BP$MSG$LABEL$ANLFL_FILTER,
        include_func = function(x, name) name %in% anlfl_vars,
        include_none = FALSE,
        default = anlfl_vars[1]
      )
    }

    inputs[[BP$ID$VIOLIN_CHECK]] <- shiny::reactive({
      if (allow_violin) input[[BP$ID$VIOLIN_CHECK]] else FALSE
    })
    inputs[[BP$ID$SHOW_POINTS_CHECK]] <- shiny::reactive({
      input[[BP$ID$SHOW_POINTS_CHECK]]
    })
    inputs[[BP$ID$Y_PROJECTION_CHECK]] <- shiny::reactive({
      input[[BP$ID$Y_PROJECTION_CHECK]]
    })
    inputs[[BP$ID$RESIZE_CHECK]] <- shiny::reactive({
      input[[BP$ID$RESIZE_CHECK]]
    })
    inputs[[BP$ID$ZOOM_MULTIPLIER]] <- shiny::reactive({
      input[[BP$ID$ZOOM_MULTIPLIER]]
    })

    # Reactivity must be solved inside otherwise the function does not depend on the value
    sv_not_empty <- function(input, ..., msg) {
      function(x) {
        if (test_not_empty(input())) NULL else msg
      }
    }

    # We listen to button presses shiny::reactive(input[[BP$ID$PAR_BUTTON]]) because when the app starts the element\
    # inside the dropdown menu are not present
    # Therefore on the first pass the styles are not applied because they are not present until the first click on the
    # menus happen
    # We also listen to dataset changes, as the par selector elements are drawn using shinyoutput it may be the case
    # that the following happens
    # A dataset loads, the invalidation rules are applied, dataset changes, the selector is redrawn but with no
    # invalidation decoration
    # but because there is no change in the output the rules are not reapplied and invalidation decoration is not
    # applied.

    param_iv <- shinyvalidate::InputValidator$new()
    param_iv$add_rule(
      get_id(inputs[[BP$ID$PAR]])[["cat"]],
      sv_not_empty(
        inputs[[BP$ID$PAR]][["cat"]],
        msg = BP$MSG$VALIDATE$NO_CAT_SEL
      )
    )
    param_iv$add_rule(
      get_id(inputs[[BP$ID$PAR]])[["par"]],
      sv_not_empty(
        inputs[[BP$ID$PAR]][["par"]],
        msg = BP$MSG$VALIDATE$NO_PAR_SEL
      )
    )
    param_iv$add_rule(
      get_id(inputs[[BP$ID$X_VALS]]),
      sv_not_empty(
        inputs[[BP$ID$X_VALS]],
        msg = BP$MSG$VALIDATE$NO_X_AXIS_VAL_SEL
      )
    )
    param_iv$add_rule(
      get_id(inputs[[BP$ID$PAR_VALUE]]),
      sv_not_empty(
        inputs[[BP$ID$PAR_VALUE]],
        msg = BP$MSG$VALIDATE$NO_VALUE_SEL
      )
    )
    param_iv$enable()

    group_iv <- shinyvalidate::InputValidator$new()
    group_iv$add_rule(
      get_id(inputs[[BP$ID$X_VAR]]),
      sv_not_empty(
        inputs[[BP$ID$X_VAR]],
        msg = BP$MSG$VALIDATE$NO_X_VAR_SEL
      )
    )
    group_iv$add_rule(
      get_id(inputs[[BP$ID$MAIN_GRP]]),
      sv_not_empty(
        inputs[[BP$ID$MAIN_GRP]],
        msg = BP$MSG$VALIDATE$NO_MAIN_GROUP_SEL
      )
    )
    group_iv$add_rule(
      get_id(inputs[[BP$ID$SUB_GRP]]),
      sv_not_empty(
        inputs[[BP$ID$SUB_GRP]],
        msg = BP$MSG$VALIDATE$NO_SUB_GROUP_SEL
      )
    )
    group_iv$add_rule(
      get_id(inputs[[BP$ID$PAGE_GRP]]),
      sv_not_empty(
        inputs[[BP$ID$PAGE_GRP]],
        msg = BP$MSG$VALIDATE$NO_PAGE_GROUP_SEL
      )
    )
    group_iv$enable()

    shiny::observeEvent(param_iv$is_valid(), {
      session$sendCustomMessage(
        "dv_bm_toggle_warning_mark",
        list(
          id = ns(BP$ID$PAR_BUTTON),
          add_mark = !param_iv$is_valid()
        )
      )
    })

    shiny::observeEvent(group_iv$is_valid(), {
      session$sendCustomMessage(
        "dv_bm_toggle_warning_mark",
        list(
          id = ns(BP$ID$GRP_BUTTON),
          add_mark = !group_iv$is_valid()
        )
      )
    })

    # input validation

    v_input_subset <- shiny::reactive(
      {
        shiny::validate(
          shiny::need(
            param_iv$is_valid() && group_iv$is_valid(),
            "Current selection cannot produce an output, please review menu feedback"
          )
        )

        subset_inputs <- c(BP$ID$PAR, BP$ID$X_VALS, BP$ID$PAR_VALUE, BP$ID$X_VAR, BP$ID$MAIN_GRP, BP$ID$SUB_GRP, BP$ID$PAGE_GRP)
        if (!is.null(inputs[[BP$ID$ANLFL_FILTER]])) {
          subset_inputs <- c(subset_inputs, BP$ID$ANLFL_FILTER)
        }

        resolve_reactives <- function(x) {
          if (is.list(x)) {
            return(purrr::map(x, resolve_reactives))
          }
          x()
        }
        resolve_reactives(inputs[subset_inputs])
      },
      label = ns("inputs")
    ) |>
      shiny::debounce(BP$VAL$SUBSET_DEBOUNCE_TIME)

    # data reactives
    data_subset <- shiny::reactive({
      # Reactive is resolved first as nested reactives do no "react"
      # (pun intented) properly when used inside dplyr::filter
      # The suspect is NSE, but further testing is needed.
      l_inputs <- v_input_subset()
      group_vect <- drop_nones(
        stats::setNames(
          c(l_inputs[[BP$ID$MAIN_GRP]], l_inputs[[BP$ID$SUB_GRP]], l_inputs[[BP$ID$PAGE_GRP]]),
          c(CNT$MAIN_GROUP, CNT$SUB_GROUP, CNT$PAGE_GROUP)
        )
      )

      bp_subset_data(
        cat = l_inputs[[BP$ID$PAR]][["cat"]],
        cat_col = VAR$CAT,
        par = l_inputs[[BP$ID$PAR]][["par"]],
        par_col = VAR$PAR,
        val_col = l_inputs[[BP$ID$PAR_VALUE]],
        vis = l_inputs[[BP$ID$X_VALS]],
        vis_col = l_inputs[[BP$ID$X_VAR]],
        group_vect = group_vect,
        bm_ds = v_bm_dataset(),
        group_ds = v_group_dataset(),
        subj_col = VAR$SBJ,
        anlfl_col = l_inputs[[BP$ID$ANLFL_FILTER]]
      )
    })

    bp_title_data <- shiny::reactive({
      l_inputs <- v_input_subset()
      c(
        list(
          par = get_lbl_robust(v_bm_dataset(), VAR$PAR),
          par_value = get_lbl_robust(v_bm_dataset(), l_inputs[[BP$ID$PAR_VALUE]]),
          x_axis_var = get_lbl_robust(v_bm_dataset(), l_inputs[[BP$ID$X_VAR]])
        ),
        lapply(list(
          main_grp = l_inputs[[BP$ID$MAIN_GRP]],
          sub_grp = l_inputs[[BP$ID$SUB_GRP]],
          page_grp = l_inputs[[BP$ID$PAGE_GRP]]
        ), \(x) if (x == "None") x else get_lbl_robust(v_group_dataset(), x))
      )
    })

    # Define the girafe selection input ID
    sel_input_id <- paste0(BP$ID$CHART, "_selected")

    # !!! COMMENT NEEDED HERE
    ggplot_object <- shiny::reactive({
      boxplot_ggplot(
        ds = data_subset(),
        violin = inputs[[BP$ID$VIOLIN_CHECK]](),
        show_points = inputs[[BP$ID$SHOW_POINTS_CHECK]](),
        log_project_y = inputs[[BP$ID$Y_PROJECTION_CHECK]](),
        title_data = bp_title_data()
      )
    })

    # !!! COMMENT NEEDED HERE
    plot_dim <- shiny::reactive({
      boxplot_dim(
        ggobj = ggplot_object(),
        base_size = 12,
        zoom_multiplier = inputs[[BP$ID$ZOOM_MULTIPLIER]]()
      )
    })

    # List of output arguments
    output_arguments <- list()

    # box plot ----
    output_arguments[[BP$ID$CHART]] <- list(arguments = list(), render = NA)
    output_arguments[[BP$ID$CHART]][["arguments"]] <- shiny::reactive({
      list(
        ggobj = ggplot_object(),
        width_svg = plot_dim()[["width_svg"]],
        height_svg = plot_dim()[["height_svg"]],
        rescale = inputs[[BP$ID$RESIZE_CHECK]](),
        selected_data_ids = shiny::isolate(input[[sel_input_id]])
        # ds = data_subset(),
        # violin = inputs[[BP$ID$VIOLIN_CHECK]](),
        # show_points = inputs[[BP$ID$SHOW_POINTS_CHECK]](),
        # log_project_y = inputs[[BP$ID$Y_PROJECTION_CHECK]](),
        # rescale = inputs[[BP$ID$RESIZE_CHECK]](),
        # zoom_multiplier = inputs[[BP$ID$ZOOM_MULTIPLIER]](),
        # title_data = bp_title_data(),
        # selected_data_ids = shiny::isolate(input[[sel_input_id]])
      )
    })

    if (is_shiny_test_mode()) {
      output_arguments[[BP$ID$CHART]][["render"]] <- shiny::reactive(
        do.call(bp_get_boxplot_output, output_arguments[[BP$ID$CHART]][["arguments"]]())
      )
    }

    output[[BP$ID$CHART]] <- ggiraph::renderGirafe({
      do.call(bp_get_boxplot_output, output_arguments[[BP$ID$CHART]][["arguments"]]())
    })

    # Save last selected subject and box
    selected_sbj <- shiny::reactiveVal(NULL)
    selected_box <- shiny::reactiveVal(NULL)

    # Remove box selection when grouping changes
    shiny::observeEvent({
      l_inputs <- v_input_subset()
      list(l_inputs[[BP$ID$MAIN_GRP]],
           l_inputs[[BP$ID$SUB_GRP]],
           l_inputs[[BP$ID$PAGE_GRP]],
           l_inputs[[BP$ID$X_VAR]])
    }, {
      selected_box(NULL)
    }, ignoreInit = TRUE)

    # Process point/box selection made on boxplot
    shiny::observeEvent(input[[sel_input_id]], {
      sel <- input[[sel_input_id]]

      # If there is a single selection which is then deselected, clear the
      # reactive values that drive the rendering of the associated listings.
      if (is.null(sel)) {
        selected_sbj(NULL)
        selected_box(NULL)
      }

      shiny::req(sel)

      # Deal with latest selection or deselection
      latest <- utils::tail(sel, 1)
      if (startsWith(latest, "BOX||")) {
        if (is.null(selected_box()) || latest != selected_box()) {
          selected_box(latest)
          shiny::updateTabsetPanel(
            session = session,
            inputId = BP$ID$TAB_TABLES,
            selected = BP$MSG$LABEL$TABLE_BP_LISTING
          )
        }
        kept_point <- sel[!startsWith(sel, "BOX||")]
        updated_sel <- c(kept_point, latest)
        if (length(kept_point) == 0) selected_sbj(NULL)
      } else {
        if (is.null(selected_sbj()) || latest != selected_sbj()) {
          selected_sbj(latest)
          shiny::updateTabsetPanel(
            session = session,
            inputId = BP$ID$TAB_TABLES,
            selected = BP$MSG$LABEL$TABLE_PT_LISTING
          )
        }
        kept_box <- sel[startsWith(sel, "BOX||")]
        updated_sel <- c(kept_box, latest)
        if (length(kept_box) == 0) selected_box(NULL)
      }

      # Push the updated selections back to girafe object
      if (!identical(updated_sel, sel)) {
        session$sendCustomMessage(
          type = paste0(session$ns(BP$ID$CHART), "_set"),
          message = updated_sel
        )
      }
    }, ignoreNULL = FALSE)

    # Get rows from data corresponding to subject identifier of clicked point
    subject_df <- shiny::reactive({
      shiny::validate(shiny::need(selected_sbj(), BP$MSG$VALIDATE$CLICK_PT_LISTING))
      bp_listings_table(data_subset(), selected_sbj(), !is.null(on_sbj_click), session[["ns"]](BP$ID$SEL_SBJ_ID))
    })

    # Get rows from data corresponding to clicked boxplot
    box_df <- shiny::reactive({
      shiny::validate(shiny::need(selected_box(), BP$MSG$VALIDATE$CLICK_BP_LISTING))
      bp_listings_table(data_subset(), selected_box(), !is.null(on_sbj_click), session[["ns"]](BP$ID$SEL_SBJ_ID))
    })

    # Boxplot listing table ----

    output_arguments[[BP$ID$TABLE_BP_LISTING]] <- list(arguments = list(), render = NA)
    output_arguments[[BP$ID$TABLE_BP_LISTING]][["arguments"]] <- shiny::reactive(list(ds = box_df()))

    if (is_shiny_test_mode()) {
      output_arguments[[BP$ID$TABLE_BP_LISTING]][["render"]] <- shiny::reactive({
        do.call(bp_get_listings_output, output_arguments[[BP$ID$TABLE_BP_LISTING]][["arguments"]]())
      })
    }

    output[[BP$ID$TABLE_BP_LISTING]] <- DT::renderDT({
      do.call(bp_get_listings_output, output_arguments[[BP$ID$TABLE_BP_LISTING]][["arguments"]]())
    })

    # Participant listing table ----

    output_arguments[[BP$ID$TABLE_PT_LISTING]] <- list(arguments = list(), render = NA)
    output_arguments[[BP$ID$TABLE_PT_LISTING]][["arguments"]] <- shiny::reactive(list(ds = subject_df()))

    if (is_shiny_test_mode()) {
      output_arguments[[BP$ID$TABLE_PT_LISTING]][["render"]] <- shiny::reactive({
        do.call(bp_get_listings_output, output_arguments[[BP$ID$TABLE_PT_LISTING]][["arguments"]]())
      })
    }

    output[[BP$ID$TABLE_PT_LISTING]] <- DT::renderDT({
      do.call(bp_get_listings_output, output_arguments[[BP$ID$TABLE_PT_LISTING]][["arguments"]]())
    })

    # count table
    output_arguments[[BP$ID$TABLE_COUNT]] <- list(arguments = list(), render = NA)
    output_arguments[[BP$ID$TABLE_COUNT]][["arguments"]] <- shiny::reactive(
      list(
        ds = data_subset()
      )
    )
    if (is_shiny_test_mode()) {
      output_arguments[[BP$ID$TABLE_COUNT]][["render"]] <- shiny::reactive({
        do.call(bp_get_count_output, output_arguments[[BP$ID$TABLE_COUNT]][["arguments"]]())
      })
    }
    output[[BP$ID$TABLE_COUNT]] <- DT::renderDT({
      do.call(bp_get_count_output, output_arguments[[BP$ID$TABLE_COUNT]][["arguments"]]())
    })

    # summary table
    output_arguments[[BP$ID$TABLE_SUMMARY]] <- list(arguments = list(), render = NA)
    output_arguments[[BP$ID$TABLE_SUMMARY]][["arguments"]] <- shiny::reactive(
      list(
        ds = data_subset(),
        quantile_type = quantile_type
      )
    )
    if (is_shiny_test_mode()) {
      output_arguments[[BP$ID$TABLE_SUMMARY]][["render"]] <- shiny::reactive({
        do.call(bp_get_summary_output, output_arguments[[BP$ID$TABLE_SUMMARY]][["arguments"]]())
      })
    }
    output[[BP$ID$TABLE_SUMMARY]] <- DT::renderDT({
      do.call(bp_get_summary_output, output_arguments[[BP$ID$TABLE_SUMMARY]][["arguments"]]())
    })

    # significance table
    if (allow_pvalue) {
      output_arguments[[BP$ID$TABLE_SIGNIFICANCE]] <- list(arguments = list(), render = NA)
      output_arguments[[BP$ID$TABLE_SIGNIFICANCE]][["arguments"]] <- shiny::reactive(
        list(
          ds = data_subset()
        )
      )
      if (is_shiny_test_mode()) {
        output_arguments[[BP$ID$TABLE_SIGNIFICANCE]][["render"]] <- shiny::reactive({
          do.call(bp_get_significance_output, output_arguments[[BP$ID$TABLE_SIGNIFICANCE]][["arguments"]]())
        })
      }
      output[[BP$ID$TABLE_SIGNIFICANCE]] <- DT::renderDT({
        do.call(bp_get_significance_output, output_arguments[[BP$ID$TABLE_SIGNIFICANCE]][["arguments"]]())
      })
    }

    # state store

    loaded_state <- store_server(
      "store",
      shiny::reactive({
        resolve_reactives <- function(x) {
          if (is.list(x)) {
            return(purrr::map(x, resolve_reactives))
          }
          x()
        }
        purrr::possibly(resolve_reactives, otherwise = NULL)(inputs)
      })
    )

    shiny::observeEvent(loaded_state(), {
      get_update(inputs[[BP$ID$X_VAR]])[["val"]](selected = loaded_state()[[BP$ID$X_VAR]])
      get_update(inputs[[BP$ID$MAIN_GRP]])[["val"]](selected = loaded_state()[[BP$ID$MAIN_GRP]])
      get_update(inputs[[BP$ID$SUB_GRP]])[["val"]](selected = loaded_state()[[BP$ID$SUB_GRP]])
      get_update(inputs[[BP$ID$PAGE_GRP]])[["val"]](selected = loaded_state()[[BP$ID$PAGE_GRP]])
      get_update(inputs[[BP$ID$PAR]])[["val"]](
        cat_selected = loaded_state()[[BP$ID$PAR]][["cat"]],
        par_selected = loaded_state()[[BP$ID$PAR]][["par"]]
      )
      get_update(inputs[[BP$ID$X_VALS]])[["val"]](selected = loaded_state()[[BP$ID$X_VALS]])
      get_update(inputs[[BP$ID$PAR_VALUE]])[["val"]](selected = loaded_state()[[BP$ID$PAR_VALUE]])
      if (allow_violin) {
        shiny::updateCheckboxInput(inputId = BP$ID$VIOLIN_CHECK, value = loaded_state()[[BP$ID$VIOLIN_CHECK]])
      }
      shiny::updateCheckboxInput(inputId = BP$ID$SHOW_POINTS_CHECK, value = loaded_state()[[BP$ID$SHOW_POINTS_CHECK]])
    })

    # debug tab
    if (..__is_db()) {
      ..__db_server(
        id = "debug",
        debug_list = list(
          list(
            name = "Data subset",
            ui = DT::DTOutput,
            server = DT::renderDT({
              data_subset()
            })
          )
        )
      )
    }

    # test values
    shiny::exportTestValues(
      output_arguments = output_arguments
    )

    # Shiny module server function - return selected subject ----

    res <- NULL
    if (!is.null(on_sbj_click)) {
      res <- shiny::eventReactive(input[[BP$ID$SEL_SBJ_ID]], {
        on_sbj_click()
        input[[BP$ID$SEL_SBJ_ID]]
      })
    }

    return(res)
  }

  shiny::moduleServer(id, module)
}

#' Invoke boxplot module
#'
#' @param module_id `[character(1)]`
#'
#' Module Shiny id
#'
#' @param bm_dataset_name,group_dataset_name `[character(1)]`
#'
#' Name of the dataset
#'
#' @param receiver_id `[character(1)]`
#'
#' Shiny ID of the module receiving the selected subject ID in the data listing. This ID must
#' be present in the app or be NULL.
#'
#' @param visit_var
#'
#' Deprecated. Use `x_axis_vars`.
#'
#' @param default_visit
#'
#' Deprecated. Use `default_x_axis_vals`.
#'
#' @param server_wrapper_func `[function]`
#'
#' A function that will be applied to the server returned value. Its default value will work for the current cases.
#'
#' @inheritParams boxplot_server
#'
#' @name mod_boxplot
#'
#' @keywords main
#'
#' @export
mod_boxplot <- function(module_id,
                        bm_dataset_name,
                        group_dataset_name,
                        receiver_id = NULL,
                        cat_var = "PARCAT",
                        par_var = "PARAM",
                        value_vars = "AVAL",
                        x_axis_vars = NULL,
                        visit_var = NULL,
                        anlfl_vars = NULL,
                        subjid_var = "SUBJID",
                        quantile_type = 7L,
                        default_cat = NULL,
                        default_par = NULL,
                        default_x_axis_var = NULL,
                        default_x_axis_vals = NULL,
                        default_visit = NULL,
                        default_value = NULL,
                        default_main_group = NULL,
                        default_sub_group = NULL,
                        default_page_group = NULL,
                        server_wrapper_func = function(x) list(subj_id = x),
                        allow_pvalue = TRUE,
                        allow_violin = TRUE) {

  # temporary backward compatibility for visit_var and default_visit
  if (!is.null(visit_var)) {

    .Deprecated(
      new = "x_axis_vars",
      msg = "'visit_var' is deprecated. Use 'x_axis_vars' instead."
    )

    x_axis_vars <- visit_var
  }

  if (!is.null(default_visit)) {

    .Deprecated(
      new = "default_x_axis_vals",
      msg = "'default_visit' is deprecated. Use 'default_x_axis_vals' instead."
    )

    default_x_axis_vals <- default_visit
  }

  # this is needed here while the backward compatibility is supported
  # has to be added to the argument after deprecation is removed
  # NOTE:
  # This logic must mirror the x-axis resolution performed
  # in check_mod_boxplot(). Keep both implementations synchronized.
  if (is.null(x_axis_vars)) {
    x_axis_vars <- "AVISIT"
  }

  mod <- list(
    ui = function(module_id) {
      boxplot_UI(id = module_id, allow_pvalue = allow_pvalue, allow_violin = allow_violin)
    },
    server = function(afmm) {
      if (is.null(receiver_id)) {
        on_sbj_click_fun <- function() NULL
      } else {
        on_sbj_click_fun <- function() {
          afmm[["utils"]][["switch2mod"]](receiver_id)
        }
      }

      server_wrapper_func(
        boxplot_server(
          id = module_id,
          bm_dataset = shiny::reactive(afmm[["filtered_dataset_list"]]()[[bm_dataset_name]]),
          group_dataset = shiny::reactive(afmm[["filtered_dataset_list"]]()[[group_dataset_name]]),
          dataset_name = afmm[["dataset_name"]],
          on_sbj_click = on_sbj_click_fun,
          cat_var = cat_var, par_var = par_var, value_vars = value_vars, x_axis_vars = x_axis_vars,
          anlfl_vars = anlfl_vars, subjid_var = subjid_var,
          quantile_type = quantile_type,
          default_cat = default_cat, default_par = default_par,
          default_x_axis_var = default_x_axis_var, default_x_axis_vals = default_x_axis_vals,
          default_value = default_value, default_main_group = default_main_group, default_sub_group = default_sub_group,
          default_page_group = default_page_group,
          allow_pvalue = allow_pvalue, allow_violin = allow_violin
        )
      )
    },
    module_id = module_id,
    meta = list(
      dataset_info = list(all = unique(c(bm_dataset_name, group_dataset_name)), subject_level = group_dataset_name),
      check_mod_fn = function(afmm, datasets) {
        check_mod_boxplot(afmm,
                          datasets,
                          module_id,
                          bm_dataset_name,
                          group_dataset_name,
                          receiver_id,
                          cat_var, par_var,
                          value_vars,
                          x_axis_vars,
                          visit_var,
                          anlfl_vars,
                          subjid_var,
                          quantile_type,
                          default_cat,
                          default_par,
                          default_x_axis_var,
                          default_x_axis_vals,
                          default_visit,
                          default_value,
                          default_main_group,
                          default_sub_group,
                          default_page_group,
                          server_wrapper_func,
                          allow_pvalue,
                          allow_violin
        )
      }
    )
  )
  mod
}

# Boxplot module interface description ----
# TODO: Fill in
mod_boxplot_API_docs <- list(
  "Boxplot",
  module_id = "",
  bm_dataset_name = "",
  group_dataset_name = "",
  receiver_id = "",
  cat_var = "",
  par_var = "",
  value_vars = "",
  x_axis_vars = "",
  visit_var = "",
  anlfl_vars = "",
  subjid_var = "",
  quantile_type = "",
  default_cat = "",
  default_par = "",
  default_x_axis_var = "",
  default_x_axis_vals = list(""),
  default_visit = "",
  default_value = "",
  default_main_group = "",
  default_sub_group = "",
  default_page_group = "",
  server_wrapper_func = "",
  allow_pvalue = "",
  allow_violin = ""
)

mod_boxplot_API_spec <- TC$group(
  module_id = TC$mod_ID(),
  bm_dataset_name = TC$dataset_name(),
  group_dataset_name = TC$dataset_name() |> TC$flag("subject_level_dataset_name"),
  receiver_id = TC$character() |> TC$flag("optional", "ignore"),
  cat_var = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("map_character_to_factor"),
  par_var = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("map_character_to_factor"),
  value_vars = TC$col("bm_dataset_name", TC$numeric()) |> TC$flag("one_or_more"),
  x_axis_vars = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor(), TC$numeric())) |> TC$flag("optional", "one_or_more", "map_character_to_factor"),
  visit_var = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor(), TC$numeric())) |> TC$flag("optional", "map_character_to_factor"),
  anlfl_vars = TC$col("bm_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("zero_or_more", "optional"),
  subjid_var = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("subjid_var", "map_character_to_factor"),
  quantile_type = TC$integer(min = 1, max = 9) |> TC$flag("manual_check"),
  default_cat = TC$choice_from_col_contents("cat_var") |> TC$flag("zero_or_more", "optional"),
  default_par = TC$choice_from_col_contents("par_var") |> TC$flag("zero_or_more", "optional"),
  default_x_axis_var =  TC$choice("x_axis_vars") |> TC$flag("optional"),
  # FIXME: Can't represent this behavior right now
  default_x_axis_vals = TC$group() |> TC$flag("manual_check"),
  default_visit = TC$choice_from_col_contents("visit_var") |> TC$flag("optional"),
  default_value = TC$choice("value_vars") |> TC$flag("optional"), # FIXME(miguel): ? Should be called default_value_var
  default_main_group = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("optional"),
  default_sub_group = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("optional"),
  default_page_group = TC$col("group_dataset_name", TC$or(TC$character(), TC$factor())) |> TC$flag("optional"),
  server_wrapper_func = TC$fn(arg_count = 1) |> TC$flag("optional", "ignore"),
  allow_pvalue = TC$logical(),
  allow_violin = TC$logical()
) |> TC$attach_docs(mod_boxplot_API_docs)

check_mod_boxplot <- function(
    afmm,
    datasets,
    module_id,
    bm_dataset_name,
    group_dataset_name,
    receiver_id,
    cat_var, par_var,
    value_vars,
    x_axis_vars,
    visit_var,
    anlfl_vars,
    subjid_var,
    quantile_type,
    default_cat,
    default_par,
    default_x_axis_var,
    default_x_axis_vals,
    default_visit,
    default_value,
    default_main_group,
    default_sub_group,
    default_page_group,
    server_wrapper_func,
    allow_pvalue,
    allow_violin
) {

  err <- CM$container()

  # Deprecated/new API compatibility checking
  old_api_used <-
    !is.null(visit_var) ||
    !is.null(default_visit)

  new_api_used <-
    !is.null(x_axis_vars) ||
    !is.null(default_x_axis_var) ||
    !is.null(default_x_axis_vals)

  CM$assert(
    container = err,
    cond = !(old_api_used && new_api_used),
    msg = paste(
      "Deprecated arguments (<b>`visit_var`</b>, <b>`default_visit`</b>)",
      "cannot be used together with",
      "new arguments (<b>`x_axis_vars`</b>, <b>`default_x_axis_var`</b>,",
      "<b>`default_x_axis_vals`</b>)."
    )
  )

  # stop execution if there is a compatibility error
  if (length(err[["messages"]]) > 0) {
    return(list(errors = err[["messages"]]))
  }

  # Determine concept used (old vs new)
  using_old_api <- old_api_used
  using_new_api <- !using_old_api

  # X-axis resolution
  x_axis_source <- "user" # TODO(miguel): What's the purpose of this (unused variable) # nolint

  if (using_old_api) {

    # Old API defaults to AVISIT when visit_var is omitted
    if (is.null(visit_var)) {
      visit_var <- "AVISIT"
      x_axis_source <- "default_avisit"
    } else {
      x_axis_source <- "visit_var_deprecated"
    }
    x_axis_vars <- visit_var

  } else if (is.null(x_axis_vars)) {

    x_axis_vars <- "AVISIT"

  }

  # Create arguments for auto validator
  if (using_old_api) {
    val_x_axis_vars <- NULL
    val_default_x_axis_var <- NULL
    val_visit_var <- visit_var
    val_default_visit <- default_visit
  } else {
    val_x_axis_vars <- x_axis_vars
    val_default_x_axis_var <- default_x_axis_var
    val_visit_var <- NULL
    val_default_visit <- NULL
  }

  # TODO: Replace this function with a generic one that performs the checks based on mod_boxplot_API_spec.
  # Something along the lines of OK <- CM$check_API(mod_corr_hm_API_spec, args = match.call(), err)
  OK <- check_mod_boxplot_auto(
    afmm,
    datasets,
    module_id,
    bm_dataset_name,
    group_dataset_name,
    receiver_id,
    cat_var,
    par_var,
    value_vars,
    val_x_axis_vars,
    val_visit_var,
    anlfl_vars,
    subjid_var,
    quantile_type,
    default_cat,
    default_par,
    val_default_x_axis_var,
    default_x_axis_vals,
    val_default_visit,
    default_value,
    default_main_group,
    default_sub_group,
    default_page_group,
    server_wrapper_func,
    allow_pvalue,
    allow_violin,
    err
  )

  # Checks that API spec does not (yet?) capture

  # Check that `quantile_type` is an integer scalar
  CM$assert(
    container = err,
    cond = checkmate::test_integerish(
      quantile_type,
      lower = 1,
      upper = 9,
      len = 1,
      any.missing = FALSE,
      null.ok = FALSE
    ),
    msg = "The value assigned to <b>`quantile_type`</b> must be a non-missing integer scalar between 1 and 9."
  )

  # check default values exist in the selected x-axis variable
  if (using_new_api) {
    if (!is.null(default_x_axis_vals) &&
        OK[["bm_dataset_name"]] &&
        OK[["x_axis_vars"]]) {

      selected_x_axis_var <- if (is.null(default_x_axis_var)) {
        x_axis_vars[[1]]
      } else {
        default_x_axis_var
      }

      valid_vals <- unique(as.character(
        datasets[[bm_dataset_name]][[selected_x_axis_var]]
      ))

      missing_vals <- setdiff(default_x_axis_vals, valid_vals)

      CM$assert(
        container = err,
        cond = length(missing_vals) == 0,
        msg = paste0(
          "The following values supplied in <b>`default_x_axis_vals`</b> do not exist in the selected x-axis variable `",
          selected_x_axis_var,
          "`: ",
          paste(missing_vals, collapse = ", ")
        )
      )
    }

    #ahwopu
    if (OK[["subjid_var"]] && OK[["cat_var"]] && OK[["par_var"]] && OK[["x_axis_vars"]] && OK[["anlfl_vars"]]) {
      for (x_var in x_axis_vars) {
        check_unique_sub_cat_par_vis(
          datasets, "bm_dataset_name", bm_dataset_name,
          subjid_var, cat_var, par_var, x_var, anlfl_vars,
          err = err
        )
      }
    }

  } else {
    #ahwopu # FIXME(miguel)? checks OK[["visit_var"]] and then iterates over `x_axis_vars` and not over `visit_var` # nolint
    if (OK[["subjid_var"]] && OK[["cat_var"]] && OK[["par_var"]] && OK[["visit_var"]] && OK[["anlfl_vars"]]) {
      for (x_var in x_axis_vars) {
        check_unique_sub_cat_par_vis(
          datasets, "bm_dataset_name", bm_dataset_name,
          subjid_var, cat_var, par_var, x_var, anlfl_vars,
          err = err
        )
      }
    }
  }

  res <- err[["messages"]]
  return(res)
}


# Data manipulation

#' Subset datasets for boxplot
#'
#' @description
#'
#' Prepares the basic input for the rest of the boxplot functions.
#'   - `bm_dataset` is subset according to category, parameter and selected x-axis variable
#'   - `group_dataset` is subset according to group_selection
#'   - both are joined using `subject_col` as a common key
#'   - it uses a left join
#'
#' It is based on [subset_bds_param()] and [subset_adsl()] with additional error checking.
#'
#' @details
#'
#' - factors from `bm_ds` are releveled so all extra levels not present after subsetting are dropped and are sorted
#' according to `par` and `cat`. Unless parameters are renamed in [subset_bds_param()] then no releveling occurs.
#' - `group_vect` names are a subset of `r CNT$MAIN_GROUP`, `r CNT$SUB_GROUP` and `r CNT$PAGE_GROUP` or empty,
#' otherwise a regular error is produced.
#' - `label` attributes from `group_ds` and `bm_ds` are retained when available
#'
#' ## Shiny validation errors:
#'
#' - The fragment from bm contains more than row per subject, category, parameter and selected x-axis variable combination
#' - The fragment from group contains more than row per subject
#' - If `bm_ds` and `grp_ds` share column names, apart from `subj_col`, after internal renaming has occured
#' - If the returned dataset has 0 rows
#'
#' @param bm_ds,group_ds `[data.frame]`
#'
#' Data frames to be used as inputs to `subset_bds_param()` and `subset_adsl()`
#'
#' @inheritParams subset_bds_param
#'
#' @inheritParams subset_adsl
#'
#' @return `[data.frame]`
#'
#' The `_group` columns depend on the names in `group_vect`:
#'
#' | ``r CNT$SBJ`` | ``r CNT$PAR`` | ``r CNT$VAL`` |``r CNT$MAIN_GROUP`` |``r CNT$SUB_GROUP`` | ``r CNT$PAGE_GROUP`` |
#' | -- | -- | -- | -- | -- | -- |
#' |xx|xx|xx|xx|xx|xx|
#'
#' @keywords internal
#'
bp_subset_data <- function(cat,
                           cat_col,
                           par,
                           par_col,
                           val_col,
                           vis,
                           vis_col,
                           group_vect,
                           bm_ds,
                           group_ds,
                           subj_col,
                           anlfl_col = NULL) {

  # Converting selected x-axis variable to factor if it is a numeric type
  if (is.numeric(bm_ds[[vis_col]])) bm_ds[[vis_col]] <- as.factor(bm_ds[[vis_col]])

  bm_fragment <- subset_bds_param(
    ds = bm_ds, par = par, par_col = par_col,
    cat = cat, cat_col = cat_col, val_col = val_col,
    vis = vis, vis_col = vis_col, subj_col = subj_col,
    anlfl_col = anlfl_col
  )

  # Covered by #ahwopu
  shiny::validate(
    need_one_row_per_sbj(bm_fragment, CNT$SBJ, CNT$PAR, CNT$VIS, msg = CMN$MSG$VALIDATE$BM_TOO_MANY_ROWS)
  )

  # Group data ----
  is_grouped <- length(group_vect) > 0

  if (is_grouped) {
    checkmate::assert_subset(names(group_vect), c(CNT$MAIN_GROUP, CNT$SUB_GROUP, CNT$PAGE_GROUP))

    grp_fragment <- subset_adsl(
      ds = group_ds, group_vect = group_vect, subj_col = subj_col
    )

    shiny::validate(
      need_one_row_per_sbj(grp_fragment, CNT$SBJ, msg = CMN$MSG$VALIDATE$GROUP_TOO_MANY_ROWS),
      need_disjunct_cols(bm_fragment, grp_fragment, ignore = CNT$SBJ, msg = CMN$MSG$VALIDATE$GROUP_COL_REPEATED)
    )

    joint_data <- dplyr::left_join(
      bm_fragment,
      grp_fragment,
      by = c(CNT$SBJ)
    ) |>
      set_lbls(get_lbls(bm_fragment)) |>
      set_lbls(get_lbls(grp_fragment))
  } else {
    joint_data <- bm_fragment
  }

  shiny::validate(
    need_rows(joint_data)
  )

  labels <- get_lbls(joint_data)

  # Relevel biomarker factors but groups remain untouched
  if (!isTRUE(attr(bm_fragment, "parameter_renamed"))) {
    joint_data[[CNT$PAR]] <- factor(joint_data[[CNT$PAR]], levels = par)
  }
  joint_data[[CNT$CAT]] <- factor(joint_data[[CNT$CAT]], levels = cat)
  if (!is.null(anlfl_col) && CNT$ANLFL %in% names(joint_data)) {
    joint_data[[CNT$ANLFL]] <- factor(joint_data[[CNT$ANLFL]], levels = "Y")
  }
  joint_data[[CNT$VIS]] <- factor(joint_data[[CNT$VIS]], levels = vis)
  joint_data[[CNT$SBJ]] <- droplevels(joint_data[[CNT$SBJ]])

  # Relabel with labels before releveling
  set_lbls(joint_data, labels)
}

# Chart functions

#' Create a ggplot object for a set of faceted boxplots
#'
#' The chart consists of a faceted set of boxplots for biomarker data
#'
#' @details
#'
#' ## Labels:
#'   - X axis is labelled using the label atttribute from ``r CNT$VIS`` column from `ds`
#'   - Color aesthetic is labelled using the label atttribute from ``r CNT$MAIN_GROUP`` column from `ds`
#'   - Y axis is labelled using the label atttribute from ``r CNT$VAL`` column from `ds`
#'
#' ## Aesthetics:
#'   - ``r CNT$PAR`` is coded as 1st level row facets
#'   - ``r CNT$VIS`` is coded as x axis
#'   - ``r CNT$MAIN_GROUP`` is coded as colors
#'   - ``r CNT$SUB_GROUP`` is coded as 1st level column facets
#'   - ``r CNT$PAGE_GROUP`` is coded as 2nd level row facets
#'
#' @param ds `[data.frame]` A data frame as output by `bp_subset_data()`.
#' @param violin `[logical(1)]` Shows a violin plot instead of a boxplot.
#' @param show_points `[logical(1)]` Shows individual points in the boxplot chart.
#' @param log_project_y `[logical(1)]` Y-axis logarithmic projection.
#' @param title_data `[list]` Shows a title summarising parameter values.
#'
#' @name boxplot_chart
#'
#' @return A ggplot object with interactive ggirafe features.
#'
#' @keywords internal
#'
boxplot_ggplot <- function(
    ds,
    violin = FALSE,
    show_points = FALSE,
    log_project_y = FALSE,
    title_data = NULL
) {

  is_main_grouped <- CNT$MAIN_GROUP %in% names(ds)
  is_sub_grouped <- CNT$SUB_GROUP %in% names(ds)
  is_page_grouped <- CNT$PAGE_GROUP %in% names(ds)

  # Define aesthetics ----

  aes <- if (is_main_grouped) {
    ggplot2::aes(
      x = .data[[CNT$VIS]],
      y = .data[[CNT$VAL]],
      color = .data[[CNT$MAIN_GROUP]]
    )
  } else {
    ggplot2::aes(
      x = .data[[CNT$VIS]],
      y = .data[[CNT$VAL]]
    )
  }

  # Define labels ----

  labs <- if (is_main_grouped) {
    ggplot2::labs(
      x = get_lbl_robust(ds, CNT$VIS),
      y = get_lbl_robust(ds, CNT$VAL),
      color = get_lbl_robust(ds, CNT$MAIN_GROUP)
    )
  } else {
    ggplot2::labs(
      x = get_lbl_robust(ds, CNT$VIS),
      y = get_lbl_robust(ds, CNT$VAL)
    )
  }

  # Define grid ----

  cols <- c(
    if (is_sub_grouped) ggplot2::vars(.data[[CNT$SUB_GROUP]])
  )

  rows <- if (is_page_grouped) {
    ggplot2::vars(.data[[CNT$PAR]], .data[[CNT$PAGE_GROUP]])
  } else {
    ggplot2::vars(.data[[CNT$PAR]])
  }

  # Tooltip preparation ----

  # Sanitize subject id so it does not cause issue in girafe tooltip and data_id
  ds[[".sbj"]] <- sanitize_girafe_attr(ds[[CNT$SBJ]])

  if (is_main_grouped) {

    # Create a color vector named with the arms based on the default ggplot2 hex colors
    fill_color_map <- local({
      grp_vals <- sort(unique(ds[[CNT$MAIN_GROUP]]))
      palette_colors <- scales::hue_pal()(length(grp_vals))

      stats::setNames(palette_colors, grp_vals)
    })

    text_color_map <- local({
      fill_rgb_matrix <- grDevices::col2rgb(fill_color_map)

      # W3C formula for relative luminance
      # Multiply the RGB channels by their perceived brightness weights
      luminance <- (0.299 * fill_rgb_matrix[1, ]) +
        (0.587 * fill_rgb_matrix[2, ]) +
        (0.114 * fill_rgb_matrix[3, ])

      names(luminance) <- names(fill_color_map)

      # If luminance is high (> 150-186 range), background is light -> use black text
      # If luminance is low, background is dark -> use white text
      ifelse(luminance > 160, "black", "white")
    })

  }

  tooltip_init <- if (is_main_grouped) {
     paste0(
      "<div style='background-color:", fill_color_map[as.character(ds[[CNT$MAIN_GROUP]])],
      "; color:", text_color_map[as.character(ds[[CNT$MAIN_GROUP]])],
      "; border:1px solid ", text_color_map[as.character(ds[[CNT$MAIN_GROUP]])],
      "; padding:2px;'>"
    )
  } else {
    paste0(
      "<div style='background-color:grey",
      "; color:white",
      "; border:1px solid white",
      "; padding:2px;'>"
    )
  }

  pt_tooltip <- paste0(
    tooltip_init,
    "Subject: ", ds[[".sbj"]],
    sprintf("<br>%s: %.3f", title_data$par_value, ds[[CNT$VAL]]),
    "<br>(Click to see participant listing)</div>"
  )

  bp_tooltip <- paste0(
    tooltip_init,
    "Parameter: ", sanitize_girafe_attr(ds[[CNT$PAR]]),
    "<br>X-axis value: ", sanitize_girafe_attr(ds[[CNT$VIS]])
  )

  if (is_main_grouped) bp_tooltip <- paste0(bp_tooltip, "<br>Group: ", ds[[CNT$MAIN_GROUP]])
  if (is_sub_grouped) bp_tooltip <- paste0(bp_tooltip, "<br>Subgroup: ", ds[[CNT$SUB_GROUP]])
  if (is_page_grouped) bp_tooltip <- paste0(bp_tooltip, "<br>Page group: ", ds[[CNT$PAGE_GROUP]])

  bp_tooltip <- paste0(
    bp_tooltip,
    "<br>(Click to see boxplot listing)</div>"
  )

  # Create the plot ----

  p <- ggplot2::ggplot(
    data = ds,
    mapping = aes
  )

  dodge_width <- 0.9
  dodge <- ggplot2::position_dodge(width = dodge_width)

  boxplot_data_id <- paste0("BOX||", ds[[CNT$PAR]], "||", ds[[CNT$VIS]])
  if (is_main_grouped) boxplot_data_id <- paste0(boxplot_data_id, "||", ds[[CNT$MAIN_GROUP]])
  if (is_sub_grouped) boxplot_data_id <- paste0(boxplot_data_id, "||", ds[[CNT$SUB_GROUP]])
  if (is_page_grouped) boxplot_data_id <- paste0(boxplot_data_id, "||", ds[[CNT$PAGE_GROUP]])
  boxplot_aes <- ggplot2::aes(data_id = sanitize_girafe_attr(boxplot_data_id),
                              tooltip = bp_tooltip)
  if (violin) {
    p <- p +
      ggplot2::geom_violin(trim = FALSE, drop = FALSE, position = dodge) +
      ggiraph::geom_boxplot_interactive(
        boxplot_aes,
        width = 0.1,
        outlier.shape = if (show_points) NA else 19,
        position = dodge
      )
  } else {
    p <- p + ggiraph::geom_boxplot_interactive(
      boxplot_aes,
      outlier.shape = if (show_points) NA else 19,
      position = dodge,
      linewidth = 0.4
    )
  }

  if (show_points) {
    point_pos <- if (is_main_grouped) {
      ggplot2::position_jitterdodge(
        jitter.width = 0.4,
        jitter.height = 0,
        dodge.width = dodge_width
      )
    } else {
      ggplot2::position_jitter(width = 0.2, height = 0)
    }

    if (is_main_grouped) {
      points_aes <- ggplot2::aes(
        tooltip = pt_tooltip,
        data_id = .data[[".sbj"]],
        group = interaction(.data[[CNT$VIS]], .data[[CNT$MAIN_GROUP]])
      )
      p <- p + ggiraph::geom_point_interactive(
        points_aes,
        position = point_pos,
        size = 1
      )
    } else {
      points_aes <- ggplot2::aes(
        tooltip = pt_tooltip,
        data_id = .data[[".sbj"]]
      )
      p <- p + ggiraph::geom_point_interactive(
        points_aes,
        color = "salmon",
        position = point_pos,
        size = 1
      )
    }
  }

  title_text <- sprintf("Boxplot of %s by %s", title_data$par, title_data$x_axis_var)
  group_by <- c(title_data$main_grp, title_data$sub_grp, title_data$page_grp)
  group_by <- group_by[!group_by %in% "None"]
  group_text <- if (length(group_by) > 0) {
    sprintf("grouped by %s", paste(group_by, collapse = ", "))
  } else {
    NULL
  }

  p <- p +
    ggplot2::facet_grid(
      rows = rows,
      cols = cols,
      scales = "free_y"
    ) +
    labs +
    ggplot2::theme_grey(base_family = "Liberation Sans",
                        base_size = 9) +
    ggplot2::ggtitle(paste(title_text, group_text)) +
    ggplot2::theme(
      aspect.ratio = 1,
      legend.position = "right",
      axis.title = ggplot2::element_text(size = STYLE$AXIS_TITLE_SIZE),
      axis.text.x = ggplot2::element_text(angle = 45, size = STYLE$AXIS_TEXT_SIZE, hjust = 1),
      axis.text.y = ggplot2::element_text(size = STYLE$AXIS_TEXT_SIZE),
      strip.text.x = ggplot2::element_text(size = STYLE$STRIP_TEXT_SIZE),
      strip.text.y = ggplot2::element_text(size = STYLE$STRIP_TEXT_SIZE)
    )

  if (isTRUE(log_project_y)) {
    p <- p + ggplot2::scale_y_continuous(trans = pseudo_log_projection(base = 10))
  }

  return(p)
}

#' Calculate width and height required for passing to girafe object
#'
#' @param ggobj ggplot object to render.
#' @param base_size Base size of shortest plot dimension in inches.
#' @param zoom_multiplier Zoom multiplier applied to a base size.
#'
#' @return A list of width and height measured in inches.
#'
#' @keywords internal
#'
boxplot_dim <- function(
    ggobj,
    base_size = 12,
    zoom_multiplier = 1
) {

  # Estimate height and width based on rows and columns in grid
  built <- ggplot2::ggplot_build(ggobj)
  n_rows <- max(built$layout$layout$ROW)
  n_cols <- max(built$layout$layout$COL)

  # Modify base size with zoom multiplier
  base_size <- base_size * zoom_multiplier

  message(sprintf("row=%d col=%d zoom_multiplier=%f base_size=%f", n_rows, n_cols, zoom_multiplier, base_size))

  if (n_rows >= n_cols) {
    width_svg <- base_size
    height_svg <- base_size * (n_rows / n_cols)
  } else {
    width_svg <- base_size * (n_cols / n_rows)
    height_svg <- base_size
  }

  # Iterate to get accurate height and width
  for (i in 1:3) {
    g <- ggiraph::girafe(
      ggobj = ggobj,
      width_svg = width_svg,
      height_svg = height_svg,
      options = list(ggiraph::opts_sizing(rescale = FALSE))
    )

    svg_doc <- xml2::read_xml(g$x$html)

    c2_rect <- xml2::xml_find_first(
      svg_doc,
      "//*[local-name()='g' and substring(@clip-path, string-length(@clip-path) - 3) = '_c2)']/*[local-name()='rect']"
    )
    #cat(as.character(c2_rect), "\n")
    stroke <- xml2::xml_attr(c2_rect, "stroke")
    if (stroke %in% "none") break

    # c2_rect <- xml2::xml_find_first(
    #   svg_doc,
    #   "//*[local-name()='clipPath' and substring(@id, string-length(@id) - 2) = '_c2']/*[local-name()='rect']"
    # )

    # Get dimensions - SVG user units (72 units per inch)
    # c2_x <- as.numeric(xml2::xml_attr(c2_rect, "x"))
    # c2_y <- as.numeric(xml2::xml_attr(c2_rect, "y"))
    c2_width <- as.numeric(xml2::xml_attr(c2_rect, "width"))
    c2_height <- as.numeric(xml2::xml_attr(c2_rect, "height"))
    message(sprintf("%d: c2 -> width=%f height=%f stroke=%s",
                    i, c2_width, c2_height, stroke))

    if (c2_height >= c2_width) {
      width_svg <- base_size
      height_svg <- base_size * (c2_height / c2_width)
    } else {
      width_svg <- base_size * (c2_width / c2_height)
      height_svg <- base_size
    }
  }
  #message(sprintf(" width_svg=%f height_svg=%f", width_svg, height_svg))

  return(list(
    width_svg = width_svg,
    height_svg = height_svg
  ))
}

#' Create an interactive girafe object for a set of faceted boxplots
#'
#' @param ggobj ggplot object to render.
#' @param width_svg TBD!!!
#' @param height_svg TBD!!!
#' @param rescale Resize plot to fit width.
#' @param selected_data_ids `[character(0+)]` The data identifiers for selected elements of the boxplot.
#'
#' @return An interactive girafe object.
#'
#' @keywords internal
#'
boxplot_girafe <- function(
    ggobj,
    width_svg = NULL,
    height_svg = NULL,
    rescale = TRUE,
    selected_data_ids = character(0L)
) {

  g <- ggiraph::girafe(
    ggobj = ggobj,
    width_svg = width_svg,
    height_svg = height_svg,
    options = list(
      ggiraph::opts_sizing(rescale = rescale),
      ggiraph::opts_hover(
        css = ggiraph::girafe_css(
          "stroke-width: 2px;",
          point = "stroke: blue; stroke-width: 1px;"
        )
      ),
      ggiraph::opts_selection(
        type = "multiple",
        css = ggiraph::girafe_css(
          "stroke-width: 2px;",
          point = "stroke: blue; stroke-width: 1px;"
        ),
        selected = selected_data_ids),
      ggiraph::opts_toolbar(hidden = c("lasso_select", "lasso_deselect")),
      ggiraph::opts_tooltip(css = "border:none; padding:0px;"),
      ggiraph::opts_zoom(min = 0.5, max = 5)
    )
  )

  # FINAL INFO -------------------
  svg_doc <- xml2::read_xml(g$x$html)
  writeLines(as.character(svg_doc), "_svg_doc.txt")
  c1_rect <- xml2::xml_find_first(
    svg_doc,
    "//*[local-name()='clipPath' and substring(@id, string-length(@id) - 2) = '_c1']/*[local-name()='rect']"
  )
  # c1_x <- as.numeric(xml2::xml_attr(c1_rect, "x"))
  # c1_y <- as.numeric(xml2::xml_attr(c1_rect, "y"))
  c1_width <- as.numeric(xml2::xml_attr(c1_rect, "width"))
  c1_height <- as.numeric(xml2::xml_attr(c1_rect, "height"))
  message(sprintf("F: c1 -> width=%f height=%f", c1_width, c1_height))

  return(g)
}

#' Further subset a data frame from data_subset() based on a boxplot or subject selection
#'
#' @param ds `[data.frame]` A data frame from data_subset().
#' @param sel `[character(1)]` A boxplot or subject selection.
#' @param create_sbj_link `[logical(1)]` Should a subject link be created?
#' @param sel_sbj_id `[character(1)]` A namespaced selected subject identifier.
#'
#' @return `[data.frame]` A subsetted data frame.
#'
#' @keywords boxplot, internal
bp_listings_table <- function(ds, sel, create_sbj_link, sel_sbj_id) {
  ds_names <- names(ds)
  ds_subset <- ds

  # Get the parts of the selection
  sel_parts <- strsplit(sel, "||", fixed = TRUE)[[1]]

  if (sel_parts[1] == "BOX") {
    # Case 1: Selection of boxplot ("BOX||<param>||<x-axis-val>||...")

    # Drop the leading "BOX" string from the selected parts
    sel_parts <- sel_parts[-1]

    subset_cols <- c(CNT$PAR, CNT$VIS, CNT$MAIN_GROUP, CNT$SUB_GROUP, CNT$PAGE_GROUP) |>
      intersect(ds_names)

    for (i in seq_along(subset_cols)) {
      ds_subset <- dplyr::filter(ds_subset, sanitize_girafe_attr(.data[[subset_cols[i]]]) == sel_parts[i])
    }

  } else {
    # Case 2: Selection of individual point ("<subject-id>")
    ds_subset <- dplyr::filter(ds_subset, sanitize_girafe_attr(.data[[CNT$SBJ]]) %in% sel)
  }

  # Style subject column as link
  if (create_sbj_link) {
    sbj_raw <- as.character(ds_subset[[CNT$SBJ]])
    sbj_js_lit <- vapply(sbj_raw, js_string_literal, character(1), USE.NAMES = FALSE)
    sbj_attr_js <- htmltools::htmlEscape(sbj_js_lit, attribute = TRUE)
    sbj_html <- sanitize_girafe_attr(sbj_raw)

    ds_subset[[CNT$SBJ]] <- sprintf(
      paste(
        "<a title=\"Click for subject details\" href=\"#\"",
        "onclick=\"Shiny.setInputValue('%s', %s, {priority:'event'}); return false;\">%s</a>"
      ),
      sel_sbj_id,
      sbj_attr_js,
      sbj_html
    )
    ds_subset <- set_lbl(ds_subset, CNT$SBJ, get_lbl_robust(ds, CNT$SBJ))
  }

  ds_subset
}

#' Counts the number of rows grouped by all variables except ``r CNT$SBJ`` and ``r CNT$VAL``
#'
#' - Counts the number of rows grouped by all variables except ``r CNT$SBJ`` and ``r CNT$VAL``.
#' - Throws an error if the Count column is present
#' - The function returns a data frame with the counts for each group.
#'
#' @param ds `[data.frame()]` A data frame to count the rows over.
#'
#' @return `[data.frame()]` A data frame with the counts for each group.
#'
#' @keywords boxplot, internal
bp_count_table <- function(ds) {
  count_by <- setdiff(names(ds), c(CNT$SBJ, CNT$VAL))
  # If a variable in the original dataset has the name Count a conflict may appear
  # This should not be a problem as tibble can support that and this ds is displayed and not further processed
  # Nonetheless a conservative approach is taken and error is raised in that case
  checkmate::assert_disjunct(names(ds), "Count")

  dplyr::count(ds, dplyr::across(dplyr::all_of(count_by)), .drop = FALSE, name = "Count")
}

#' Calculates a set of summary statistics grouped by all variables except ``r CNT$SBJ`` and ``r CNT$VAL``
#'
#' - Calculates a set of summary statistics grouped by all variables except ``r CNT$SBJ`` and ``r CNT$VAL``.
#' - The summary statistics include `N`, `Mean`, `Median`, `SD`, `Min`, `Q1`, `Median`, `Q3`, `Max` and `NA Values`.
#' - `NA` values are ignored when calculating stats
#'
#' @param ds `[data.frame()]` A data frame to perform the summary over.
#' @param quantile_type `[integer(1)]` Quantile algorithm type (an integer between 1 and 9).
#'
#' @return `[data.frame()]` A data frame with the summary statistics.
#'
#' @keywords internal
bp_summary_table <- function(ds, quantile_type) {
  group_by <- setdiff(names(ds), c(CNT$SBJ, CNT$VAL))

  ds |>
    dplyr::group_by(dplyr::across(dplyr::all_of(group_by))) |>
    dplyr::summarise(
      N = dplyr::n(),
      Mean = mean(.data[[CNT$VAL]], na.rm = TRUE),
      SD = stats::sd(.data[[CNT$VAL]], na.rm = TRUE),
      Min = min(.data[[CNT$VAL]], na.rm = TRUE),
      Q1 = stats::quantile(.data[[CNT$VAL]], probs = .25, na.rm = TRUE, type = quantile_type),
      Median = stats::median(.data[[CNT$VAL]], na.rm = TRUE),
      Q3 = stats::quantile(.data[[CNT$VAL]], probs = .75, na.rm = TRUE, type = quantile_type),
      Max = max(.data[[CNT$VAL]], na.rm = TRUE),
      "NA Values" = sum(is.na(.data[[CNT$VAL]]))
    ) |>
    dplyr::ungroup() |>
    tidyr::complete(!!!rlang::syms(group_by), fill = list(N = 0))
}

#' Create a table of t-test results for pairwise comparisons for ``r CNT$MAIN_GROUP`` in a data frame
#'
#' @description
#'
#' Creates a table of t-test results for pairwise comparisons for the groups defined by ``r CNT$MAIN_GROUP``
#' groups in a data frame and values in ``r CNT$VAL``
#'
#' Each of the pairwise comparison is performed for each of groups defined by the columns that are not
#' ``r CNT$MAIN_GROUP``, ``r CNT$VAL`` and ``r CNT$SBJ``.
#'
#' If no or a single data point for a group is present for a given group `NA` values are returned
#'
#' @param ds `[data.frame()]` A data frame to be analyzed.
#'
#' @return `[data.frame()]` A data frame with the test results. The returned data frame will have one row for each
#' pairwise comparison and group, and three additional columns `Test`, `Comparison`, and `P Value`.
#'
#' @keywords internal
bp_significance_table <- function(ds) {
  checkmate::assert_subset(CNT$MAIN_GROUP, names(ds))

  # If a variable in the original dataset has the name Count a conflict may appear
  # This should not be a problem as tibble can support that and this ds is displayed and not further processed
  # If further processed distinguising the two columns would not be trivial
  group_by <- setdiff(names(ds), c(CNT$SBJ, CNT$VAL, CNT$MAIN_GROUP))

  comb <- utils::combn(unique(ds[[CNT$MAIN_GROUP]]), 2)
  t_test <- function(x) {
    d <- tidyr::pivot_wider(
      x,
      id_cols = -dplyr::all_of(CNT$SBJ),
      names_from = CNT$MAIN_GROUP,
      values_from = CNT$VAL,
      values_fn = list
    )
    purrr::map(seq_len(ncol(comb)), function(ci) {
      g1 <- comb[1, ci]
      g2 <- comb[2, ci]
      d1 <- d[[g1]][[1]]
      d2 <- d[[g2]][[1]]

      # Check data is available for both groups. Careful as t.test(1:3, NULL) calculates a one sample t.test.
      # That is why an specific if is required.
      if (is.null(d1) || is.null(d2) || length(d1) == 1 || length(d2) == 1) {
        p <- NA
      } else {
        p <- stats::t.test(d1, d2)$p.value
      }
      tibble::tibble(
        Test = "t.test",
        Comparison = paste(g1, "vs.", g2),
        "P Value" = p
      )
    }) |>
      dplyr::bind_rows() |>
      list()
  }

  ds |>
    dplyr::nest_by(dplyr::across(dplyr::all_of(group_by))) |>
    dplyr::mutate(data = t_test(.data[["data"]])) |>
    tidyr::unnest(dplyr::all_of("data")) |>
    dplyr::ungroup()
}

# ComposedPlot functions

#' Composes data selection and charting for boxplot
#'
#' This is a set of *glue* functions that in most cases follow the pattern
#' of receiving data, calculating data in an independent/several independent functions
#'
#' In some cases aesthetic or simple error validations can occur
#'
#' This set of functions is not directly tested as they are indirectly tested in the running app
#'
#'
#' @name boxplot_composed
#' @keywords internal
NULL

#' @rdname boxplot_composed
#' @inheritParams boxplot_chart
bp_get_boxplot_output <- function(
    ggobj,
    width_svg,
    height_svg,
    rescale,
    selected_data_ids
    # ds,
    # violin,
    # show_points,
    # log_project_y,
    # rescale,
    # zoom_multiplier,
    # title_data,
    # selected_data_ids
) {
  boxplot_girafe(
    ggobj,
    width_svg = width_svg,
    height_svg = height_svg,
    rescale = rescale,
    selected_data_ids = selected_data_ids
  )
  # boxplot_chart(
  #   ds,
  #   violin,
  #   show_points,
  #   log_project_y,
  #   rescale,
  #   zoom_multiplier,
  #   title_data,
  #   selected_data_ids
  # )
}

#' @rdname boxplot_composed
#' @param ds `[data.frame()]` A data.frame to be listed.
bp_get_listings_output <- function(ds) {
  DT::datatable(
    ds,
    colnames = as.character(get_lbls_robust(ds)),
    selection = "none",
    rownames = FALSE,
    escape = FALSE
  )
}

#' @rdname boxplot_composed
#' @inheritParams bp_count_table
bp_get_count_output <- function(ds) {
  labels <- c(get_lbls_robust(ds))
  count_table <- bp_count_table(ds) |>
    possibly_set_lbls(labels)
  DT::datatable(count_table, colnames = as.character(get_lbls_robust(count_table)))
}

#' @rdname boxplot_composed
#' @inheritParams bp_summary_table
bp_get_summary_output <- function(ds, quantile_type) {
  summary <- bp_summary_table(ds, quantile_type = quantile_type)
  summary <- possibly_set_lbls(summary, get_lbls_robust(ds))
  summary <- DT::datatable(summary, colnames = as.character(get_lbls_robust(summary)))
  summary <- DT::formatRound(summary, c("Mean", "SD", "Min", "Q1", "Median", "Q3", "Max"), digits = 2)
}

#' @rdname boxplot_composed
#' @inheritParams bp_significance_table
bp_get_significance_output <- function(ds) {
  # Where does this validation belong to the output or to the bp_significance table
  shiny::validate(
    shiny::need(
      CNT$MAIN_GROUP %in% names(ds),
      BP$MSG$VALIDATE$NO_MAIN_GROUP_SEL
    )
  )

  significance <- bp_significance_table(ds)
  significance <- possibly_set_lbls(significance, get_lbls_robust(ds))
  significance <- DT::datatable(significance, colnames = as.character(get_lbls_robust(significance)))
  significance <- DT::formatRound(significance, c("P Value"), digits = 2)
}
