# Run from LiDAR_Exploration.Rproj with source("baseline.R") or Rscript baseline.R.
noaa_root <- paste0(
  "https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/",
  "NGS_IndianRiverLagoon_FL_2022_10104/"
)
# NOAA names these tiles by their upper-left coordinates.
tile_name <- "2022_542000e_3101000n_dem.tif"
tile_url <- paste0(noaa_root, "block03_04/", tile_name)
site <- c(easting = 545594.987, northing = 3098454.167) # EPSG:6346
window <- c(west = 544400, north = 3100150, east = 546800, south = 3096750)
raw_dir <- file.path("data", "noaa")
output_dir <- "outputs"

gdal_bin <- Sys.getenv("GDAL_BIN")
if (!nzchar(gdal_bin) && .Platform$OS.type == "windows") {
  qgis <- Sys.glob(file.path(Sys.getenv("ProgramFiles"), "QGIS *", "bin"))
  qgis <- qgis[file.exists(file.path(qgis, "gdal_translate.exe"))]
  if (length(qgis)) gdal_bin <- tail(sort(qgis), 1L)
}
if (nzchar(gdal_bin)) {
  proj_data <- file.path(dirname(gdal_bin), "share", "proj")
  if (!nzchar(Sys.getenv("PROJ_DATA")) && file.exists(file.path(proj_data, "proj.db"))) {
    Sys.setenv(PROJ_DATA = proj_data)
  }
}

gdal <- function(tool, args) {
  command <- Sys.which(tool)
  if (nzchar(gdal_bin)) {
    extension <- if (.Platform$OS.type == "windows") ".exe" else ""
    command <- file.path(gdal_bin, paste0(tool, extension))
  }
  if (!nzchar(command) || !file.exists(command)) {
    stop("GDAL command unavailable: ", tool, ". Set GDAL_BIN to the GDAL bin directory.")
  }
  result <- suppressWarnings(system2(command, shQuote(as.character(args)), stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(result, "status"))) stop(tool, " failed:\n", paste(result, collapse = "\n"))
  result
}

download_tile <- function(destination) {
  if (file.exists(destination)) return(invisible(destination))
  staging <- tempfile(tmpdir = dirname(destination), fileext = ".tif")
  on.exit(unlink(staging), add = TRUE)
  old_options <- options(timeout = max(180, getOption("timeout")))
  on.exit(options(old_options), add = TRUE)
  tryCatch({
    status <- download.file(tile_url, staging, mode = "wb", method = "libcurl")
    if (status != 0L) stop("Download returned status ", status)
    gdal("gdalinfo", c("-checksum", staging))
  }, error = function(error) {
    stop("Unable to fetch or read the NOAA tile.\n", conditionMessage(error),
         "\nSource: ", tile_url, "\nLocal cache: ", destination, call. = FALSE)
  })
  if (!file.rename(staging, destination)) stop("Unable to cache ", destination)
  invisible(destination)
}

read_grid <- function(path) {
  names <- tolower(sub("\\s.*$", "", readLines(path, n = 6L)))
  header <- setNames(scan(path, what = list("", 0), nlines = 6L, quiet = TRUE)[[2]], names)
  nr <- header[["nrows"]]
  nc <- header[["ncols"]]
  step <- header[["cellsize"]]
  x <- header[["xllcorner"]] + step * (seq_len(nc) - 0.5)
  y <- header[["yllcorner"]] + step * (seq_len(nr) - 0.5)
  values <- scan(path, skip = 6L, quiet = TRUE)
  stopifnot(length(values) == nr * nc)
  values[values == header[["nodata_value"]]] <- NA_real_
  z <- matrix(values, nrow = nc)[, nr:1, drop = FALSE]
  list(x = x, y = y, z = z, step = step)
}

