variable "aws_region" {
  type        = string
  description = "Region Value: "
  validation {
    condition     = var.aws_region == "ap-south-1" || var.aws_region == "ap-south-2"
    error_message = "Only ap-south-1 (Mumbai)  & ap-south-2 (Hyderabad) allowed."
  }
  default = "ap-south-2"
}

/* AWS VPC */
variable "vpc" {
  description = "VPC Configuration"
  type = object({
    tags = map(string)
  })
  default = {
    tags = {
      name = "my-vpc"
    }
  }
}

variable "vpc_internet_gateway" {
  description = "Internet Gateway (IGW) to allow traffic between the VPC and the public internet."
  type = object({
    tags = map(string)
  })
  default = {
    tags = {
      name = "my-internet-gateway"
    }
  }
}



/* AWS EC2 */
variable "ec2_security_group" {
  description = "EC2 Instance Volume"
  type = object({
    name = string
    tags = map(string)
  })
  default = {
    name = "my-security-group"
    tags = {
      name = "my-security-group"
    }
  }
}

variable "ec2_key_pair_name" {
  description = "EC2 Key Pair Name"
  type        = string
  default     = "my-key-pair-file"
}

variable "ec2_volume" {
  description = "EC2 Instance Volume"
  type = object({
    delete_on_termination = bool
    size                  = number
    type                  = string
  })
  default = {
    delete_on_termination = true
    size                  = 16
    type                  = "gp2"
  }
  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2"], var.ec2_volume.type)
    error_message = "The volume type must be one of 'gp3', 'gp2', 'io1', or 'io2'."
  }
  validation {
    condition     = var.ec2_volume.size >= 8 && var.ec2_volume.size <= 30
    error_message = "The volume size (disk size in GB) must be between 8 and 30, inclusive."
  }
}


variable "ec2_instance" {
  type = object({
    instance_type = string
    tags          = map(string)
  })
  default = {
    instance_type = "t3.micro"
    tags = {
      name = "my-instance"
    }
  }
  validation {
    condition     = contains(["t3.micro", "t3.small"], var.ec2_instance.instance_type)
    error_message = "The instance type must be one of 't3.micro', 't3.small'."
  }
}
