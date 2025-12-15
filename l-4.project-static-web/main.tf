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
    random = {
      source  = "hashicorp/random"
      version = "3.6.2"
    }
  }
}

provider "aws" {
  region = var.region
}


resource "random_id" "rand_id" {
  byte_length = 8
}

#Step-1 Bucket Creation
resource "aws_s3_bucket" "myweb-bucket" {
  bucket = "myweb-bucket-${random_id.rand_id.hex}"
}

#Step-2 Bucket Public Access Block settings
resource "aws_s3_bucket_public_access_block" "myweb-bucket-pab" {
  bucket = aws_s3_bucket.myweb-bucket.id

  block_public_acls       = false
  ignore_public_acls      = false
  block_public_policy     = false
  restrict_public_buckets = false
}

#Step3 Bucket Policy settings
resource "aws_s3_bucket_policy" "myweb-bucket-policy" {
  bucket = aws_s3_bucket.myweb-bucket.id

  policy = jsonencode(
    {
      Version = "2012-10-17",
      Statement = [
        {
          Sid       = "PublicReadGetObject",
          Effect    = "Allow",
          Principal = "*",
          Action    = "s3:GetObject",
          Resource  = "${aws_s3_bucket.myweb-bucket.arn}/*"
        }
      ]
    }
  )
}

#Step4 Static Web Hosting
resource "aws_s3_bucket_website_configuration" "myweb-hosting" {
  bucket = aws_s3_bucket.myweb-bucket.id

  index_document {
    suffix = "index.html"
  }

}



#Step5 Adding files
resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.myweb-bucket.id
  source       = "./index.html"
  key          = "index.html"
  content_type = "text/html"
}

resource "aws_s3_object" "styles_css" {
  bucket       = aws_s3_bucket.myweb-bucket.id
  source       = "./style.css"
  key          = "style.css"
  content_type = "text/css"
}



#Step6 Print url
output "website-url" {
  value = aws_s3_bucket_website_configuration.myweb-hosting.website_endpoint
}
