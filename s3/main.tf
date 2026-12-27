/**
 * S3 Configuration for my cloud
 * Author: Andrew Jarombek
 * Date: 1/20/2019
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
    key     = "global-aws-infrastructure/s3"
    region  = "us-east-1"
  }
}

locals {
  terraform_tag = "global-aws-infrastructure/s3"

  s3_object_tags = {
    Name        = "global.jarombek.io"
    Application = "global-jarombek-io"
    Environment = "production"
    Terraform   = local.terraform_tag
  }

  # Content types by file extension.
  content_types = {
    css   = "text/css"
    eot   = "font/otf"
    json  = "application/json"
    otf   = "font/otf"
    sh    = "application/octet-stream"
    ttf   = "font/ttf"
    woff  = "font/woff"
    woff2 = "font/woff2"
  }

  # A unique identifier for the S3 origin.  This is needed for CloudFront.
  s3_origin_id = "globalJarombekIO"
}

#-----------------------
# Existing AWS Resources
#-----------------------

data "aws_acm_certificate" "jarombek-io-cert" {
  domain = "*.jarombek.io"
}

data "aws_route53_zone" "jarombek-io" {
  name = "jarombek.io."
}

#---------------------------------
# S3 Account Control Configuration
#---------------------------------

resource "aws_s3_account_public_access_block" "access" {
  block_public_acls       = true
  block_public_policy     = true
  restrict_public_buckets = true
  ignore_public_acls      = true
}

#------------------------
# S3 Bucket Configuration
#------------------------

resource "aws_s3_bucket" "global-jarombek-io" {
  bucket = "global.jarombek.io"

  tags = {
    Name        = "global.jarombek.io"
    Application = "global-jarombek-io"
    Environment = "production"
    Terraform   = local.terraform_tag
  }
}

resource "aws_s3_bucket_website_configuration" "global-jarombek-io" {
  bucket = aws_s3_bucket.global-jarombek-io.id

  index_document {
    suffix = "index.json"
  }

  error_document {
    key = "index.json"
  }
}

resource "aws_s3_bucket_cors_configuration" "global-jarombek-io" {
  bucket = aws_s3_bucket.global-jarombek-io.id

  cors_rule {
    allowed_methods = ["GET"]
    allowed_origins = ["*"]
    allowed_headers = ["*"]
  }
}

resource "aws_s3_bucket_policy" "global-jarombek-io" {
  bucket = aws_s3_bucket.global-jarombek-io.id
  policy = data.aws_iam_policy_document.global-jarombek-io.json
}

data "aws_iam_policy_document" "global-jarombek-io" {
  statement {
    sid = "CloudfrontOAI"

    principals {
      identifiers = [aws_cloudfront_origin_access_identity.origin-access-identity.iam_arn]
      type        = "AWS"
    }

    actions = ["s3:GetObject", "s3:ListBucket"]
    resources = [
      aws_s3_bucket.global-jarombek-io.arn,
      "${aws_s3_bucket.global-jarombek-io.arn}/*"
    ]
  }
}

resource "aws_s3_bucket_public_access_block" "global-jarombek-io" {
  bucket = aws_s3_bucket.global-jarombek-io.id

  block_public_acls       = true
  block_public_policy     = true
  restrict_public_buckets = true
  ignore_public_acls      = true
}

resource "aws_cloudfront_distribution" "global-jarombek-io-distribution" {
  origin {
    domain_name = aws_s3_bucket.global-jarombek-io.bucket_regional_domain_name
    origin_id   = local.s3_origin_id

    s3_origin_config {
      origin_access_identity = aws_cloudfront_origin_access_identity.origin-access-identity.cloudfront_access_identity_path
    }
  }

  # Whether the cloudfront distribution is enabled to accept uer requests
  enabled = true

  # Which HTTP version to use for requests
  http_version = "http2"

  # Whether the cloudfront distribution can use ipv6
  is_ipv6_enabled = true

  comment             = "global.jarombek.io CloudFront Distribution"
  default_root_object = "index.json"

  # Extra CNAMEs for this distribution
  aliases = ["global.jarombek.io"]

  # The pricing model for CloudFront
  price_class = "PriceClass_100"

  default_cache_behavior {
    # Which HTTP verbs CloudFront processes
    allowed_methods = ["HEAD", "GET", "OPTIONS"]

    # Which HTTP verbs CloudFront caches responses to requests
    cached_methods = ["HEAD", "GET", "OPTIONS"]

    forwarded_values {
      cookies {
        forward = "none"
      }
      headers      = ["Origin", "Access-Control-Request-Headers", "Access-Control-Request-Method"]
      query_string = false
    }

    target_origin_id = local.s3_origin_id

    # Which protocols to use which accessing items from CloudFront
    viewer_protocol_policy = "redirect-to-https"

    # Determines the amount of time an object exists in the CloudFront cache
    min_ttl     = 0
    default_ttl = 3600
    max_ttl     = 86400
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # The SSL certificate for CloudFront
  viewer_certificate {
    acm_certificate_arn = data.aws_acm_certificate.jarombek-io-cert.arn
    ssl_support_method  = "sni-only"
  }

  tags = {
    Name        = "global-jarombek-io-cloudfront"
    Application = "global-jarombek-io"
    Environment = "production"
    Terraform   = local.terraform_tag
  }
}

resource "aws_cloudfront_origin_access_identity" "origin-access-identity" {
  comment = "global.jarombek.io origin access identity"
}

resource "aws_route53_record" "global-jarombek-io-a" {
  name    = "global.jarombek.io."
  type    = "A"
  zone_id = data.aws_route53_zone.jarombek-io.zone_id

  # TTL for all alias records is 60 seconds
  alias {
    evaluate_target_health = false
    name                   = aws_cloudfront_distribution.global-jarombek-io-distribution.domain_name
    zone_id                = aws_cloudfront_distribution.global-jarombek-io-distribution.hosted_zone_id
  }
}

#-------------------
# S3 Bucket Contents
#-------------------

# Every file in global/ except its README, at its path under global/.
resource "aws_s3_object" "global" {
  for_each = setsubtract(fileset("global", "**"), ["README.md"])

  bucket       = aws_s3_bucket.global-jarombek-io.id
  key          = each.value
  source       = "global/${each.value}"
  etag         = filemd5("global/${each.value}")
  content_type = local.content_types[regex("[^.]+$", each.value)]

  # The Sylexiad fonts have never had tags.
  tags = startswith(each.value, "fonts/Sylexiad") ? null : local.s3_object_tags
}

#------------------------------------------------------------------------------------------
# Objects moved from a resource each to aws_s3_object.global, so that they aren't deleted
# and uploaded again.  Delete these blocks once main has been applied.
#------------------------------------------------------------------------------------------

moved {
  from = aws_s3_object.index-json
  to   = aws_s3_object.global["index.json"]
}

moved {
  from = aws_s3_object.aws-key-gen
  to   = aws_s3_object.global["aws-key-gen.sh"]
}

moved {
  from = aws_s3_object.fonts-css
  to   = aws_s3_object.global["fonts.css"]
}

moved {
  from = aws_s3_object.allura-regular-otf
  to   = aws_s3_object.global["fonts/Allura-Regular.otf"]
}

moved {
  from = aws_s3_object.dyslexie-bold-ttf
  to   = aws_s3_object.global["fonts/dyslexie-bold.ttf"]
}

moved {
  from = aws_s3_object.elegant-icons-eot
  to   = aws_s3_object.global["fonts/ElegantIcons.eot"]
}

moved {
  from = aws_s3_object.elegant-icons-ttf
  to   = aws_s3_object.global["fonts/ElegantIcons.ttf"]
}

moved {
  from = aws_s3_object.elegant-icons-woff
  to   = aws_s3_object.global["fonts/ElegantIcons.woff"]
}

moved {
  from = aws_s3_object.fantasque-sans-mono-bold-eot
  to   = aws_s3_object.global["fonts/FantasqueSansMono-Bold.eot"]
}

moved {
  from = aws_s3_object.fantasque-sans-mono-bold-otf
  to   = aws_s3_object.global["fonts/FantasqueSansMono-Bold.otf"]
}

moved {
  from = aws_s3_object.fantasque-sans-mono-bold-ttf
  to   = aws_s3_object.global["fonts/FantasqueSansMono-Bold.ttf"]
}

moved {
  from = aws_s3_object.fantasque-sans-mono-bold-woff
  to   = aws_s3_object.global["fonts/FantasqueSansMono-Bold.woff"]
}

moved {
  from = aws_s3_object.fantasque-sans-mono-bold-woff2
  to   = aws_s3_object.global["fonts/FantasqueSansMono-Bold.woff2"]
}

moved {
  from = aws_s3_object.longway-regular-otf
  to   = aws_s3_object.global["fonts/Longway-Regular.otf"]
}

moved {
  from = aws_s3_object.roboto-bold-ttf
  to   = aws_s3_object.global["fonts/Roboto-Bold.ttf"]
}

moved {
  from = aws_s3_object.roboto-regular-ttf
  to   = aws_s3_object.global["fonts/Roboto-Regular.ttf"]
}

moved {
  from = aws_s3_object.roboto-thin-ttf
  to   = aws_s3_object.global["fonts/Roboto-Thin.ttf"]
}

moved {
  from = aws_s3_object.robotoslab-bold-ttf
  to   = aws_s3_object.global["fonts/RobotoSlab-Bold.ttf"]
}

moved {
  from = aws_s3_object.robotoslab-light-ttf
  to   = aws_s3_object.global["fonts/RobotoSlab-Light.ttf"]
}

moved {
  from = aws_s3_object.robotoslab-regular-ttf
  to   = aws_s3_object.global["fonts/RobotoSlab-Regular.ttf"]
}

moved {
  from = aws_s3_object.robotoslab-thin-ttf
  to   = aws_s3_object.global["fonts/RobotoSlab-Thin.ttf"]
}

moved {
  from = aws_s3_object.sylexiad-sans-thin-otf
  to   = aws_s3_object.global["fonts/SylexiadSansThin.otf"]
}

moved {
  from = aws_s3_object.sylexiad-sans-thin-ttf
  to   = aws_s3_object.global["fonts/SylexiadSansThin.ttf"]
}

moved {
  from = aws_s3_object.sylexiad-sans-thin-bold-otf
  to   = aws_s3_object.global["fonts/SylexiadSansThin-Bold.otf"]
}

moved {
  from = aws_s3_object.sylexiad-sans-thin-bold-ttf
  to   = aws_s3_object.global["fonts/SylexiadSansThin-Bold.ttf"]
}
