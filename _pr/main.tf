terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.14.1"
    }
  }
}


locals {
  map = {
    one   = 1
    two   = 2
    three = 3
  }
  double = { for key, val in local.map : key => value * 2 }
}

output "output" {
  value = local.double
}
