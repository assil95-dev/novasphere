data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = [var.ami_name_pattern]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  instance_profile = "LabInstanceProfile"
}

module "web" {

  source = "git::https://github.com/assil95-dev/terraform-aws-novasphere-web.git?ref=v1.0.1"

  project               = var.project
  environment           = var.environment
  region                = var.region
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.public_subnets
  ami_id                = data.aws_ami.al2023.id
  instance_type         = var.instance_type
  instance_profile_name = local.instance_profile
  min_size              = var.min_size
  max_size              = var.max_size

  # le secret doit exister avant les instances
  depends_on = [aws_ssm_parameter.app_secret]
}
