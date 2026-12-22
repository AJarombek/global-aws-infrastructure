/**
 * IAM roles for this repository's GitHub Actions workflows: one to run the infrastructure tests, and one to deploy
 * Terraform with the Deploy Infrastructure workflow.
 * Author: Andrew Jarombek
 * Date: 12/22/2026
 */

provider "aws" {
  region = "us-east-1"
}

terraform {
  required_version = "~> 1.14.5"

  required_providers {
    aws = "~> 6.75.0"
  }

  backend "s3" {
    bucket  = "andrew-jarombek-terraform-state"
    encrypt = true
    key     = "global-aws-infrastructure/iam-github"
    region  = "us-east-1"
  }
}

data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id

  tags = {
    Name        = "global-aws-infrastructure-github-tests"
    Application = "all"
    Environment = "all"
    Terraform   = "global-aws-infrastructure/iam-github"
  }

  # S3 buckets whose configuration is tested.
  buckets = [
    "andrew-jarombek-file-vault",
    "andrew-jarombek-terraform-state",
    "aws-config-jarombek",
    "global.jarombek.io"
  ]

  # Secrets whose names and descriptions are tested.
  secrets = [
    "aws-access-secrets",
    "dockerhub-secret",
    "github-access-token",
    "github-secret",
    "google-account-secret",
    "saints-xctf-andy-password"
  ]
}

# Created manually in the AWS console.
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

# Assumed by the AWS Tests and Kubernetes Tests workflows.  Only runs on the main branch can assume it.
resource "aws_iam_role" "github_tests" {
  name = "global-aws-infrastructure-github-tests"
  tags = local.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Federated = data.aws_iam_openid_connect_provider.github.arn }
        Action    = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:AJarombek/global-aws-infrastructure:ref:refs/heads/main"
          }
        }
      }
    ]
  })
}

# Read access to the configuration that the tests check.  The role can't read secret values, decrypt parameters or
# download S3 objects.  Tests that are skipped because their infrastructure is disabled need more permissions here
# before they're enabled again.
resource "aws_iam_role_policy" "github_tests" {
  name = "global-aws-infrastructure-github-tests"
  role = aws_iam_role.github_tests.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # These actions list or describe resources across the account, and most of them can't be limited to a resource.
      {
        Sid    = "ReadAccountConfiguration"
        Effect = "Allow"
        Action = [
          "cloudfront:ListDistributions",
          "cloudwatch:DescribeAlarms",
          "ec2:DescribeDhcpOptions",
          "ec2:DescribeInternetGateways",
          "ec2:DescribeNetworkAcls",
          "ec2:DescribeRouteTables",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSubnets",
          "ec2:DescribeVpcs",
          "kms:ListAliases",
          "lambda:ListLayers",
          "logs:DescribeLogGroups",
          "route53:ListHealthChecks",
          "route53:ListHostedZonesByName",
          "s3:GetAccountPublicAccessBlock",
          "sns:GetSMSAttributes",
          "sns:ListSubscriptions",
          "sns:ListTopics"
        ]
        Resource = "*"
      },
      {
        Sid    = "ReadBucketConfiguration"
        Effect = "Allow"
        Action = [
          "s3:GetBucketPolicy",
          "s3:GetBucketPublicAccessBlock",
          "s3:GetBucketTagging",
          "s3:ListBucket"
        ]
        Resource = [for bucket in local.buckets : "arn:aws:s3:::${bucket}"]
      },
      # Secrets Manager adds a hyphen and six random characters to the end of a secret's ARN.
      {
        Sid      = "ReadSecretMetadata"
        Effect   = "Allow"
        Action   = "secretsmanager:DescribeSecret"
        Resource = [for secret in local.secrets : "arn:aws:secretsmanager:us-east-1:${local.account_id}:secret:${secret}-??????"]
      },
      # Without kms:Decrypt, the values of these SecureString parameters are only returned encrypted.
      {
        Sid      = "ReadEncryptedParameters"
        Effect   = "Allow"
        Action   = "ssm:GetParameter"
        Resource = "arn:aws:ssm:us-east-1:${local.account_id}:parameter/external/*"
      },
      {
        Sid      = "ReadKeyMetadata"
        Effect   = "Allow"
        Action   = "kms:DescribeKey"
        Resource = "arn:aws:kms:us-east-1:${local.account_id}:key/*"
      },
      {
        Sid    = "ReadTopics"
        Effect = "Allow"
        Action = ["sns:GetTopicAttributes", "sns:ListSubscriptionsByTopic"]
        Resource = [
          "arn:aws:sns:us-east-1:${local.account_id}:alert-email-topic",
          "arn:aws:sns:us-east-1:${local.account_id}:alert-sms-topic"
        ]
      },
      {
        Sid      = "ReadDailyCostFunction"
        Effect   = "Allow"
        Action   = "lambda:GetFunction"
        Resource = "arn:aws:lambda:us-east-1:${local.account_id}:function:AWSDailyCost"
      },
      {
        Sid      = "ReadDailyCostRule"
        Effect   = "Allow"
        Action   = "events:DescribeRule"
        Resource = "arn:aws:events:us-east-1:${local.account_id}:rule/daily-cost-lambda-rule"
      },
      {
        Sid      = "ReadDnsRecords"
        Effect   = "Allow"
        Action   = "route53:ListResourceRecordSets"
        Resource = "arn:aws:route53:::hostedzone/*"
      },
      {
        Sid      = "ReadBudgets"
        Effect   = "Allow"
        Action   = "budgets:ViewBudget"
        Resource = "arn:aws:budgets::${local.account_id}:budget/*"
      },
      # The Kubernetes Tests workflow creates its kubeconfig file with `aws eks update-kubeconfig`.
      {
        Sid      = "ReadEksCluster"
        Effect   = "Allow"
        Action   = "eks:DescribeCluster"
        Resource = "arn:aws:eks:us-east-1:${local.account_id}:cluster/andrew-jarombek-eks-v2"
      }
    ]
  })
}

