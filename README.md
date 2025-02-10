# TDS 2024-2025 Group 12
Project 2 (Endotypes)

- [TDS 2024-2025 Group 12](#tds-2024-2025-group-12)
  - [Version control with `git`](#version-control-with-git)
    - [Setting up the git repository on the HPC](#setting-up-the-git-repository-on-the-hpc)
    - [Making changes to the repository / common git commands](#making-changes-to-the-repository--common-git-commands)
  - [Dependency management with `conda`](#dependency-management-with-conda)
    - [Setting up a new conda environment](#setting-up-a-new-conda-environment)
    - [Activating conda environment `tdsgrp12`](#activating-conda-environment-tdsgrp12)
    - [Installing new packages](#installing-new-packages)
    - [Updating environment with new configuration](#updating-environment-with-new-configuration)
  - [Submitting jobs](#submitting-jobs)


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


## Dependency management with `conda`
The dependencies for this project are stored in the conda environment configuration file [`tdsgrp12_env.yml`](./config/tdsgrp12_env.yml). This enables the creation of a consistent set of packages/libraries and avoid conflicts between versions. 
You can read more about managing conda environments [here](https://docs.conda.io/projects/conda/en/latest/user-guide/tasks/manage-environments.html#).

### Setting up a new conda environment
To create a new conda environment `tdsgrp12` with R v4.4.2, 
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
