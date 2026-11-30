# fig03_forcing.py  -  Fig. 3: model forcing 2018-2019
#   Author:  Anneke Vries  |  last worked on: 2026-10-21
#   Aim:     show the forcing: shelf salinity and temperature at GF3, air temperature at Nuuk, RACMO runoff
#   In:      data/interim/CTDs/GF3_2018_2019.nc, data/external/DMI/425000.csv,
#            data/processed/runoff_2026-05/racmo_ameralik_*_runoff_2015_2020.csv
#   Out:     reports/figures/fig03_forcing.png  (run: make figures-python, which sets MPLBACKEND=Agg)
#   Converted from fjord_modelling_ameralik/notebooks/exploration/fig_forcing.ipynb: the cells that make
#   the figure, code unchanged except for file paths and the removed plt.show().

# --- notebook cell 0 ---
import matplotlib.pyplot as plt
import os
import pandas as pd
import xarray as xr
import numpy as np
import cmocean.cm as cmo
import plotly.express as px
import matplotlib.dates as mdates


# import everything from the ../dicts.py
import sys
from pathlib import Path
sys.path.append(str(Path(__file__).resolve().parents[1]))          # src/
sys.path.append(str(Path(__file__).resolve().parents[1] / 'helpers'))  # src/helpers/

from cmaps import dict_colors_FW
from paths import DATA, FIGURES, need, DMI_HINT

# --- notebook cell 3 ---
# DMI station 4250 (Nuuk), hourly, UTC. Raw station file if present, else the processed
# 2018-2019 subset in the Zenodo record (src/preprocessing/prep04_air_temperature_dmi.m;
# same numbers, and the figure comes out byte-identical either way).
file_DMI = DATA / 'external/DMI/425000.csv'
file_DMI_processed = DATA / 'processed/dmi_4250_nuuk_air_temperature_2018_2019.csv'
if file_DMI.is_file():
    file_symbols_dmi = need(DATA / 'external/DMI/symbols_dmi.csv', DMI_HINT)

    df_dmi = pd.read_csv(file_DMI, delimiter=';')
    df_symbols_dmi = pd.read_csv(file_symbols_dmi, index_col=None)

    # map symbol codes to descriptions number, variable to dict
    symbol_dict = pd.Series(df_symbols_dmi.variable.values,index=df_symbols_dmi.number).to_dict()
    df_dmi = df_dmi.rename(columns=symbol_dict)
    df_dmi["date"] = pd.to_datetime(df_dmi[['Year', 'Month', 'Day', 'hour']])

    non_nan_cols = []
    for col in df_dmi.columns:
        col_str = f"{col}"
        if not "nan" in col_str:
            non_nan_cols.append(col_str)
    df_dmi = df_dmi[non_nan_cols]
    df_dmi = df_dmi.set_index('date')
    df_dmi_long = df_dmi.copy()
    ds_dmi = df_dmi_long.to_xarray()
else:
    df_dmi = pd.read_csv(need(file_DMI_processed, DMI_HINT), comment='#', parse_dates=['time_utc'])
    df_dmi = df_dmi.rename(columns={'time_utc': 'date', 'air_temperature_degC': 'temperature'})
    ds_dmi = df_dmi.set_index('date').to_xarray()

# --- notebook cell 6 ---
# open ds_2018.rename_vars({v: clean_name(v) for v in ds_2018.variables}).to_netcdf(directory / 'data/interim/CTDs/GF3_2018.nc')
# ds_2019.rename_vars({v: clean_name(v) for v in ds_2019.variables}).to_netcdf(directory / 'data/interim/CTDs/GF3_2019.nc')÷

ds_GF3_2018_2019 = xr.open_dataset(DATA / 'interim/CTDs/GF3_2018_2019.nc')
ds_GF3 = ds_GF3_2018_2019
unique_CTD_dates = np.unique(ds_GF3['datedatetime'].dt.date)

