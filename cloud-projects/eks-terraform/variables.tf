variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "name" {
  description = "Prefix for every resource, also the cluster name"
  type        = string
  default     = "training-eks"
}

variable "kubernetes_version" {
  description = "EKS version. Check it is still in standard support before applying"
  type        = string
}

variable "vpc_cidr" {
  description = "Address range of the VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "api_allowed_cidrs" {
  description = "Networks that may reach the public Kubernetes API endpoint"
  type        = list(string)

  validation {
    condition     = length(var.api_allowed_cidrs) > 0 && !contains(var.api_allowed_cidrs, "0.0.0.0/0")
    error_message = "List at least one network, and do not open the API to 0.0.0.0/0."
  }
}

variable "admin_principal_arn" {
  description = "IAM user or role that gets cluster-admin"
  type        = string
}

variable "node_instance_types" {
  description = "Instance types of the worker nodes"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_scaling" {
  description = "Size of the node group"
  type = object({
    min     = number
    desired = number
    max     = number
  })
  default = {
    min     = 2
    desired = 2
    max     = 3
  }
}
