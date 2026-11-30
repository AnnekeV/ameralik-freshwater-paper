# Model runs (not in git)

The six runs `ameralik_combined_Kb{1e-05,1e-04,1e-03}_C0{1e+04,1e+05}.mat`, made by
`src/model/run_ameralik_sweep.m` with the FjordRPM fork `AnnekeV/fjordrpm_Ameralik` (commit `1f93473`, not published; see the main README, Model version).
Get them from the Zenodo archive (see the main README), or make them with `make model`.
Each file holds `s` (model output, daily), `p` (parameters), `t`, `f_run` (forcing) and `a`.
