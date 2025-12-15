# -----------------------------------------------------------------------------
# 1. CORE VPC AND PUBLIC NETWORKING COMPONENTS
# -----------------------------------------------------------------------------

# Create the main Virtual Private Cloud (VPC) with a /16 CIDR block.
resource "aws_vpc" "my_vpc" {
  cidr_block = "10.0.0.0/16"
  tags       = var.vpc.tags
}

# Internet Gateway (IGW) to allow traffic between the VPC and the public internet.
resource "aws_internet_gateway" "my_ig" {
  vpc_id = aws_vpc.my_vpc.id
  tags   = var.vpc_internet_gateway.tags
}

# Route Table for all Public Subnets. Routes default traffic (0.0.0.0/0) to the IGW.
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.my_vpc.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.my_ig.id
  }

  tags = {
    Name = "Public-Route-Table"
  }
}

# -----------------------------------------------------------------------------
# 2. DYNAMIC CIDR AND SUBNET LOGIC (LOCALS)
# -----------------------------------------------------------------------------

locals {
  # List of all available AZ names fetched from the data source
  az_names = data.aws_availability_zones.available.names

  # Total number of AZs discovered
  num_azs = length(local.az_names)

  # Total number of subnets needed: 2 (Public/Private) * Number of AZs
  num_subnets = local.num_azs * 2

  # Generates sequential /24 CIDR blocks from the VPC's /16 (e.g., 10.0.0.0/24, 10.0.1.0/24, etc.)
  all_cidrs = [for i in range(local.num_subnets) :
    cidrsubnet(aws_vpc.my_vpc.cidr_block, 8, i)
  ]

  # Splits the CIDRs into two lists: 
  # 1. The first half is for Public Subnets (e.g., [0, 1, 2] indices)
  public_cidrs_list = slice(local.all_cidrs, 0, local.num_azs)
  # 2. The second half is for Private Subnets (e.g., [3, 4, 5] indices)
  private_cidrs_list = slice(local.all_cidrs, local.num_azs, local.num_subnets)


  # Final map used for resource creation: AZ Name -> {public_cidr, private_cidr}
  az_subnet_map = {
    for index, az_name in local.az_names :
    az_name => {
      public_cidr  = local.public_cidrs_list[index],
      private_cidr = local.private_cidrs_list[index]
    }
  }
}

# -----------------------------------------------------------------------------
# 3. DYNAMIC SUBNET CREATION
# -----------------------------------------------------------------------------

# Create ALL Public Subnets (one per AZ)
resource "aws_subnet" "public" {
  for_each          = local.az_subnet_map
  vpc_id            = aws_vpc.my_vpc.id
  availability_zone = each.key               # Assigns the AZ name
  cidr_block        = each.value.public_cidr # Assigns the unique Public CIDR

  # Enables auto-assignment of public IP for instances launched here (essential for public)
  map_public_ip_on_launch = true

  tags = {
    Name = "Public-Subnet-${each.key}"
  }
}

# Create ALL Private Subnets (one per AZ)
resource "aws_subnet" "private" {
  for_each          = local.az_subnet_map
  vpc_id            = aws_vpc.my_vpc.id
  availability_zone = each.key                # Assigns the AZ name
  cidr_block        = each.value.private_cidr # Assigns the unique Private CIDR

  tags = {
    Name = "Private-Subnet-${each.key}"
  }
}

# Associate ALL Public Subnets with the Public Route Table (linking them to the IGW)
resource "aws_route_table_association" "public_sub_assoc" {
  for_each = aws_subnet.public

  route_table_id = aws_route_table.public_rt.id
  subnet_id      = each.value.id
}

# -----------------------------------------------------------------------------
# 4. DYNAMIC NAT GATEWAY AND PRIVATE ROUTING
# -----------------------------------------------------------------------------

# 1. Elastic IP Address (EIP) - Creates one EIP for each NAT Gateway (MANDATORY for Public NAT)
resource "aws_eip" "nat" {
  for_each = local.az_subnet_map
  # EIP is automatically allocated for VPC scope
  tags = {
    Name = "NAT-EIP-${each.key}"
  }
}

# 2. NAT Gateway Creation - Creates one NAT Gateway in each AZ's Public Subnet for redundancy
resource "aws_nat_gateway" "nat" {
  for_each = local.az_subnet_map

  # NAT Gateway must be in a Public Subnet
  subnet_id = aws_subnet.public[each.key].id

  # Associates the EIP for a stable public IP
  allocation_id = aws_eip.nat[each.key].id

  tags = {
    Name = "NAT-Gateway-${each.key}"
  }
}

# 3. Private Route Table - Creates one Private Route Table for each AZ
resource "aws_route_table" "private_rt" {
  for_each = local.az_subnet_map
  vpc_id   = aws_vpc.my_vpc.id

  # Routes default internet traffic (0.0.0.0/0) to the NAT Gateway in the same AZ
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_nat_gateway.nat[each.key].id
  }

  tags = {
    Name = "Private-Route-Table-${each.key}"
  }
}

# 4. Route Table Association - Links the Private Subnets to their respective Private Route Tables
resource "aws_route_table_association" "private_sub_assoc" {
  for_each = local.az_subnet_map

  # Associates the Private Subnet ID
  subnet_id = aws_subnet.private[each.key].id

  # Associates the Private Route Table ID
  route_table_id = aws_route_table.private_rt[each.key].id
}
