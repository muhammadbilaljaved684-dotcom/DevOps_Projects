# Runs against a mocked AWS provider: no account, no cost.
#   terraform init && terraform test

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111122223333:role/mock"
    }
  }

  mock_resource "aws_launch_template" {
    defaults = {
      id             = "lt-0123456789abcdef0"
      latest_version = 1
    }
  }
}

variables {
  kubernetes_version  = "1.33"
  api_allowed_cidrs   = ["203.0.113.10/32"]
  admin_principal_arn = "arn:aws:iam::111122223333:role/admin"
}

run "nodes_are_private" {
  assert {
    condition     = toset(aws_eks_node_group.default.subnet_ids) == toset(aws_subnet.private[*].id)
    error_message = "Worker nodes must run in the private subnets."
  }

  assert {
    condition     = length(aws_eks_node_group.default.remote_access) == 0
    error_message = "Nodes must not have an SSH key or SSH access."
  }

  assert {
    condition     = aws_launch_template.node.metadata_options[0].http_tokens == "required"
    error_message = "Nodes must require IMDSv2."
  }
}

run "open_api_is_rejected" {
  command = plan

  variables {
    api_allowed_cidrs = ["0.0.0.0/0"]
  }

  expect_failures = [var.api_allowed_cidrs]
}
