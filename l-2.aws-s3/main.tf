terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = "6.14.1"
    }
    random = {
        source = "hashicorp/random"
        version = "3.7.2"
    }
  }
}

provider "aws" {
  region = var.region
}


resource "random_id" "rand_id" {
  byte_length = 8
}


resource "aws_s3_bucket" "demobucket" {
  bucket = "demo-bucket-${random_id.rand_id.hex}"
}


resource "aws_s3_object" "bucket_data" {
    bucket = aws_s3_bucket.demobucket.bucket
    source = "./index.html"
    key = "index.html"
}