# Proteomics-Based Clustering for Endotype Discovery in Chronic Kidney Disease: Insights from the UK Biobank

TDS 2024-2025 Project 2 (Endotypes)

Group 12

- [Proteomics-Based Clustering for Endotype Discovery in Chronic Kidney Disease: Insights from the UK Biobank](#proteomics-based-clustering-for-endotype-discovery-in-chronic-kidney-disease-insights-from-the-uk-biobank)
  - [Scripts](#scripts)
  - [Dependency management with `conda`](#dependency-management-with-conda)
    - [Replicating our conda environment](#replicating-our-conda-environment)
    - [Activating conda environment `tdsgrp12`](#activating-conda-environment-tdsgrp12)
    - [Installing new packages](#installing-new-packages)
    - [Updating environment with new configuration](#updating-environment-with-new-configuration)
  - [Version control with `git`](#version-control-with-git)
    - [Setting up the git repository on the HPC](#setting-up-the-git-repository-on-the-hpc)
    - [Making changes to the repository / common git commands](#making-changes-to-the-repository--common-git-commands)
  - [Submitting jobs](#submitting-jobs)

## Scripts
Scripts used for analysis can be found in `scripts/`. 
1. `01-preprocess_proteins`: Preprocessing scripts for protein data from UKBB, originally from `/rds/general/project/hda_24-25/live/TDS/Proteins/Scripts/`
2. `02-outcome_definition`: Scripts for defining and extracting cases from UKBB, originally from `/rds/general/project/hda_24-25/live/TDS/secret_user/outcome_definition`
3. `03-extraction_and_recoding`: Scripts extracting and recoding other/confounding variables from UKBB
   - 01 to 03 were originally from `/rds/general/project/hda_24-25/live/TDS/secret_user/extraction_and_recoding`
   - `04-comorbidities.sh`: extracts year of diagnosis for comorbidities, from ICD10 codes in the HES registries and self-reported data
   - `05-aggregate_variables.sh`: is our custom script for aggregating variables 
     - recover and manually recode data lost during recoding with `03-recode_extracted.sh`
     - aggregate fields where participants provided multiple responses/measurements (original script `aggregate_arrays.sh` did not work for us)
4. `04-finalise_dataset`: prepare final dataset for analysis and partition data 
   - `01-ckd_status.sh`: define CKD status (identify prevalent/incident/eligible participants) 
   - `02-subset_data.sh`: identify final sample as per inclusion criteria and save to separate file
     - `⁠last_update.txt` - log dataset version ("Last updated: 2025-03-02_18:50:51")
     - ⁠`sample_eids_10years.rds` - eids of participants in the final sample (2022 people)
     - `proteins_scaled_10years.rds` - proteins data has been scaled for our final sample
     - ⁠`scaling_params.rds` - parameters used to scale the proteomics data (mean and sd), which should be used to scale any new proteomics data in future applications of our models
     - ⁠`comorbidities_10years.rds`: comorbidity data for our final sample
     - ⁠`covars_10years.rds` 
       - demographic/lifestyle data 
       - time to event data 
         - event dates: recr_date, ckd_date, death_date, esrd_date
         - flags indicating if N18 was a primary/secondary cause of death: death_ckd_pri, death_ckd_sec, death_ckd_any
5. `05-clustering`: apply UMAP for dimensionality reduction, then GMM
   - best params identified by gridsearch
   - final number of clusters = 3
6. `06-characterize_clusters`: models to identify associations with cluster membership (one-vs-all approach)
   - `01-split_sample.sh`: divide data into 50-30-20 subsets, ensuring proportion of cluster members in each subset
     - 50% variable selection (stability-enhanced LASSO)
     - 30% refit (logistic regression)
     - alternatively, combine 50% + 30% = 80% for train (RF models, cox models)
     - 20% test (all models)
   - `02-proteins_profile`: protein associations
     - `02_1-proteins_random_forest.sh`: Random Forest models
     - `02_2-proteins_lasso.sh`: stability-enhanced LASSO models (old results, removed from final analysis)
   - `03-covariates_profile`: phenotype associations
     - `03_1-preprocess_covars_domains.R`: preprocess phenotypes (compute additional variables, rename/recode variables, summarize with table 1 etc)
     - `03_2` to `03_4`: RF models
     - `03_4` - `03_7`: stability-enhanced LASSO logistic regression models
7. `07-outcome_prediction`: cox models evaluating predictive value of clusters with respect to time-to-ESRD-diagnosis and time-to-death (all-cause mortality)
   - `TTE_analysis.sh`: main script
   - `censored_dates.R`: censoring dates for HES and death registries
8. `utils/` folder contains helpful scripts
   - `rcs_cluster_scripts`: scripts from https://github.com/ImperialCollegeLondon/rcs_cluster_scripts, see [README](./utils/rcs_cluster_scripts/README.md) for details
   - `mod_folder_permissions.sh`: run at the end of each job script to ensure all members have access to outputs 

## Dependency management with `conda`
The dependencies for this project are stored in the conda environment configuration file [`tdsgrp12_env.yml`](./config/tdsgrp12_env.yml). This enables the creation of a consistent set of packages/libraries and avoid conflicts between versions. 

You can read more about managing conda environments [here](https://docs.conda.io/projects/conda/en/latest/user-guide/tasks/manage-environments.html#).

### Replicating our conda environment
To recreate our conda environment `tdsgrp12` with R v4.4.2, 
```
module load anaconda3/personal 
conda env create -n tdsgrp12 --file config/tdsgrp12_env.yml
```

### Activating conda environment `tdsgrp12`
Activate the environment before running any R scripts or other conda commands to install/remove/update packages. 
```
module load anaconda3/personal 
source activate tdsgrp12
```

### Installing new packages
- Most packages should be installed through the command line with 
  - `conda install conda-forge::r-PACKAGENAME` 
  - `conda install bioconda::r-PACKAGENAME`
  - `conda install bioconda::bioconductor-PACKAGENAME` for Bioconductor packages 
- Avoid installing packages with `install.packages()` or `BiocManager::install()` in R as these packages will not be tracked by conda and can cause conflicts with existing packages in the environment.
- After installing a new package, remember to update the environment configuration file, `tdsgrp12_env.yml`
	```
	conda env export > config/tdsgrp12_env.yml
	```

> **NOTE:** this is with the exception of [01-preprocess_proteins/03-denoise.R](./scripts/01-preprocess_proteins/03-denoise.R)
>- this script required `lme4` to be installed from CRAN as there were issues with the versions available through conda (lme4=1.1_35.5 and r-matrix=1.7_2 from conda-forge)
> ```
> Warning message:
> In check_dep_version() : ABI version mismatch: 
> lme4 was built with Matrix ABI version 1
> Current Matrix ABI version is 2
> Please re-install lme4 from source or restore original ‘Matrix’ package
> ```
>- the libraries for running just this file are managed with `renv` instead (docs [here](https://rstudio.github.io/renv/articles/renv.html))
>- the renv was created using [init_lme4_renv.R](./scripts/01-preprocess_proteins/init_lme4_renv.R), and reactivated whenever [03-denoise.R](./scripts/01-preprocess_proteins/03-denoise.R) is run
>- there is no need to run [init_lme4_renv.R](./scripts/01-preprocess_proteins/init_lme4_renv.R) each time before [03-denoise.R](./scripts/01-preprocess_proteins/03-denoise.R), this script is just shared for reference

### Updating environment with new configuration
Whenever changes are made to `tdsgrp12_env.yml` (e.g. someone installed a new package), update the `tdsgrp12` conda environment to include these changes. 
```
conda env update --file tdsgrp12_env.yml --prune
```

## Version control with `git`
### Setting up the git repository on the HPC
Create a `clone`/copy of this repository in your home folder (`~`) on the HPC. 
1. Connect to the HPC
	```
	ssh HPC_USERNAME@login.hpc.ic.ac.uk
	```
2. Add github credentials
   1. On the HPC, set up a new SSH key following instructions [here](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/generating-a-new-ssh-key-and-adding-it-to-the-ssh-agent)
    - Generating a new SSH key (steps 1-3)
    - Adding your SSH key to the ssh-agent (steps 1-3)
   2. On the github website, add this SSH key to your account following instructions [here](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/adding-a-new-ssh-key-to-your-github-account) 
    - Adding a new SSH key to your account (steps 1-8)
3. Make a copy of the git repository
   -  Copy the SSH URL for the repository 
   -  `git clone REPO_SSH_URL`
   -  this should create a folder `translational-data-science-2024-2025-Group12` with the contents of this repository
4. Add your email and username to git config so that this will show in your future changes to the repository
	```
	git config --global user.name "YOUR_GITHUB_USERNAME"
	git config --global user.email "YOUR_GITHUB_EMAIL"
	```
	- `git config --list` should show your name and email

### Making changes to the repository / common git commands
This is a good reference: [Git commands and glossary](https://www.atlassian.com/git/glossary#commands). In most cases, you would run the following commands in sequence (though you might skip/repeat some of these) after you have made changes. 
- `git status` for information about current folder status (branch, unstaged changes)
- `git checkout BRANCH_NAME` to switch branches
- sync changes from remote
  - `git fetch` to "refresh"/get the latest status of the remote
  - `git pull` to update your folder with the latest changes made on the remote
- sync changes from local
  - `git add FILENAME` to "stage" a file (add changes to the next commit)
  - `git commit -m "COMMIT MESSAGE HERE"` package "staged changes" as a meaningful unit of updates to the branch, and provide a descriptive message
  - `git push origin` to "upload" your commits to the remote


## Submitting jobs
- on HPC, go to repo directory with `cd translational-data-science-2024-2025-Group12/` 
- check current branch and that scripts are up to date with `git fetch`, `git status`
  - `git checkout BRANCH` to change branch
  - `git pull` to get latest version of branch 
- always submit jobs from within the repo directory using `qsub SCRIPTNAME.sh`
- use `test_configs.sh` and `test_configs.R` as templates
  - `test_configs.sh`
    - edit `rscript_filepath` 
    - edit PBS job params: job name, resources, walltime
  - `test_configs.R`
    - leave code for reading `data_dir` and `output_dir` arguments unchanged
    - set working directory to `data_dir`
    - save outputs to `output_dir`
- check job status with `qstat`
- to add another job which waits for an existing jobs to complete, `qsub -W depend=afterok:PREV_JOB_ID NEXT_JOB_SCRIPT.sh`
  > for example, for dependent steps
  > ```
  >    Job ID           Class            Job Name        Status     Comment   
  > -------------- --------------- -------------------- -------- -------------
  > 616942         Short           QC                   Running  finishing tomorrow at 02:03
  > 617006         Short           denoise              Held     waiting on 616942 
  > 617008         Short           imputeNA             Held     waiting on 617006 
  > ```
- when jobs are complete, 
  - check outputs in output folder (`/rds/general/project/hda_24-25/live/TDS/Group12/Outputs`)
  - to upload outputs to github, 
    - make sure sensitive data is NOT uploaded
    - copy output file to repo with `cp OUTPUTFILE ~/translational-data-science-2024-2025-Group12/PATH`
    - add output to commit (`git add PATH/OUTPUTFILE`, `git commit -m "look at my output!"`) 
    - push commit (`git push origin BRANCH`)
  - optional: remove all log files (`.e`, `.o`) with `./scripts/utils/rcs_cluster_scripts/clear_logs`
