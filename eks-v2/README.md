### Overview

> ⚠️ Currently disabled due to cost-cutting, use ECS instead.

V2 Terraform infrastructure for building an EKS cluster.

### Commands

**Build the Infrastructure**

The cluster's public API endpoint only accepts traffic from the CIDR blocks in `cluster_endpoint_public_access_cidrs`, 
which has no default.  Include the public IP address of the machine running Terraform and `kubectl`, since both connect 
to this endpoint.  This repository is public, so set the variable in your shell instead of committing it.

```bash
# Allow your current IP address to reach the cluster's public endpoint.
export TF_VAR_cluster_endpoint_public_access_cidrs="[\"$(curl -s https://checkip.amazonaws.com)/32\"]"

# Create the infrastructure.
terraform init
terraform validate
terraform plan -detailed-exitcode -out=terraform-prod.tfplan
terraform apply -auto-approve terraform-prod.tfplan

# Destroy the infrastructure.
terraform plan -destroy
terraform destroy -auto-approve
```

**Create KubeConfig Locally**

```bash
# Creates KubeConfig in ~/.kube/config
aws eks update-kubeconfig --region us-east-1 --name andrew-jarombek-eks-v2
```

If `kubectl` times out, your public IP address probably changed.  Export the variable again, then update only the 
cluster, since planning the Kubernetes resources also needs the endpoint.

```bash
terraform apply -target=module.eks
```

**Debugging a Pod**

```bash
kubectl get po -n my-namespace
kubectl get deployment -n my-namespace
kubectl get clusterrole -n my-namespace
kubectl get clusterrolebinding -n my-namespace
kubectl logs -f my-pod-name -n my-namespace
```

### Files

| Filename                   | Description                                  |
|----------------------------|----------------------------------------------|
| `main.tf`                  | Terraform configuration for the EKS cluster. |
| `var.tf`                   | Variables used in the EKS configuration.     |
| `external-dns-policy.json` | AWS IAM Policy for External DNS.             |

### Resources

1. [Helm Terraform Provider](https://registry.terraform.io/providers/hashicorp/helm/latest/docs)
2. [Kubernetes Terraform Provider](https://registry.terraform.io/providers/hashicorp/kubernetes/latest/docs)
3. [EKS Terraform Module](https://registry.terraform.io/modules/terraform-aws-modules/eks/aws/latest)
4. [Very Useful EKS Setup Guide](https://andrewtarry.com/posts/terraform-eks-alb-setup/)