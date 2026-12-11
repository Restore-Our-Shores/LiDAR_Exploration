# Open LiDAR_Exploration.Rproj and run this file from top to bottom.
# From a terminal in the project directory, run Rscript walkthrough.R.
if (!file.exists("baseline.R")) stop("Open the RStudio project or run from its directory.")

pilot <- new.env()
source("baseline.R", local = pilot)

# 1. Check the published project reference point and the provisional study window.
# Both use NAD83(2011) / UTM 17N. Coordinates are in meters.
message("1. Review the project reference point and study window")
print(pilot$site)
print(pilot$window)

# 2. Download the NOAA tile if needed, then crop and map the 2022 elevation surface.
# A manually downloaded tile belongs in data/noaa. The README gives the exact name.
message("\n2. Build the NOAA elevation baseline")
elevation_ok <- tryCatch({
  pilot$build_baseline()
  coverage <- read.csv(file.path(pilot$output_dir, "coconut_point_2022_coverage.csv"))
  print(coverage[c("cell_size_m", "percent_valid", "no_data_cells")], row.names = FALSE)
  TRUE
}, error = function(error) {
  message("Elevation baseline failed. ", conditionMessage(error))
  FALSE
})

# 3. Fetch the District's mapped seagrass polygons and clip each year to the same window.
# Run this step independently of the DEM so either result can be cached on its own.
message("\n3. Clip the 2021, 2023, and 2025 seagrass layers")
seagrass_ok <- tryCatch({
  pilot$download_seagrass()
  TRUE
}, error = function(error) {
  message("Seagrass clipping failed. ", conditionMessage(error))
  FALSE
})

# 4. Review the map and coverage before drawing conclusions.
# Elevations use NAVD88. Confirm local tidal datums before calculating intertidal area.
# Use comparable coverage and field observations when comparing mapped habitat across years.
if (!elevation_ok || !seagrass_ok) {
  incomplete <- c("NOAA elevation baseline", "SJRWMD seagrass layers")[!c(elevation_ok, seagrass_ok)]
  stop("Incomplete workflow steps: ", paste(incomplete, collapse = ", "), ". See the source details above.", call. = FALSE)
}
message("\n4. Review the elevation map in outputs/ and seagrass GeoPackages in data/sjrwmd/")
