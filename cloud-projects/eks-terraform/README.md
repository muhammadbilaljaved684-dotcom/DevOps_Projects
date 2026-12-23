# EKS cluster with Terraform: first version and rebuild

In February 2025 I committed a [single Terraform file](original/EKS.tf) from my training that creates a VPC and an EKS cluster. This folder keeps that file unchanged and puts a rebuilt version next to it, with the reason for each change.

**Status:** the rebuilt version passes `validate` and its tests against a mocked AWS provider. It has not been applied to a real AWS account yet.

![EKS architecture](../images/eks-architecture.png)

## What the review found

| First version | Problem | Rebuilt version |
|---|---|---|
| SSH open to `0.0.0.0/0` on the nodes | Anyone on the internet can try to log in | No SSH and no key pair. Shell access goes through AWS Session Manager |
| Worker nodes in public subnets | Every node has a public address | Nodes in private subnets, outbound traffic through a NAT gateway |
| Kubernetes API reachable from anywhere | This is the AWS default when nothing is set | `api_allowed_cidrs` is required, and `0.0.0.0/0` is rejected |
| Node role can read every S3 bucket and write X-Ray traces | Any pod on the node could inherit those rights | Four policies the node needs, nothing else |
| Autoscaler policy created but never attached | It looks like autoscaling works, but it doesn't | Removed until an autoscaler is installed |
| Version `1.28` written into the code | EKS versions leave support, and extended support costs more | `kubernetes_version` is a required variable |
| Admin is whoever ran `apply` | Access depends on a person, not on code | One admin role named in an EKS access entry |
| No control plane logs | Nothing to look at after an incident | API, audit and authenticator logs switched on |
| Node metadata settings not defined | Pods may be able to read the node's credentials | IMDSv2 required, hop limit 1 |
| One 244-line file | Hard to review | Split by topic: network, IAM, EKS |

## Files

| File | Content |
|---|---|
| `versions.tf` | Terraform and provider versions |
| `variables.tf` | Inputs, with a check on the allowed networks |
| `network.tf` | VPC, two public and two private subnets, NAT gateway, routes |
| `iam.tf` | Control plane role and node role |
| `eks.tf` | Cluster, admin access, launch template, node group |
| `outputs.tf` | Cluster name, API address, `kubectl` command |
| `tests/plan.tftest.hcl` | Checks that nodes stay private and an open API is refused |

## Run it

The tests need no AWS account and cost nothing:

```bash
terraform init
terraform test
```

A real cluster costs money for every hour it runs (control plane, NAT gateway, two nodes), so destroy it after use:

```bash
cp terraform.tfvars.example terraform.tfvars   # fill in your own values
terraform plan -out tfplan                     # read what will be created
terraform apply tfplan
terraform destroy
```

## Known limits

- One NAT gateway serves both zones. If its zone fails, nodes in the other zone lose outbound internet.
- State is stored locally. A team would use the S3 backend shown in [LabOps](../../infra/terraform/envs/aws/backend.tf).
- LabOps builds its cluster from the community Terraform modules. This folder writes the resources out one by one, because that shows what those modules do.
