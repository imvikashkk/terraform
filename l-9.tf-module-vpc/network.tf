provider "aws" {
  region = "ap-south-2"
}

data "aws_availability_zones" "azs" {
  state = "available"
}

variable "vpc_cidr" {
  description = "Base VPC CIDR"
  default     = "10.0.0.0/16"
}

locals {
  num_azs = length(data.aws_availability_zones.azs.names)

  # Create a list of CIDR Blocks for Public Subnets
  # (e.g., 10.0.100.0/24, 10.0.101.0/24, 10.0.102.0/24...) 
  public_subnet_cidrs = [for i in range(local.num_azs) : cidrsubnet(
    var.vpc_cidr, # VPC CIDR
    8,            # Split the CIDR Block into /24s (16 + 8 = 24)
    i + 100       # Starting the Subnet number from 100 (i = 0, 1, 2...)
  )]

  # Create a list of CIDR Blocks for Private Subnets
  # (e.g., 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24...)
  private_subnet_cidrs = [for i in range(local.num_azs) : cidrsubnet(
    var.vpc_cidr, # VPC CIDR
    8,            # Split the CIDR Block into /24s
    i + 1         # Starting the Subnet number from 1 (i = 0, 1, 2...)
  )]
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.4.0"

  name = "my-vpc"
  cidr = var.vpc_cidr

  azs             = data.aws_availability_zones.azs.names
  private_subnets = local.private_subnet_cidrs
  public_subnets  = local.public_subnet_cidrs

  enable_nat_gateway = true

  tags = {
    Terraform    = "true"
    Environment  = "dev"
    Subnet_Count = local.num_azs
  }
}

## Key Pair Resources
resource "tls_private_key" "deployer_rsa" {
  algorithm = "RSA"
  rsa_bits  = 4096 # Good security practice
}
module "ec2_key_pair" {
  source     = "terraform-aws-modules/key-pair/aws"
  key_name   = "my-deployer-key"
  public_key = trimspace(tls_private_key.deployer_rsa.public_key_openssh)
}
resource "local_file" "private_key" {
  content         = tls_private_key.deployer_rsa.private_key_pem
  filename        = "my-deployer-key.pem"
  file_permission = "0600"
}

## EC2 Instance

module "ec2_instance" {
  source = "terraform-aws-modules/ec2-instance/aws"

  name = "single-instance"

  instance_type = "t3.micro"
  key_name      = module.ec2_key_pair.key_pair_name
  monitoring    = true
  subnet_id     = module.vpc.public_subnets[0]

  tags = {
    Terraform   = "true"
    Environment = "dev"
  }
}
