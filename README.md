# Coconut Point pilot

The [draft assessment proposal](Coconut_Point_Pilot_Draft.html) covers habitat, living shoreline suitability and before-and-after monitoring for Restore Our Shores. Open it in a browser to read or print it.

## Generate the elevation baseline

Open `LiDAR_Exploration.Rproj`, then open [walkthrough.R](walkthrough.R) and run it from top to bottom. The script displays the study area coordinates, builds the elevation map and coverage summary, and fetches the three seagrass layers. From a terminal in the project directory, use `Rscript walkthrough.R` to run all steps or use the individual commands below.

```text
Rscript baseline.R
Rscript baseline.R --seagrass
```

The workflow uses base R and GDAL command-line utilities. It detects a standard Windows QGIS installation or uses GDAL from `PATH`. Set `GDAL_BIN` to the GDAL executable directory for a custom installation. No additional R packages are required.

The first command caches the NOAA GeoTIFF under `data/noaa/` and writes a cropped GeoTIFF, PNG map and coverage CSV under `outputs/`. If the network is unavailable inside R, download the [same NOAA tile](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/NGS_IndianRiverLagoon_FL_2022_10104/block03_04/2022_542000e_3101000n_dem.tif) through a network-enabled browser and save it as `data/noaa/2022_542000e_3101000n_dem.tif`. Re-running the command uses that path. If substituting a verified NOAA file from Digital Coast, retain the native horizontal CRS, NAVD88 vertical datum, and full provisional extent.

The second command queries and clips the SJRWMD 2021, 2023 and 2025 seagrass polygons and caches a GeoPackage per year under `data/sjrwmd/`. The vintages are separate observations. Calculate habitat change within a comparable mapped footprint and check field evidence before interpreting shoreline-scale changes.

## Study extent and data sources

The project reference location is 28.010518° N, 80.536229° W. The provisional map window is 544400–546800 m easting and 3096750–3100150 m northing in NAD83(2011) / UTM 17N (EPSG:6346). The crop includes surrounding terrain and water. Shoreline reach comparisons require a lagoon-side analysis corridor and partner-confirmed reach and treatment geometries. Elevations are meters relative to NAVD88. NOAA gaps remain missing, and negative elevations alone do not identify inundation or habitat.

| Source | Use |
| --- | --- |
| [NOAA 2022 topobathymetric DEM 10104](https://www.fisheries.noaa.gov/inport/item/72374) and [published tile list](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/dem/NGS_IndianRiverLagoon_FL_2022_10104/urllist10104.txt) | Elevation and coverage workflow |
| [SJRWMD seagrass service](https://services.arcgis.com/s8wtJX9suxFen6TA/arcgis/rest/services/OpenData_Wetlands_Seagrass/FeatureServer) | Layers 67, 23 and 25 for 2021, 2023 and 2025 |
| [NOAA 2022 classified point cloud 10103](https://www.fisheries.noaa.gov/inport/item/72158) and [NAVD88 download](https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/laz/geoid18/10103/index.html) | Subset after defining survey reaches. Check class 64 vegetation returns and class 45 no-bottom returns separately. |
| [NOAA VDatum](https://vdatum.noaa.gov/docs/userguide.html) | Check local transformation coverage and uncertainty before estimating tidal elevations. |
| [February 2025 IRLNEP design packet](https://onelagoon.org/wp-content/uploads/2025-02-14-BOD-Packet-1.pdf#page=25) | Published project location, partners, and design scope |

The public NOAA and SJRWMD data hosts were unreachable from the workspace during setup. The baseline processing was tested on a local fixture. The real elevation map and habitat summaries require the source data.
