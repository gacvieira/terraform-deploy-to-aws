terraform {
  required_version = ">=1.2"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.92"
    }
  }

  /*   backend "s3" {
    bucket = "terraform-state-gacvieira"
    key    = "state/terraform.tfstate"
    region = "us-east-1"
    use_lockfile = true
    encrypt = true
  } */
}

provider "aws" {
  region  = var.region
  profile = var.profile
}