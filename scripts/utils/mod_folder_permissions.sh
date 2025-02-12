#!/bin/bash

echo "Updating permissions for Data/ and Outputs/"

chmod -R 777 $DATA_DIR
chmod -R 777 $OUTPUT_DIR