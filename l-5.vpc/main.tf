/* Steps */ /* Public and Private Subnet */
# A VPC with a CIDR block of 10.0.0.0/16.
# One public subnet with a CIDR block of 10.0.1.0/24.
# One private subnet with a CIDR block of 10.0.2.0/24.
# One Internet Gateway.
# One public route table with a route to the Internet Gateway, and the correct association between the public subnet and the public route table.


terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
      version = "6.14.1"
    }
  }
}

provider "aws" {
  region = "ap-south-2"
}

# Create VPC
resource "aws_vpc" "my_vpc" {
    cidr_block = "10.0.0.0/16"
    instance_tenancy = "default"
    tags = {
      Name = "user-me-vpc"
    }
}

# Private Subnet
resource "aws_subnet" "private_subnet" {
    vpc_id = aws_vpc.my_vpc.id
    availability_zone = "ap-south-2b"
    cidr_block = "10.0.1.0/24"
    tags = {
      Name = "private-subnet"
    }
}

# Private Subnet
resource "aws_subnet" "public_subnet" {
    vpc_id = aws_vpc.my_vpc.id
    availability_zone = "ap-south-2b"
    map_public_ip_on_launch = true  #  map_public_ip_on_launch = true  => any new virtual machine (VM) or instance launched in that specific subnet will be automatically assigned a public IP address.
    cidr_block = "10.0.2.0/24"
    tags = {
      Name = "public-subnet"
    }
}


# Internet Gateway for Public Subnet
resource "aws_internet_gateway" "my_ig" {
  vpc_id = aws_vpc.my_vpc.id
  tags = {
    Name = "my-internet-gateway"
  }
}


# Route Table
resource "aws_route_table" "my_rt" {
  vpc_id = aws_vpc.my_vpc.id
  route  {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.my_ig.id
  }

  tags = {
    Name = "my-route-table"
  }
}

resource "aws_route_table_association" "public-sub" {
    route_table_id = aws_route_table.my_rt.id
    subnet_id = aws_subnet.public_subnet.id
}