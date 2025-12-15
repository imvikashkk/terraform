variable "region" { 
  type = string
  description = "Region Value"
  default = "ap-south-2"
}

terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = "6.14.1"
    }
  }
    backend "s3" {
    bucket = "demo-bucket-9419a72476f569ef"
    key    = "backend.tfstate"
    region = var.region
  }
}

provider "aws" {
  region = var.region
}

resource "aws_instance" "myserver" {
  ami = "ami-0bd4cda58efa33d23"
  instance_type = "t3.micro"
  availability_zone = "ap-south-2b"
  tags = {
    Name:"SampleServer"
  }
}