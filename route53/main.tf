/**
 * Route53 Configuration for my cloud
 * Author: Andrew Jarombek
 * Date: 11/19/2018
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
    key     = "global-aws-infrastructure/route53"
    region  = "us-east-1"
  }
}

locals {
  terraform_tag = "global-aws-infrastructure/route53"
}

#---------------------------------------
# Existing AWS Resources used by Route53
#---------------------------------------

data "aws_sns_topic" "alert-email" {
  name = "alert-email-topic"
}

#------------------------------
# New AWS Resources for Route53
#------------------------------

resource "aws_route53_zone" "jarombek-io-zone" {
  name = "jarombek.io."

  tags = {
    Name        = "jarombek-io-zone"
    Application = "jarombek-io"
    Environment = "all"
    Terraform   = local.terraform_tag
  }
}

resource "aws_route53_record" "jarombek-io-ns" {
  name    = "jarombek.io."
  type    = "NS"
  zone_id = aws_route53_zone.jarombek-io-zone.zone_id
  ttl     = 172800

  records = [
    aws_route53_zone.jarombek-io-zone.name_servers[0],
    aws_route53_zone.jarombek-io-zone.name_servers[1],
    aws_route53_zone.jarombek-io-zone.name_servers[2],
    aws_route53_zone.jarombek-io-zone.name_servers[3],
  ]
}

locals {
  # The sites whose health checks email me when they're down.
  health_checks = {
    jarombek-com        = { domain = "jarombek.com", application = "jarombek-com" }
    saints-xctf-com     = { domain = "saintsxctf.com", application = "saints-xctf-com" }
    saints-xctf-com-api = { domain = "api.saintsxctf.com", application = "saints-xctf-com" }
  }
}

resource "aws_route53_health_check" "health-check" {
  for_each = local.health_checks

  type              = "HTTPS"
  fqdn              = each.value.domain
  port              = 443
  resource_path     = "/"
  failure_threshold = 3
  request_interval  = 30

  tags = {
    Name        = "${each.key}-health-check"
    Application = each.value.application
    Environment = "production"
    Terraform   = local.terraform_tag
  }
}

resource "aws_cloudwatch_metric_alarm" "health-check-alarm" {
  for_each = local.health_checks

  alarm_name          = "${each.key}-health-check-alarm"
  comparison_operator = "LessThanOrEqualToThreshold"
  metric_name         = "HealthCheckStatus"
  namespace           = "AWS/Route53"
  evaluation_periods  = 2
  period              = 60
  statistic           = "Minimum"
  threshold           = 0
  alarm_description   = "Determine if ${each.value.domain} is down."

  alarm_actions             = [data.aws_sns_topic.alert-email.arn]
  ok_actions                = []
  insufficient_data_actions = []

  dimensions = {
    HealthCheckId = aws_route53_health_check.health-check[each.key].id
  }

  tags = {
    Name        = "${each.key}-health-check-alarm"
    Application = each.value.application
    Environment = "production"
    Terraform   = local.terraform_tag
  }
}

# The health checks and alarms had a resource each.  Delete these blocks once main has been applied.

moved {
  from = aws_route53_health_check.jarombek-com-health-check
  to   = aws_route53_health_check.health-check["jarombek-com"]
}

moved {
  from = aws_cloudwatch_metric_alarm.jarombek-com-health-check-alarm
  to   = aws_cloudwatch_metric_alarm.health-check-alarm["jarombek-com"]
}

moved {
  from = aws_route53_health_check.saints-xctf-com-health-check
  to   = aws_route53_health_check.health-check["saints-xctf-com"]
}

moved {
  from = aws_cloudwatch_metric_alarm.saints-xctf-com-health-check-alarm
  to   = aws_cloudwatch_metric_alarm.health-check-alarm["saints-xctf-com"]
}

moved {
  from = aws_route53_health_check.saints-xctf-com-api-health-check
  to   = aws_route53_health_check.health-check["saints-xctf-com-api"]
}

moved {
  from = aws_cloudwatch_metric_alarm.saints-xctf-com-api-health-check-alarm
  to   = aws_cloudwatch_metric_alarm.health-check-alarm["saints-xctf-com-api"]
}