draw_baseline <- function(grid, path) {
  colors <- c("#083858", "#105987", "#2485A5", "#57ABC1", "#ABDBDD", "#EDE4BB", "#B5A66D", "#806640", "#4C3624")
  breaks <- c(min(-5, grid$z, na.rm = TRUE), -4, -3, -2, -1, 0, 1, 2, 4,
              max(5, grid$z, na.rm = TRUE))
  gap <- "#E1E5E8"
  png(path, width = 1540, height = 1390, res = 170)
  on.exit(dev.off(), add = TRUE)
  layout(matrix(c(1, 2), nrow = 1), widths = c(5, 2.6))
  par(mar = c(5.6, 5.7, 5.3, 0.8), mgp = c(2.6, 0.7, 0), las = 1, col.axis = "#374B56")
  plot(range(grid$x) + c(-0.5, 0.5) * grid$step,
       range(grid$y) + c(-0.5, 0.5) * grid$step, type = "n", asp = 1,
       axes = FALSE, xaxs = "i", yaxs = "i", xlab = "Easting (km)", ylab = "Northing (km)")
  usr <- par("usr")
  rect(usr[1], usr[3], usr[2], usr[4], col = gap, border = NA)
  image(grid$x, grid$y, grid$z, breaks = breaks, col = colors, add = TRUE, useRaster = TRUE)
  axis(1, at = c(544500, 545500, 546500), labels = c("544.5", "545.5", "546.5"))
  axis(2, at = seq(3097000, 3100000, 1000), labels = 3097:3100)
  box(col = "#62747E")
  points(site[1], site[2], pch = 21, bg = "#C84029", col = "white", lwd = 1.5, cex = 1.45)
  x <- usr[1] + 0.12 * diff(usr[1:2])
  y <- usr[3] + 0.08 * diff(usr[3:4])
  segments(x, y, x + 500, y, col = "white", lwd = 5)
  segments(x, y, x + 500, y, col = "#182C38", lwd = 2)
  text(x + 250, y, "500 m", pos = 3, cex = 0.75, font = 2, col = "#182C38")
  mtext("Coconut Point", side = 3, line = 2.8, adj = 0, cex = 1.8, font = 2, col = "#12364A")
  mtext("2022 topobathymetric elevation", side = 3, line = 1.1, adj = 0, cex = 1.1, col = "#374B56")
  mtext("NOAA NGS Digital Coast 10104  |  NAD83(2011) UTM 17N", side = 1, line = 4.35, adj = 0, cex = 0.69)

  par(mar = c(5.6, 0, 5.3, 0.8))
  plot.new()
  legend("topleft", inset = 0.02, title = "Elevation (m NAVD88)",
         legend = c("4 and above", "2 to 4", "1 to 2", "0 to 1", "-1 to 0", "-2 to -1",
                    "-3 to -2", "-4 to -3", "Below -4", "No data / outside crop"),
         fill = c(rev(colors), gap), border = NA, bty = "n", x.intersp = 0.65, cex = 0.87, y.intersp = 1.32)
  # The reference point marks the published project location, whose footprint is pending.
  legend(0.02, 0.43, legend = "Project reference point", pch = 21, pt.bg = "#C84029",
         col = "#8E2C1D", bty = "n", cex = 0.84, pt.cex = 1.4)
  text(0.04, 0.33, "Provisional study extent\nFebruary to June 2022\nNorth is up", adj = c(0, 1),
       cex = 0.82, col = "#374B56")
}

