#' Mock boxplot app
#' @keywords mock
#' @param dry_run Return parameters used in the call
#' @param update_query_string automatically update query string with app state
#' @param ui_defaults,srv_defaults a list of values passed to the ui/server function
#' @param anlfl_flags indicates that the input data contain analysis flag variables or not
#' @export
mock_app_boxplot <- function(dry_run = FALSE, update_query_string = TRUE, srv_defaults = list(), ui_defaults = list(), anlfl_flags = FALSE) {
  data <- test_data(anlfl_flags = anlfl_flags)
  bm_dataset <- shiny::reactive({
    data[["bm"]]
  })

  group_dataset <- shiny::reactive({
    data[["sl"]]
  })

  ui_params <- c(
    list(
      id = "not_ebas"
    ),
    ui_defaults
  )

  if (anlfl_flags) {
    anlfl_vars <- c("ANLFL1", "ANLFL2")
  } else {
    anlfl_vars <- NULL
  }

  srv_params <- c(
    list(
      id = "not_ebas",
      bm_dataset = bm_dataset,
      group_dataset = group_dataset,
      subjid_var = "SUBJID",
      cat_var = "PARCAT",
      par_var = "PARAM",
      x_axis_vars = c("VISIT", "VISIT2"),
      value_vars = c("VALUE1", "VALUE2", "VALUE3"),
      anlfl_vars = anlfl_vars,
      quantile_type = 2L
    ),
    srv_defaults
  )

  if (dry_run) {
    return(list(ui = ui_params, srv = srv_params))
  }

  mock_app_wrap(
    update_query_string = update_query_string,
    ui = function() do.call(boxplot_UI, ui_params),
    server = function() {
      do.call(boxplot_server, srv_params)
    }
  )
}

#' Mock mm boxplot app
#' @keywords mock
#' @inheritParams mock_app_boxplot
#' @param allow_pvalue,allow_violin passed onto `mod_boxplot()`
#' @export
mock_app_boxplot_mm <- function(update_query_string = TRUE, anlfl_flags = FALSE, allow_pvalue = TRUE, allow_violin = TRUE) {
  if (!requireNamespace("dv.manager")) {
    stop("Install dv.manager")
  }

  data <- test_data(anlfl_flags = anlfl_flags, crossover = TRUE)

  if (anlfl_flags) {
    anlfl_vars <- c("ANLFL1", "ANLFL2")
  } else {
    anlfl_vars <- NULL
  }

  dv.manager::run_app(
    data = list(dummy = list(bm = data[["bm"]], adsl = data[["sl"]])),
    module_list = list(
      Boxplot = mod_boxplot(
        "boxplot",
        bm_dataset_name = "bm",
        group_dataset_name = "adsl",
        x_axis_vars = c("VISIT", "VISIT2", "TRT"),
        value_vars = c("VALUE1", "VALUE2"),
        subjid_var = "SUBJID",
        cat_var = "PARCAT",
        anlfl_vars = anlfl_vars,
        default_x_axis_vals = c("VISIT1", "VISIT3"),
        default_cat = "PARCAT1",
        default_par = "PARAM11",
        default_main_group = "CAT2",
        default_sub_group = "CAT1",
        allow_pvalue = allow_pvalue,
        allow_violin = allow_violin
      )
    ),
    filter_dataset_name = "adsl",
    filter_key = "SUBJID",
    enableBookmarking = "url"
  )
}

#' Mock mm boxplot app with deprecated visit_var and default_visit arguments
#' @keywords mock
#' @inheritParams mock_app_boxplot
#' @export
mock_app_boxplot_mm_depr <- function(update_query_string = TRUE, anlfl_flags = FALSE) {
  if (!requireNamespace("dv.manager")) {
    stop("Install dv.manager")
  }

  data <- test_data(anlfl_flags = anlfl_flags)

  if (anlfl_flags) {
    anlfl_vars <- c("ANLFL1", "ANLFL2")
  } else {
    anlfl_vars <- NULL
  }

  dv.manager::run_app(
    data = list(dummy = list(bm = data[["bm"]], adsl = data[["sl"]])),
    module_list = list(
      Boxplot = mod_boxplot(
        "boxplot",
        bm_dataset_name = "bm",
        group_dataset_name = "adsl",
        visit_var = "VISIT",
        value_vars = c("VALUE1", "VALUE2"),
        subjid_var = "SUBJID",
        cat_var = "PARCAT",
        anlfl_vars = anlfl_vars,
        default_visit = "VISIT1",
        default_main_group = "CAT1"
      )
    ),
    filter_dataset_name = "adsl",
    filter_key = "SUBJID",
    enableBookmarking = "url"
  )
}

#' Mock mm boxplot app used to create images for vignette
#' @keywords mock
#' @export
mock_app_boxplot_mm_vignette <- function() {
  if (!requireNamespace("dv.manager")) stop("Install dv.manager")
  if (!requireNamespace("pharmaverseadam")) stop("Install pharmaverseadam")

  adlb <- pharmaverseadam::adlb |>
    dplyr::filter(.data[["ABLFL"]] %in% "Y" | .data[["ANL01FL"]] %in% "Y",
                  .data[["AVISIT"]] %in% c("Baseline", "Week 2", "Week 4", "Week 6", "Week 8", "Week 12", "Week 16", "Week 20", "Week 24"))

  adsl <- pharmaverseadam::adsl

  dv.manager::run_app(
    data = list(dummy = list(bm = adlb, adsl = adsl)),
    module_list = list(
      Boxplot = mod_boxplot(
        module_id = "boxplot",
        bm_dataset_name = "bm",
        group_dataset_name = "adsl",
        cat_var = "PARCAT1",
        par_var = "PARAM",
        value_vars = c("AVAL"),
        x_axis_vars = c("AVISIT", "VISIT"),
        subjid_var = "USUBJID",
        anlfl_vars = NULL,
        default_cat = "CHEMISTRY",
        default_par = "Albumin (g/L)",
        default_x_axis_var = "AVISIT",
        default_x_axis_vals = c("Week 2", "Week 4", "Week 6"),
        default_value = "AVAL",
        default_main_group = "TRT01P",
        default_sub_group = "SEX",
        default_page_group = "ETHNIC",
        allow_pvalue = TRUE,
        allow_violin = TRUE,
        receiver_id = "papo"
      ),
      "Patient Profile" = dv.papo::mod_patient_profile(
        module_id = "papo",
        subject_level_dataset_name = "adsl",
        subjid_var = "USUBJID",
        sender_ids = c("boxplot"),
        summary = list(vars = c("AGE", "SEX", "RACE", "ETHNIC", "ARM"),
                       column_count = 1)
      )
    ),
    filter_dataset_name = "adsl",
    filter_key = "USUBJID",
    enableBookmarking = "url"
  )
}
