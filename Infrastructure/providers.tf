
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "bankapp"
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}
