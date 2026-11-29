terraform {
  required_version = ">= 1.11" # use_lockfile в backend "s3"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
  }
}
