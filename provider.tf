#################################
# Terraform / Provider 설정
#################################
terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region # ap-northeast-2 (서울)

  # 모든 리소스에 공통 태그(locals.tf의 common_tags)를 자동으로 붙인다.
  default_tags {
    tags = local.common_tags
  }
}
