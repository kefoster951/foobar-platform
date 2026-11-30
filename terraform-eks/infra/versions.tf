terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.95"
    }
  }

  # Uncomment once you have a state bucket (recommended before sharing the repo).
  # backend "s3" {
  #   bucket         = "my-tfstate-bucket"
  #   key            = "foobar-api/eks.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "tfstate-lock"
  #   encrypt        = true
  # }
}
