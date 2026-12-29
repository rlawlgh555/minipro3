#################################
# Local Values
# * 반복문(for 표현식)과 함수(cidrsubnet, merge)로 값을 계산한다.
#################################
locals {
  # for 표현식 + cidrsubnet 함수로 가용 영역 수만큼 서브넷 대역을 만든다.
  #   cidrsubnet("10.0.0.0/16", 8, 1)  => "10.0.1.0/24"
  #   cidrsubnet("10.0.0.0/16", 8, 11) => "10.0.11.0/24"
  public_subnets  = [for i, az in var.azs : cidrsubnet(var.vpc_cidr, 8, i + 1)]
  private_subnets = [for i, az in var.azs : cidrsubnet(var.vpc_cidr, 8, i + 11)]

  # 공통 태그 (merge 함수로 추가 태그와 합친다)
  common_tags = merge(
    {
      Project   = var.project
      ManagedBy = "Terraform"
    },
    var.extra_tags
  )
}
