/**
 * Module for creating a Security Group
 * Author: Andrew Jarombek
 * Date: 2/11/2019
 */

locals {
  count = var.enabled ? 1 : 0

  # Rules are keyed by what they allow rather than their position in the list, so adding or removing one rule
  # doesn't destroy and recreate the rules after it.
  sg_rules = {
    for rule in var.sg_rules :
    join("-", [
      lookup(rule, "type", "ingress"),
      lookup(rule, "protocol", "-1"),
      lookup(rule, "from_port", 0),
      lookup(rule, "to_port", 0),
      lookup(rule, "cidr_blocks", "")
    ]) => rule
  }
}

resource "aws_security_group" "security" {
  count = local.count

  name        = var.name
  description = var.description
  vpc_id      = var.vpc_id

  tags = var.tags
}

resource "aws_security_group_rule" "security-rule" {
  for_each = local.sg_rules

  security_group_id = local.count == 1 ? aws_security_group.security[0].id : null
  type              = lookup(each.value, "type", "ingress")

  from_port = lookup(each.value, "from_port", 0)
  to_port   = lookup(each.value, "to_port", 0)
  protocol  = lookup(each.value, "protocol", "-1")

  cidr_blocks = [lookup(each.value, "cidr_blocks", "")]
}