build_baseline <- function() {
  dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
  dir.create(output_dir, showWarnings = FALSE)
  tile <- file.path(raw_dir, tile_name)
  download_tile(tile)
  projection <- gdal("gdalsrsinfo", c("-o", "wkt2_2019", tile))
  horizontal_ok <- any(grepl('ID["EPSG",6346]', projection, fixed = TRUE))
  has_vertical <- any(grepl("VERTCRS[", projection, fixed = TRUE))
  navd88_ok <- any(grepl('ID["EPSG",5703]', projection, fixed = TRUE))
  if (!horizontal_ok || (has_vertical && !navd88_ok)) {
    stop("Unexpected coordinate system in ", tile, ". Expected NAD83(2011) / UTM 17N and NAVD88 elevations.")
  }

  staging <- tempfile("coconut-point-")
  dir.create(staging)
  on.exit(unlink(staging, recursive = TRUE), add = TRUE)
  tif <- file.path(staging, "coconut_point_2022_elevation_navd88.tif")
  asc <- file.path(staging, "grid.asc")
  map <- file.path(staging, "coconut_point_2022_elevation.png")
  coverage <- file.path(staging, "coconut_point_2022_coverage.csv")
  gdal("gdal_translate", c("-epo", "-projwin", window, "-co", "COMPRESS=DEFLATE", tile, tif))
  gdal("gdal_translate", c("-of", "AAIGrid", tif, asc))
  grid <- read_grid(asc)
  valid <- is.finite(grid$z)
  if (!any(valid)) stop("The pilot window contains no valid DEM cells.")
  write.csv(data.frame(
    source = tile_url, crs = "EPSG:6346", vertical_datum = "NAVD88", cell_size_m = grid$step,
    west_m = min(grid$x) - grid$step / 2, east_m = max(grid$x) + grid$step / 2,
    south_m = min(grid$y) - grid$step / 2, north_m = max(grid$y) + grid$step / 2,
    cells = length(valid), valid_cells = sum(valid), no_data_cells = sum(!valid),
    percent_valid = round(100 * mean(valid), 2), min_elevation_m = min(grid$z[valid]),
    max_elevation_m = max(grid$z[valid])
  ), coverage, row.names = FALSE)
  draw_baseline(grid, map)
  files <- c(tif, map, coverage)
  if (!all(file.copy(files, output_dir, overwrite = TRUE))) stop("Unable to write all baseline outputs.")
  message("Elevation map, cropped GeoTIFF, and coverage summary written to ", output_dir)
}

download_seagrass <- function() {
  service <- paste0("https://services.arcgis.com/s8wtJX9suxFen6TA/arcgis/rest/services/",
                    "OpenData_Wetlands_Seagrass/FeatureServer/")
  layers <- c(`2021` = 67, `2023` = 23, `2025` = 25)
  habitat_dir <- file.path("data", "sjrwmd")
  dir.create(habitat_dir, recursive = TRUE, showWarnings = FALSE)
  # WGS84 envelope contains all four transformed corners of the UTM pilot window.
  query <- paste0("/query?where=1%3D1&geometry=-80.549%2C27.995%2C-80.523%2C28.026",
                  "&geometryType=esriGeometryEnvelope&inSR=4326&spatialRel=esriSpatialRelIntersects",
                  "&outSR=4326&outFields=*&returnGeometry=true&f=geojson")
  staging <- tempfile("coconut-seagrass-")
  dir.create(staging)
  on.exit(unlink(staging, recursive = TRUE), add = TRUE)
  for (year in names(layers)) {
    name <- paste0("sjrwmd_irl_seagrass_", year, ".gpkg")
    destination <- file.path(habitat_dir, name)
    if (file.exists(destination)) next
    url <- paste0(service, layers[[year]], query)
    response <- file.path(staging, paste0(year, ".geojson"))
    if (download.file(url, response, mode = "wb", method = "libcurl") != 0L) stop("Could not fetch ", url)
    contents <- readLines(response, warn = FALSE)
    if (any(grepl('"exceededTransferLimit"\\s*:\\s*true', contents)) ||
        !any(grepl('"type"\\s*:\\s*"FeatureCollection"', contents))) {
      stop("Incomplete or invalid ArcGIS response: ", url)
    }
    clipped <- file.path(staging, name)
    gdal("ogr2ogr", c("-f", "GPKG", "-t_srs", "EPSG:6346", "-clipdst",
                     window[c("west", "south", "east", "north")], "-nln", "seagrass", clipped, response))
    if (!file.copy(clipped, destination)) stop("Unable to cache ", destination)
    message("Cached District seagrass polygons for ", year)
  }
}

# The walkthrough loads these functions in a separate environment.
if (sys.nframe() == 0L || identical(environment(), globalenv())) {
  if ("--seagrass" %in% commandArgs(trailingOnly = TRUE)) download_seagrass() else build_baseline()
}