# --- notebook cell 9 ---
df_ice = pd.read_csv(DATA / 'processed/runoff_2026-05/racmo_ameralik_gris_runoff_2015_2020.csv')
df_ice['time'] = pd.to_datetime(df_ice['time'])

df_GIC = pd.read_csv(DATA / 'processed/runoff_2026-05/racmo_ameralik_gic_runoff_2015_2020.csv')
df_GIC['time'] = pd.to_datetime(df_GIC['time'])

df_tundra = pd.read_csv(DATA / 'processed/runoff_2026-05/racmo_ameralik_tundra_runoff_2015_2020.csv')
df_tundra['time'] = pd.to_datetime(df_tundra['time'])

# --- notebook cell 10 ---

# Prepare x-axis (assuming all time arrays align)
x = df_ice['time']

# Prepare data in matching order
ice   = df_ice['runoff_m3_s']
gic   = df_GIC['runoff_m3_s']
tund  = df_tundra['runoff_m3_s']

# --- notebook cell 13 ---
def only_keel_lower_left_spine(ax):
    # hide top and right spines
    ax.spines['top'].set_visible(False)
    ax.spines['right'].set_visible(False)
    
    # show only bottom and left spines
    ax.spines['bottom'].set_visible(True)
    ax.spines['left'].set_visible(True)
    
    # optional: make spines thicker
    ax.spines['bottom'].set_linewidth(1.5)
    ax.spines['left'].set_linewidth(1.5)


def only_keep_upper_left_spine(ax):
    # hide bottom and right spines
    ax.spines['bottom'].set_visible(False)
    ax.spines['right'].set_visible(False)
    
    # show only top and left spines
    ax.spines['top'].set_visible(True)
    ax.spines['left'].set_visible(True)
    
    # optional: make spines thicker
    ax.spines['top'].set_linewidth(1.5)
    ax.spines['left'].set_linewidth(1.5)

# --- notebook cell 14 ---
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import xarray as xr
import cmocean.cm as cmo

fig, axes = plt.subplots(
    4, 1, 
    figsize=(10, 10), 
    gridspec_kw={'height_ratios': [3, 3, 1.5, 2]}, 
    sharex=True
)

x_start = pd.to_datetime('2018-01-01')
x_end = pd.to_datetime('2019-12-31')

# -------------------------------------------------------
# Panel A: Salinity
# -------------------------------------------------------
sal_plot = ds_GF3['sal00'].plot.contourf(
    ax=axes[0],
    cmap=cmo.haline,
    levels=13,
    robust=True,
    add_colorbar=False
)
axes[0].set_ylim(350, 0)
axes[0].set_xlim(x_start, x_end)
for date in unique_CTD_dates:
    axes[0].axvline(pd.to_datetime(date), color='white', linestyle='--', alpha=0.5)
axes[0].text(
    0.02, 0.9, "a)", transform=axes[0].transAxes,
    fontsize=14, fontweight='bold', color='white'
)
axes[0].set_ylabel('Depth (m)')
only_keep_upper_left_spine(axes[0])

# Colorbar outside
cbar_ax1 = fig.add_axes([0.905, 0.715, 0.015, 0.26])  # [left, bottom, width, height]
cbarS = fig.colorbar(sal_plot, cax=cbar_ax1, orientation='vertical')
cbarS.set_label('Salinity')  # rotation optional

# -------------------------------------------------------
# Panel B: Potential Temperature
# -------------------------------------------------------
temp_plot = ds_GF3['potemp090C'].plot.contourf(
    ax=axes[1],
    cmap=cmo.thermal,
    vmin=-1.5,
    vmax=6,
    levels=np.arange(-1.5, 6.5, 0.5),
    add_colorbar=False
)
axes[1].set_ylabel('Depth (m)')
axes[1].set_ylim(350, 0)
axes[1].set_xlim(x_start, x_end)
for date in unique_CTD_dates:
    axes[1].axvline(pd.to_datetime(date), color='white', linestyle='--', alpha=0.5)
