# dv.explorer.parameter 0.3.4-9002

- boxplot:
    - Title data display updated to show variable labels rather than names.
    - Update interactivity to use {ggiraph} for hover-over text, selection and highlighting of boxplots and individual points.
    - "Data Listing" tab replaced with "Selected Boxplot Listing" tab (all data related to a single selected boxplot) and
      "Selected Participant Listing" tab (all data for a single subject corresponding to a selected point).

# dv.explorer.parameter 0.3.4-9001

- lineplot: adds `main_group_palette` parameter to assign custom colors to main group values

# dv.explorer.parameter 0.3.4-9000

- [NOT USER-FACING] Expand "communication with papo" snippet to check switching to the papo tab

# dv.explorer.parameter 0.3.4

- UI and functionality:
    - boxplot, lineplot: Visit selectors are no longer autofilled after data changes.
      Default values must be used if an initial selection is expected.
    - Selectors: Dropdowns no longer open upwards automatically and leave padding at the bottom, so they are not hidden behind the top bar or footer on small screens.

- Bugfix:
    - boxplot: Fix clicking behaviour for ungrouped boxplots.
    - boxplot, lineplot: Listing "Details" buttons handle subject IDs containing quotes or backslashes.
    - lineplot: Listing "Details" buttons now open the subject of their own row.
    - correlation heatmap: Fix bookmarking.

# dv.explorer.parameter 0.3.3

- Maintenance: Adapt package to new behavior of {shinytest}.

# dv.explorer.parameter 0.3.2

- lineplot: Fix regression that prevented module from running 

# dv.explorer.parameter 0.3.1

- correlation heatmap:
    - Display cells with errors as NAs.
    - Document the calculation of p-values and confidence intervals
    - Display parameter-visit combinations that lack data
    - Guard against missing data in click-through scatter plots
    - Indicate heatmap interactivity with hover-on pointer change

- boxplot: Provide flags for removing violin plots and p values from the user interface

- forest plot: Fix regression in calculation of plot height

# dv.explorer.parameter 0.3.0

- lineplot:
    - Improved early error feedback about default_visit_val parameter containing valid values

- boxplot:
    - Replaced single-visit boxplots with boxplots across multiple values of a selected x-axis variable (e.g. visits or treatments in crossover trials)
    
- scatterplot matrix:
    - Fixed labeling issue of selected analysis value

- Faster early error feedback

# dv.explorer.parameter 0.2.1

- lineplot:
    - Fixed malfunction of highlighting feature when reference lines are plotted 

# dv.explorer.parameter 0.2.0

- Bug Fixes

    - Scatterplot matrix: Fixed an issue where the analysis flag was plotted in the matrix alongside user-selected parameters
    - ROC:
        - Fixed an issue in the Summary tab where visualisation output was not produced for predictor/response combinations where the response has only one value; these are now included in the plot with a blank ROC entry
        - Fixed an issue in the Summary tab where visualisation output was not produced when no grouping variable was selected
    - Line plot: Fixed an issue where labels attached to reference line variables were not used in the plot legend

- Improvements

- Added Bootstrap 5 support
- ROC: USUBJID is now excluded from the grouping dropdown in the Summary tab
- Boxplot, ROC: Added quantile_type to the mod signature, allowing app creators to select their preferred quantile calculation algorithm

# dv.explorer.parameter 0.1.9

- boxplot, lineplot, scatter plot, scatter plot matrix, correlation heatmap, waterfall plus heatmap :
    - Added the option to filter the input dataset based on Y/N flag variables that exist in it.
- boxplot:
    - `mod_boxplot_papo` was already deprecated and now it has been completely removed

# dv.explorer.parameter 0.1.8

- lineplot:
    - Enhanced line plot visibility for user selected subjects  

# dv.explorer.parameter 0.1.6

- All modules:
    - Accept character() input for subject, category and parameter data.frame columns.
    - Reduce `value_vars` default values to "AVAL".
    - Improved error message when parameter names reoccur across categories and new helper function to address that situation.
    - De-export label helpers to avoid symbol overwritting warning for app creators that load package through `library`.

- wfphm:
    - Waterfall group menu does no longer include `character` variables.

- lineplot:
    - Improved display of simultaneous reference values.

- boxplot:
    - `mod_boxplot_papo` is deprecated and `mod_boxplot` can be used in its place.
    - Data count table headers are now shown correctly.

# dv.explorer.parameter 0.1.1

