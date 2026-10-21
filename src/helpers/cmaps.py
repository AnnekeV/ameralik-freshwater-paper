"""cmaps.py  -  colour scheme for the Python figures (same as colors_ameralik.m)

Project:      Seasonal freshwater dynamics in a Greenlandic land-terminating
              glacial fjord revealed by observations paired with a
              reduced-physics model. JGR: Oceans (submitted).
Author:       Anneke Vries (ORCID 0000-0001-9970-1189), anneke.vries@nioz.nl
Affiliations: University of Edinburgh; NIOZ Royal Netherlands Institute for
              Sea Research; Utrecht University (IMAU)
Last worked on: 2025-11-14
"""
import seaborn as sns



# Get Seaborn's colorblind palette
cb_palette = sns.color_palette("colorblind", 10)

# Assign human-readable names to the colors
named_cb_colors = {
    'blue': cb_palette[0],
    'orange': cb_palette[1],
    'green': cb_palette[2],
    'red': cb_palette[3],
    'purple': cb_palette[4],
    'brown': cb_palette[5],
    'pink': cb_palette[6],
    'grey': cb_palette[7],
    'yellow': cb_palette[8],
    'cyan': cb_palette[9]
}

# make a list of all the names of data variables in dsSectorSum
data_varsFW = ['Liquid Runoff Ice Sheet',
 'Liquid Runoff Ice Caps',
 'Liquid Runoff Tundra',
 'Precipitation Fjords',
 'Solid Ice discharge (weighted mean)']
# colors_FW = ['tab:orange', 'plum', 'tab:green', 'tab:red', 'tab:blue']
colors_FW = [named_cb_colors['cyan'], named_cb_colors['purple'], named_cb_colors['green'], named_cb_colors['red'], named_cb_colors['blue']]
# colors_FW = [named_cb_colors['pink'], named_cb_colors['green'], named_cb_colors['purple'], named_cb_colors['brown'], named_cb_colors['blue']]



dict_colors_FW = dict(zip(data_varsFW, colors_FW))
dict_colors_FW['Solid Ice Discharge'] = dict_colors_FW['Solid Ice discharge (weighted mean)']
dict_colors_FW['Precipitation Fjords CARRA'] = dict_colors_FW['Precipitation Fjords']
dict_colors_FW['Basal melt'] = named_cb_colors['grey']
dict_colors_FW['Solid ice discharge (King2020)'] = dict_colors_FW['Solid Ice Discharge']