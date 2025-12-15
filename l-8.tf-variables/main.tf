terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.14.1"
    }
  }
}

provider "aws" {
  region = "ap-south-2"
}

resource "aws_instance" "myserver" {
  ami               = "ami-0bd4cda58efa33d23"
  instance_type     = "t3.micro"
  availability_zone = "ap-south-2b"

  root_block_device {
    volume_size = 30
    volume_type = "gp2"
  }

  tags = {
    Name : "SampleServer"
  }
}
