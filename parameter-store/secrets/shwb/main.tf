/**
 * Secret for an account with codename SHWB.
 * Author: Andrew Jarombek
 * Date: 9/2/2023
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
    key     = "global-aws-infrastructure/parameter-store/secrets/shwb"
    region  = "us-east-1"
  }
}

locals {
  terraform_tag = "global-aws-infrastructure/parameter-store/secrets/shwb"
}

resource "aws_ssm_parameter" "shwb" {
  name  = "/external/SHWB"
  type  = "SecureString"
  value = var.secret

  description = "SHWB secret"
  tier        = "Standard"
  key_id      = "alias/aws/ssm"
  overwrite   = false
  data_type   = "text"

  tags = {
    Name        = "external/SHWB"
    Application = "external"
    Environment = "external"
    Terraform   = local.terraform_tag
  }
}