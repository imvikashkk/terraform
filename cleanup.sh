#!/bin/bash

terraform destroy ;
rm -rf .terraform/ .terraform.lock.hcl terraform.tfstate* ; 
echo "Local cleanup complete." ;