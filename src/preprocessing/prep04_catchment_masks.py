"""prep04_catchment_masks.py  -  catchment outlines -> which 1 km RACMO cells drain into Ameralik

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2025-11-13 (convert_ameralik_catchment_from_shp_to_netcdf.py)

Why this file exists: runoff is computed per 1 km RACMO grid cell. To get the runoff into
    Ameralik, each cell must be assigned to the ice sheet (GrIS), ice-cap (GIC) or tundra
    part of the Ameralik catchment. The catchment outlines were drawn in QGIS (QGreenland,
    ice basins after Mankoff et al. 2020); this turns them into masks on the RACMO grid.
In:      catchment outlines (QGIS):  <AMERALIK_CATCHMENTS>/ice_basin_ameralik.shp,
                                     <AMERALIK_CATCHMENTS>/tundra_basin_ameralik_no_ice_removed.gpkg
         RACMO 1 km masks and coordinates:
             <AMERALIK_RAW_RACMO>/RACMO2.3p2/FGRN055/Downscaling_GR/GrIS_topo_icemask_lsm_tundra_basins_ocean_lon_lat_1km.nc
Out:     data/interim/ameralik_region_masks.nc   the RACMO masks + Ameralik_GrIS, Ameralik_GIC,
         Ameralik_Tundra (and Ameralik_tundra_incl_ice), all on the 1 km grid
Run:     python src/preprocessing/prep04_catchment_masks.py   (environment-preprocessing-racmo.yml)
Checked: output compared with the mask file used for the runoff CSVs (see the commit that added this file)

Converted from fjord_modelling_ameralik/notebooks/exploration/runoff_past/
convert_ameralik_catchment_from_shp_to_netcdf.py (Anneke Vries, 2025-11-13). Code unchanged
except: paths; the 1 km lat/lon now come from the LAT/LON variables of the RACMO mask file
(the original took them from a runoff file, ..._193909_202303_1km.nc, that is no longer
available; both are the same 1 km grid); the PROJ_LIB fix for one machine and the plots are
left out.
"""
import os
import sys
from pathlib import Path

import numpy as np
import xarray as xr
import geopandas as gpd
import regionmask

sys.path.append(str(Path(__file__).resolve().parents[1]))   # src/
from paths import DATA, raw

# ================================================================
# File Paths
# ================================================================
RACMO_1KM = raw("racmo") / "RACMO2.3p2/FGRN055/Downscaling_GR"
CATCHMENTS = Path(os.environ.get("AMERALIK_CATCHMENTS",
                                 Path.home() / "Documents/QGreenland_v3.0.0/Catchment_Ameralik"))
if not CATCHMENTS.is_dir():
    raise FileNotFoundError(f"Catchment outlines not found in {CATCHMENTS}; set AMERALIK_CATCHMENTS "
                            "(see data/raw/README.md).")

path_mask2 = RACMO_1KM / "GrIS_topo_icemask_lsm_tundra_basins_ocean_lon_lat_1km.nc"

# Catchment Ameralik over Ice and Tundra, made in QGIS
path_GrIS = CATCHMENTS / "ice_basin_ameralik.shp"
path_tundra = CATCHMENTS / "tundra_basin_ameralik_no_ice_removed.gpkg"

# ================================================================
# Load Base Mask Dataset (also gives the 1 km lat/lon)
# ================================================================
print("Loading base mask datasets...")
mask2 = xr.open_dataset(path_mask2).squeeze()
lats = mask2['LAT'].values
lons = mask2['LON'].values

# ================================================================
# Load and Inspect Shapefiles
# ================================================================
print("Loading Ameralik shapefiles...")
gdf_GrIS = gpd.read_file(path_GrIS)
gdf_tundra = gpd.read_file(path_tundra)

# Ensure both shapefiles are in WGS84 (EPSG:4326)
gdf_GrIS_4326 = gdf_GrIS.to_crs("EPSG:4326")
gdf_GrIS_4326['fid'] = gdf_GrIS_4326['fid'].astype(str)  # Ensure 'fid' is string type
gdf_tundra_4326 = gdf_tundra.to_crs("EPSG:4326")

# ================================================================
# Create Region Masks
# ================================================================
print("Creating region masks...")
regions_GrIS = regionmask.from_geopandas(gdf_GrIS_4326, names="fid", abbrevs="fid")
mask_GrIS = regions_GrIS.mask(lons, lats)

regions_tundra = regionmask.from_geopandas(gdf_tundra_4326)
mask_tundra = regions_tundra.mask(lons, lats)
mask_tundra_bool = mask_tundra == 0
mask_GrIS_bool = mask_GrIS > 0

# ================================================================
# Integrate Ameralik Masks into RACMO Mask Dataset
# ================================================================
print("Integrating Ameralik masks into RACMO dataset...")

mask2['Ameralik_GrIS'] = xr.DataArray(
    mask_GrIS_bool.values,
    dims=mask2['GrIS'].dims,
    coords=mask2['GrIS'].coords,
)

mask2['Ameralik_tundra_incl_ice'] = xr.DataArray(
    mask_tundra_bool.values,
    dims=mask2['GrIS'].dims,
    coords=mask2['GrIS'].coords,
)

# Derived masks
mask2['Ameralik_Tundra'] = mask2['Tundra'].astype(bool) & mask2['Ameralik_tundra_incl_ice'].astype(bool)
mask2['Ameralik_GIC'] = mask2['GIC'].astype(bool) & mask2['Ameralik_tundra_incl_ice'].astype(bool)

for v in mask2.variables:
    mask2[v].encoding.clear()
    mask2[v].attrs.pop("missing_value", None)
    mask2[v].attrs.pop("_FillValue", None)

out = DATA / "interim" / "ameralik_region_masks.nc"
out.parent.mkdir(parents=True, exist_ok=True)
mask2.to_netcdf(out)
print(f"Wrote {out}")
for v in ['Ameralik_GrIS', 'Ameralik_GIC', 'Ameralik_Tundra']:
    print(f"  {v}: {int(mask2[v].sum())} cells of 1 km2")
