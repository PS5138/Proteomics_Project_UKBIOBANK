#!/usr/bin/env bash

GROUP12_DIR="/rds/general/project/hda_24-25/live/TDS/Group12"
DATA_DIR="$GROUP12_DIR/Data"
OUTPUT_DIR="$GROUP12_DIR/Outputs"

UKB_DATA_DIR="/rds/general/project/hda_24-25/live/TDS/General/Data"
UKB_PATH="$UKB_DATA_DIR/ukb677583.csv"

echo "Configuring HPC paths with hpc_paths.sh"