- boxplot:
    - Provide a checkbox under the "Other" UI menu to log-project the Y axis.
- lineplot:
    - Warn app creators against non-finite values in numeric visits.

# dv.explorer.parameter 0.1.0

- boxplot, correlation heatmap, forest plot, roc, scatter plot, scatter plot matrix, waterfall plus heatmap:
    - Remove support for data dispatchers.
    - Provide early feedback of module misconfiguration.

# dv.explorer.parameter 0.0.14

- lineplot, boxplot:
    - Use dv.manager's switch2mod instead of deprecated switch2.

# dv.explorer.parameter 0.0.13

- lineplot, boxplot:
    - Make receiver_id accept module identifiers instead of labels.

# dv.explorer.parameter 0.0.12

- lineplot:
    - Prevent spurious reactive update.

# dv.explorer.parameter 0.0.11

- lineplot:
    - Per-column default visit values. Breaking change, as it changes the expected type of `default_visit_val`.
    - Fixes order of x-axis visit ticks for continuous variables.

# dv.explorer.parameter 0.0.10

- lineplot hotfix:
    - Prevent suspendWhenHidden of dynamic UI.

# dv.explorer.parameter 0.0.9

- lineplot:
    - Y axis log projection menu option.
    - New `cdisc_visit_vars` parameter that accounts for missing Study Day 0 in CDISC datasets.
    - New `default_transparency_value` parameter.
    - Remove support for data dispatchers in favor of dataset names.

# dv.explorer.parameter 0.0.8

- WFPHM:
    - Fixes the error in conditional panels that prevented conditional panels in other modules to work properly.

# dv.explorer.parameter 0.0.7

- Lineplot:
    - Fix overlap of plot and data listings.

# dv.explorer.parameter 0.0.6

- Lineplot:
    - Prevent false-positive opaque error message at module startup.

- Correlation heatmap:
    - Provide clear error message when handed records with identical subject IDs, category, parameter and visit values.

# dv.explorer.parameter 0.0.5

- First Github release
- Renamed to dv.explorer.parameter


# dv.biomarker.general 0.0.4

- Correlation heatmap:
    - NA and Inf values are removed before the scatterplot to avoid spurious points
- Lineplot:
    - Lineplot does no longer crash when dataset is empty
    - Populates inline titles with column names when labels are not available
    - Brush selection behaves correctly when sidebar is expanded in dv.manager and it does not crash when the selection
      is empty
    - Prevents visit reset when dataset changes in module manager


- Migrated Waterfall plus heatmap module to dv.biomarker.general
- Migrated dv.roc to dv.biomarker.general

# dv.biomarker.general 0.0.3

- Lineplot:
    - Added summary data listing with aggregated centrality (mean, median, ...) and 
      dispersion (standard deviation, confidence interval, ...) scores.

- Correlation heatmap:
    - Selection interface now allows multiple, independent cross-visit and cross-parameter combinations.
    - Faster plot rendering.
    - Cleaner graphic output and better management of long axis labels.

# dv.biomarker.general 0.0.2

- Common:
    - Each module now explicitly specifies the value column used to generate the figures.
    - Default values are included in all modules.
    - Menus have been redesigned using shinyvalidate to provide more informative feedback regarding errors or missing selections.

- Boxplot:
    - Added functionality for saving/loading visualization states.

- Lineplot:
    - Added functionality for integration with other modules
    - Supports custom centrality and dispersion measures

- Fix:
    - Rectified issue where Boxplot added jitter in the y-axis unnecessarily.
    - Renamed `value_var` to `value_vars` in the Scatter Plot Matrix module to adhere to DV standards.
    - Improved error handling for correlation calculations in Scatter plot matrix

- Other:
    - Replaced the magrittr pipeline `%>%` with the base pipeline `|>`.
    - Resolved the issue with `subset_ds` for single column selections.
    - Implemented new synthetic datasets in mock_- functions and testing procedures.
    - Replaced `dv.selector` with locally developed selectors

# dv.biomarker.general 0.0.1

- Initial release with the following modules:
    - Boxplot: `vignette("boxplot")`
    - Scatterplot: `vignette("scatterplot")`
    - Lineplot: `vignette("lineplot")`
    - Scatterplotmatrix: `vignette("scatterplotmatrix")`
    - Forest plot: `vignette("forest")`
    - Scatterplot heatmap plot: `vignette("correlation_heatmap")`
