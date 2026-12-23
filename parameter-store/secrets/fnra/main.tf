/**
 * Secret for an account with codename FNRA.
 * Author: Andrew Jarombek
 * Date: 7/18/2025
 */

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
    key     = "global-aws-infrastructure/parameter-store/secrets/fnra"
    region  = "us-east-1"
  }
}

locals {
  terraform_tag = "global-aws-infrastructure/parameter-store/secrets/fnra"
}

resource "aws_ssm_parameter" "fnra" {
  name  = "/external/FNRA"
  type  = "SecureString"
  value = var.secret

  description = "FNRA secret"
  tier        = "Standard"
  key_id      = "alias/aws/ssm"
  overwrite   = false
  data_type   = "text"

  tags = {
    Name        = "external/FNRA"
    Application = "external"
    Environment = "external"
    Terraform   = local.terraform_tag
  }
}