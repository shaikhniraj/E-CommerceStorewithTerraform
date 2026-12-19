#----------------------VPC----------------------------
resource aws_vpc "ecommerce_vpc" {
  cidr_block = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
}

resource aws_subnet "public" {
  vpc_id                  = aws_vpc.ecommerce_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "us-east-1a"
}
resource aws_internet_gateway "ecommerce_igw" {
  vpc_id = aws_vpc.ecommerce_vpc.id
}

resource aws_route_table "public" {
  vpc_id = aws_vpc.ecommerce_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.ecommerce_igw.id
    }
    
}

resource aws_route_table_association "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource aws_security_group "ecommerce_sg" {
  name        = "ecommerce_sg"
  description = "Allow HTTP and SSH traffic"
  vpc_id      = aws_vpc.ecommerce_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    }
    ingress {
    from_port   = 3001
    to_port     = 3004
    protocol    = "tcp"
    self        = true
    }
    ingress { 
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [var.my_ip]  
    }
    egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    }
}

#------------------------ec2---------------------------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_instance" "ecommerce_instance" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.small"
  subnet_id     = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.ecommerce_sg.id]
  key_name = "shop-key"
  user_data = replace(templatefile("${path.module}/user_data.sh",{dockerhub_user = var.dockerhub_user}),"\r\n","\n")
  user_data_replace_on_change = true
  depends_on = [aws_route_table_association.public]
  tags = {
    Name = "EcommerceInstance"
  }
}


#------------------------------------------------------

