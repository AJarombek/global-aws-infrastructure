### Overview

> ⚠️ Currently disabled due to AWS Config pricing.  No AWS Config rules are enabled, and the `aws-config-jarombek` S3
> bucket has been deleted, although `main.tf` still defines it.

AWS Config infrastructure, for auditing my AWS account.

### Files

| Filename      | Description                                          |
|---------------|------------------------------------------------------|
| `main.tf`     | Main Terraform script for AWS Config infrastructure. |
| `queries.sql` | SQL queries to use within AWS Config.                |
