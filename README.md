# MARINE_VAL for monitoring CMIP7 simulations
See guidance to set up marine_val in (main) 

## Purpose of this branch
marine_val is adjusted here to work with a larger variety of model outputs including UKESM1.3, UKESM2, and UKCM2 for CMIP7, and NEMO-MEDUSA runs with DA for CMUG (ORCA025). To be able to run all set-ups from the same directory, some changes to the logic of the toolbox are made to keep the experiments separated and keep the code tidy. Those changes may affect the capability to run e.g. GOSI10 simulations with this branch, though I tested most changes in u-dw515 (a GOSI10 beta version) to ensure it's still working. 

## Use 
* In main directory, `run_experiment.sh` is used for running `marine_val`.
* In `run_experiment.sh`:
  * Set `RUNEXP` i.e. a directory for the experiment you want to run.
* In `EXT/${RUNEXP}` 
  * `run_monitoring.sh` : Is the script that is run; define the model ID, which `param.bash` is used for them, the `BATHYFILE` and `MASKFILE` (specific to the configuration), which `run_plot.bash` to run, how to name the output plots and where to save them. 
  * `param.bash` : define all links e.g. to CDFTOOLS (your local copy) and which metrics to plot as in main branch; define if your config is using a NEMO version before or after vn4 (`usePRENEMO4`) and EOS80/TEOS10 (`useTEOS10`)
  * `nam_cdf_names` : define variable names in the model
  * `run_plot_VAL*.bash` : define the plots and metrics to be plotted
 
 **Notes** 
 *  Note that not all metrics were working in the main branch when I created this branch, thus they are commented out.
 *  There can be multiple files for `param.bash` and `nam_cdf_names` per `RUNEXP` if you want to plot data from different configs (e.g. UKESM1.3 and UKESM2)
 *  The advantage of having this structure with definitions in `EXP/` instead of running MARINE_VAL from the command line is that it's reproducable how `marine_val` was run, e.g. which mesh mask was used.
 *  MARINE_VAL will by default process all data, not just the data that hasn't been processed yet. This is different in this branch (i.e. `last_proc_year` and `last_mass_year` in `run_monitoring.sh` 


**The mesh file**
Can be produced while running the model: `namelist_ref ` > `&namdom` > `nn_msh=1` > produces per-processor mesh files > rebuild 

It may need manual modification to change variable names, i.e. rename time (`time_counter`), bathymetry (`bathy_metry`), depth (`nav_lev`).

In the respective `nam_cdf_names`, `cn_bathymet` needs to be the variable name from the mesh file, not bathymetry file. 

## Known Issues 