# Assumed by the Deploy Infrastructure workflow.  Only runs on the main branch can assume it.  It can manage what the
# workflow's directories create (apps: the VPC; lambda-layers: Lambda layer versions) and read everything else, so
# Terraform can refresh.  To deploy another directory, add it to the workflow and its permissions here.
resource "aws_iam_role" "github_deploy" {
  name = "global-aws-infrastructure-github-deploy"
  tags = merge(local.tags, { Name = "global-aws-infrastructure-github-deploy" })

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = data.aws_iam_openid_connect_provider.github.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:AJarombek/global-aws-infrastructure:ref:refs/heads/main"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "github_deploy_view_only" {
  role       = aws_iam_role.github_deploy.name
  policy_arn = "arn:aws:iam::aws:policy/job-function/ViewOnlyAccess"
}

resource "aws_iam_role_policy" "github_deploy" {
  name = "global-aws-infrastructure-github-deploy"
  role = aws_iam_role.github_deploy.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "TerraformState"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = "arn:aws:s3:::andrew-jarombek-terraform-state/global-aws-infrastructure/*"
      },
      {
        Sid      = "TerraformStateList"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = "arn:aws:s3:::andrew-jarombek-terraform-state"
      },
      {
        Sid      = "Vpc"
        Effect   = "Allow"
        Action   = "ec2:*"
        Resource = "*"
        Condition = {
          StringEquals = { "aws:RequestedRegion" = "us-east-1" }
        }
      },
      {
        Sid    = "LambdaLayers"
        Effect = "Allow"
        Action = [
          "lambda:DeleteLayerVersion",
          "lambda:GetLayerVersion",
          "lambda:ListLayerVersions",
          "lambda:ListLayers",
          "lambda:PublishLayerVersion"
        ]
        Resource = "*"
      }
    ]
  })
}

output "github_deploy_role_arn" {
  value = aws_iam_role.github_deploy.arn
}

output "github_tests_role_arn" {
  value = aws_iam_role.github_tests.arn
}
