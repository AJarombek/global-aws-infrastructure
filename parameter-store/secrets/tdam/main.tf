/**
 * Secret for an account with codename TDAM.
 * Author: Andrew Jarombek
 * Date: 12/29/2021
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
    key     = "global-aws-infrastructure/parameter-store/secrets/tdam"
    region  = "us-east-1"
  }
}

locals {
  terraform_tag = "global-aws-infrastructure/parameter-store/secrets/tdam"
}

resource "aws_ssm_parameter" "tdam" {
  name  = "/external/TDAM"
  type  = "SecureString"
  value = var.secret

  description = "TDAM secret"
  tier        = "Standard"
  key_id      = "alias/aws/ssm"
  overwrite   = false
  data_type   = "text"

  tags = {
    Name        = "external/TDAM"
    Application = "external"
    Environment = "external"
    Terraform   = local.terraform_tag
  }
}