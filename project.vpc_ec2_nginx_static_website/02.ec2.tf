# -----------------------------------------------------------------------------
# 1. SECURITY GROUP (FIREWALL RULES)
# -----------------------------------------------------------------------------
resource "aws_security_group" "nginx_sg" {
  name = var.ec2_security_group.name
  # Attaches the Security Group to your main VPC.
  vpc_id = aws_vpc.my_vpc.id

  # Inbound Rule 1: Allows HTTP traffic (port 80) from anywhere (0.0.0.0/0).
  ingress {
    protocol    = "tcp"
    from_port   = 80
    to_port     = 80
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Inbound Rule 2: Allows SSH access (port 22) from anywhere (0.0.0.0/0).
  # NOTE: In production, restrict this to trusted IP ranges only.
  ingress {
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound Rules (Egress): Allows ALL outbound traffic to ALL destinations.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # All protocols
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = var.ec2_security_group.tags
}

# -----------------------------------------------------------------------------
# 2. SSH KEY PAIR MANAGEMENT
# -----------------------------------------------------------------------------

# Generates a new RSA private key.
resource "tls_private_key" "new_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Registers the public key with AWS for instance authentication.
resource "aws_key_pair" "tf_key_pair" {
  key_name   = var.ec2_key_pair_name
  public_key = tls_private_key.new_key.public_key_openssh
}

# Saves the generated private key content to a local file for SSH provisioners.
resource "local_file" "tf_private_key" {
  content         = tls_private_key.new_key.private_key_pem
  filename        = "${var.ec2_key_pair_name}.pem"
  file_permission = "0400" # Sets file permissions for SSH readability.
}

# -----------------------------------------------------------------------------
# 3. DATA SOURCE: LATEST UBUNTU AMI
# Dynamically fetches the ID of the most recent Ubuntu 24.04 Server image.
# -----------------------------------------------------------------------------
data "aws_ami" "latest_ubuntu_2404" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["*ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# -----------------------------------------------------------------------------
# 4. NGINX EC2 INSTANCE DEPLOYMENT AND CONFIGURATION
# Creates the server using variables and dynamic subnet access.
# -----------------------------------------------------------------------------
resource "aws_instance" "nginxserver" {
  # Image and Instance Configuration
  ami           = data.aws_ami.latest_ubuntu_2404.id
  instance_type = var.ec2_instance.instance_type

  # Dynamic Subnet and AZ Placement
  # Subnet ID: Uses the Public Subnet corresponding to the first available AZ name.
  subnet_id = aws_subnet.public[data.aws_availability_zones.available.names[0]].id
  # AZ: Ensures the instance is physically placed in the same AZ as the selected subnet.
  availability_zone = data.aws_availability_zones.available.names[0]

  # Security and Authentication
  security_groups = [aws_security_group.nginx_sg.id]
  key_name        = aws_key_pair.tf_key_pair.key_name

  # Volume (EBS) Configuration (Root Block)
  root_block_device {
    delete_on_termination = var.ec2_volume.delete_on_termination
    volume_size           = var.ec2_volume.size
    volume_type           = var.ec2_volume.type
  }

  # Tags
  tags = var.ec2_instance.tags

  # CONNECTION BLOCK: SSH settings for Provisioners.
  connection {
    type        = "ssh"
    user        = "ubuntu"
    private_key = local_file.tf_private_key.content
    host        = self.public_ip
  }

  # PROVISIONERS: Run commands after instance creation.

  # Provisioner 1: Copies the local 'index.html' file.
  provisioner "file" {
    source      = "index.html"
    destination = "/tmp/index.html"
  }

  # Provisioner 2: Installs and configures Nginx and UFW firewall.
  provisioner "remote-exec" {
    inline = [
      "sudo apt update -y",
      "sudo apt install nginx -y",
      "sudo systemctl enable nginx",
      "sudo systemctl start nginx",
      "sudo mv /tmp/index.html /var/www/html/index.nginx-debian.html",
      "sudo ufw allow ssh",
      "sudo ufw allow 'Nginx Full'",
      "echo \"y\" | sudo ufw enable",
      "sudo systemctl reload nginx"
    ]
  }
}
