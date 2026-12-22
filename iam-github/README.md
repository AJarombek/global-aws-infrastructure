### Overview

The IAM roles that this repository's GitHub Actions workflows assume with OpenID Connect (OIDC), instead of using
access keys saved in GitHub:

* `global-aws-infrastructure-github-tests`: read-only, for the `AWS Tests` and `Kubernetes Tests` workflows.
* `global-aws-infrastructure-github-deploy`: for the `Deploy Infrastructure` workflow.  It can manage what that
  workflow's directories create (`apps`: the VPC; `lambda-layers`: Lambda layer versions), plus read everything else so
  Terraform can refresh.  To deploy another directory, add it to the workflow's `directory` options and its permissions
  to `main.tf`.

* Only workflow runs on the `main` branch can assume the role, so the test jobs are skipped for pull requests and other
  branches.
* The role only has the read permissions that the enabled tests need.  When a test calls a new AWS API or a skipped test
  is enabled again, add its permissions to `main.tf`.
* The GitHub OIDC provider was created manually in the AWS console, so this module reads it with a data source.
* The EKS cluster is currently disabled.  If it's created again, the role also needs an access entry (or an `aws-auth`
  mapping) that lets it read objects in the cluster, or the `Kubernetes Tests` workflow will be unauthorized.

### Commands

```bash
# Create the infrastructure.
terraform init
terraform validate
terraform plan -detailed-exitcode -out=terraform-prod.tfplan
terraform apply -auto-approve terraform-prod.tfplan

# Destroy the infrastructure.
terraform plan -destroy
terraform destroy -auto-approve
```

### Files

| Filename  | Description                                                              |
|-----------|--------------------------------------------------------------------------|
| `main.tf` | Main Terraform script for the IAM role used by the GitHub Actions tests. |
