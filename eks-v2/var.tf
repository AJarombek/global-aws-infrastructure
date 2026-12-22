/**
 * Variables for the EKS cluster
 * Author: Andrew Jarombek
 * Date: 12/22/2026
 */

variable "cluster_endpoint_public_access_cidrs" {
  description = "IPv4 CIDR blocks that can reach the cluster's public API endpoint, such as [\"203.0.113.10/32\"]"
  type        = list(string)
  nullable    = false

  # An empty list would make EKS fall back to 0.0.0.0/0
  validation {
    condition     = length(var.cluster_endpoint_public_access_cidrs) > 0
    error_message = "At least one CIDR block is required."
  }

  validation {
    condition = alltrue([
      for cidr in var.cluster_endpoint_public_access_cidrs :
      can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 16, false)
    ])
    error_message = "Each entry must be an IPv4 CIDR block of /16 or narrower, so the endpoint isn't open to the internet."
  }
}
