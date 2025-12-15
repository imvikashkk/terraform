
/* AWS Region Configuration */

aws_region = "ap-south-2" #options ap-south-1 and ap-south-2


/* VPC and Networking Configuratio */

vpc = {
  tags = {
    name = "prod-web-vpc" 
    Owner = "InfraTeam"
  }
}

vpc_internet_gateway = {
  tags = {
    name = "prod-vpc-igw"
  }
}

/* EC2 Instance and Security Configuration */

ec2_instance = {
  instance_type = "t3.micro"  # Options: t3.micro, t3.small
  tags = {
    name = "nginx-prod-server"
    Environment = "Production"
  }
}

# EC2 Volume (EBS) Configuration
ec2_volume = {
  delete_on_termination = true
  size                  = 16  # Must be between 8 and 30 GB
  type                  = "gp3" # Options: gp3, gp2, io1, io2
}

# Security Group Configuration
ec2_security_group = {
  name = "nginx-public-sg"
  tags = {
    name = "nginx-public-sg"
  }
}

# SSH Key Pair Name
ec2_key_pair_name = "my-prod-ssh-key"