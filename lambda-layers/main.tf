/**
 * Infrastructure for AWS Lambda layers shared amongst applications.
 * Author: Andrew Jarombek
 * Date: 1/29/2021
 */

provider "aws" {
  region = "us-east-1"
}

terraform {
  required_version = "~> 1.14.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.0.0"
    }
    null = {
      source  = "hashicorp/null"
      version = ">= 3.0.0"
    }
  }

  backend "s3" {
    bucket  = "andrew-jarombek-terraform-state"
    encrypt = true
    key     = "global-aws-infrastructure/lambda-layers"
    region  = "us-east-1"
  }
}

locals {
  terraform_tag = "global-aws-infrastructure/lambda-layers"
}

data "archive_file" "upload-picture-layer-zip" {
  source_dir  = "upload-picture-layer"
  output_path = "upload-picture-layer.zip"
  type        = "zip"
}

resource "null_resource" "aws-lambda-emails-layer-zip" {
  # Build the layer again when its source code or dependencies change.
  triggers = {
    source_hash = sha256(join("", [
      for file in fileset("aws-lambda-emails-layer", "{aws-lambda-emails,nodejs}/*") :
      filesha256("aws-lambda-emails-layer/${file}")
    ]))
  }

  provisioner "local-exec" {
    command = "cd aws-lambda-emails-layer/nodejs && npm ci --install-links --omit=dev --ignore-scripts && cd .. && rm -f ../aws-lambda-emails-layer.zip && zip -r9 ../aws-lambda-emails-layer.zip nodejs"
  }
}

resource "aws_lambda_layer_version" "upload-picture-layer" {
  layer_name          = "upload-picture-layer"
  filename            = data.archive_file.upload-picture-layer-zip.output_path
  source_code_hash    = data.archive_file.upload-picture-layer-zip.output_base64sha256
  compatible_runtimes = ["nodejs24.x"]
}

resource "aws_lambda_layer_version" "aws-lambda-emails-layer" {
  layer_name          = "aws-lambda-emails-layer"
  filename            = "aws-lambda-emails-layer.zip"
  compatible_runtimes = ["nodejs24.x"]

  depends_on = [null_resource.aws-lambda-emails-layer-zip]

  lifecycle {
    replace_triggered_by = [null_resource.aws-lambda-emails-layer-zip]
  }
}