terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.92"
    }
  }
  
  backend "s3" {
    bucket = "terraform-state-gacvieira"
    key    = "state/terraform.tfstate"
    region = "us-east-1"
  }	

  required_version = ">=1.2"
}

provider "aws" {
  region  = var.region
  profile = var.profile
}
