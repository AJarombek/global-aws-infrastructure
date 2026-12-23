/**
 * The VPC for all the saintsxctf.com infrastructure
 * Author: Andrew Jarombek
 * Date: 11/27/2018
 */

locals {
  terraform_tag        = "global-aws-infrastructure/apps/vpc"
  public_cidr          = "0.0.0.0/0"
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.5.0/24", "10.0.6.0/24"]
  private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24", "10.0.7.0/24", "10.0.8.0/24"]

  vpc_sg_rules = [
    {
      # Inbound traffic from the internet
      type        = "ingress"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = local.public_cidr
    },
    {
      # Inbound traffic from the internet
      type        = "ingress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = local.public_cidr
    },
    {
      # Inbound traffic for ping
      type        = "ingress"
      from_port   = -1
      to_port     = -1
      protocol    = "icmp"
      cidr_blocks = local.public_cidr
    },
    {
      # Outbound traffic for health checks
      type        = "egress"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = local.public_cidr
    },
    {
      # Outbound traffic for HTTP
      type        = "egress"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = local.public_cidr
    },
    {
      # Outbound traffic for HTTPS
      type        = "egress"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = local.public_cidr
    },
  ]

  public_subnet_azs = [
    "us-east-1b",
    "us-east-1d",
    "us-east-1a",
    "us-east-1b"
  ]

  private_subnet_azs = [
    "us-east-1e",
    "us-east-1c",
    "us-east-1a",
    "us-east-1b"
  ]

  saints_xctf_subnet_tags = {
    Application = "saints-xctf"
    Environment = "all"
    Terraform   = local.terraform_tag
  }

  kubernetes_subnet_tags = {
    Application = "all"
    Environment = "all"
    Terraform   = local.terraform_tag
  }

  application_subnet_tags = {
    Application = "all"
    Environment = "all"
    Terraform   = local.terraform_tag
  }

  public_subnet_tags = [
    local.saints_xctf_subnet_tags,
    local.saints_xctf_subnet_tags,
    local.kubernetes_subnet_tags,
    local.kubernetes_subnet_tags
  ]
  private_subnet_tags = [
    local.saints_xctf_subnet_tags,
    local.saints_xctf_subnet_tags,
    local.application_subnet_tags,
    local.application_subnet_tags
  ]
}

provider "aws" {
  region = "us-east-1"
}

terraform {
  required_version = "~> 1.17.3"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75.0"
    }
  }

  backend "s3" {
    bucket  = "andrew-jarombek-terraform-state"
    encrypt = true
    key     = "global-aws-infrastructure/apps/vpc"
    region  = "us-east-1"
  }
}

module "application-vpc" {
  source = "../modules/vpc"

  # Mandatory arguments
  name     = "application"
  tag_name = "application"

  # Optional arguments
  vpc_cidr             = "10.0.0.0/16"
  public_subnet_count  = 4
  private_subnet_count = 4
  enable_dns_support   = true
  enable_dns_hostnames = true
  enable_nat_gateway   = false

  public_subnet_names = [
    "saints-xctf-com-lisag-public-subnet",
    "saints-xctf-com-megank-public-subnet",
    "kubernetes-grandmas-blanket-public-subnet",
    "kubernetes-dotty-public-subnet"
  ]
  private_subnet_names = [
    "saints-xctf-com-cassiah-private-subnet",
    "saints-xctf-com-carolined-private-subnet",
    "application-lily-private-subnet",
    "application-teddy-private-subnet"
  ]

  public_subnet_azs    = local.public_subnet_azs
  private_subnet_azs   = local.private_subnet_azs
  public_subnet_cidrs  = local.public_subnet_cidrs
  private_subnet_cidrs = local.private_subnet_cidrs

  public_subnet_tags  = local.public_subnet_tags
  private_subnet_tags = local.private_subnet_tags

  public_subnet_map_public_ip_on_launch = true

  enable_security_groups = true
  sg_rules               = local.vpc_sg_rules
}

#-----------------------------------------------------------------------------------------
# Security group rules moved from list indexes to keys.  The old rules at index 2 (Jenkins)
# and 3 (SSH) aren't moved, so they are the only rules destroyed.
#-----------------------------------------------------------------------------------------

moved {
  from = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule[0]
  to   = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule["ingress-tcp-80-80-0.0.0.0/0"]
}

moved {
  from = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule[1]
  to   = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule["ingress-tcp-443-443-0.0.0.0/0"]
}

moved {
  from = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule[4]
  to   = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule["ingress-icmp--1--1-0.0.0.0/0"]
}

moved {
  from = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule[5]
  to   = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule["egress--1-0-0-0.0.0.0/0"]
}

moved {
  from = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule[6]
  to   = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule["egress-tcp-80-80-0.0.0.0/0"]
}

moved {
  from = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule[7]
  to   = module.application-vpc.module.vpc-security.aws_security_group_rule.security-rule["egress-tcp-443-443-0.0.0.0/0"]
}