axes[1].text(
    0.02, 0.9, "b)", transform=axes[1].transAxes,
    fontsize=14, fontweight='bold', color='white'
)
only_keep_upper_left_spine(axes[1])

# Colorbar outside
cbar_ax2 = fig.add_axes([0.905, 0.48, 0.015, 0.2])  # [left, bottom, width, height]
cbarT = fig.colorbar(temp_plot, cax=cbar_ax2, orientation='vertical')
cbarT.set_label('Potential Temperature (°C)')  # rotation optional
# -------------------------------------------------------
# Panel C: DMI Surface Temperature
# -------------------------------------------------------
temp_data = ds_dmi['temperature'].sel(date=slice('2018-01-01', '2019-12-31'))
# Ensure the date coordinate is datetime
temp_data['date'] = pd.to_datetime(temp_data['date'].values)

# Create full hourly date array
full_date = pd.date_range(
    start=temp_data['date'].min().values,
    end=temp_data['date'].max().values,
    freq='H'
)

# Reindex to full hourly array; missing hours filled with NaN
temp_data_hourly = temp_data.reindex(date=full_date)

# Plot while ignoring NaNs, black and thinner line
temp_data_hourly.plot(
    ax=axes[2],
    color='black',
    linewidth=1,
    zorder=2
)

axes[2].text(
    0.02, 0.9, "c)", transform=axes[2].transAxes,
    fontsize=14, fontweight='bold', color='black'
)
axes[2].set_ylabel("Air temperature (°C)")
only_keel_lower_left_spine(axes[2])

# -------------------------------------------------------
# Panel D: RACMO Stacked Runoff
# -------------------------------------------------------
# Stackplot with transparent areas
axes[3].stackplot(
    x,
    gic, tund, ice,
    labels=[
        "RACMO GIC runoff (m³/s)",
        "RACMO Tundra runoff (m³/s)",
        "RACMO GrIS runoff (m³/s)",
    ],
    colors=[
        dict_colors_FW["Liquid Runoff Ice Caps"],
        dict_colors_FW["Liquid Runoff Tundra"],
        dict_colors_FW["Liquid Runoff Ice Sheet"],
    ],
    alpha=0.2  # make stacked areas very transparent
)

# Draw lines on top
axes[3].plot(x, gic, color=dict_colors_FW["Liquid Runoff Ice Caps"], linewidth=1.5)
axes[3].plot(x, tund+gic, color=dict_colors_FW["Liquid Runoff Tundra"], linewidth=1.5)
axes[3].plot(x, ice+tund+gic, color=dict_colors_FW["Liquid Runoff Ice Sheet"], linewidth=1.5)

axes[3].set_xlim(x_start, x_end)
axes[3].text(
    0.02, 0.9, "d)", transform=axes[3].transAxes,
    fontsize=14, fontweight='bold', color='black'
)
axes[3].set_ylabel("Runoff (m³/s)")
axes[3].legend(frameon=False)
only_keel_lower_left_spine(axes[3])

# Adjust layout
for i in range(3):
    axes[i].set_xlabel('') 


# Define monthly ticks
months = mdates.MonthLocator()  # every month

# Panel A: Salinity
axes[0].xaxis.set_major_locator(months)
axes[0].xaxis.tick_top()  # move ticks to top

# Panel B: Potential Temperature
axes[1].xaxis.set_major_locator(months)
axes[1].xaxis.tick_top()  # move ticks to top

# Panel C & D: keep x-axis ticks at bottom
axes[2].xaxis.set_major_locator(months)
axes[3].xaxis.set_major_locator(months)



plt.tight_layout()
plt.subplots_adjust(right=0.895)  # leave space for colorbars (B1 2026-10-21: was 0.92, bars at 0.93; salinity label was cut off)
plt.savefig(FIGURES / 'fig03_forcing.png', dpi=450)
