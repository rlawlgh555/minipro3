#################################
# Root 모듈 입력 변수
#################################
variable "region" {
  description = "AWS 리전"
  type        = string
  default     = "ap-northeast-2"
}

variable "project" {
  description = "리소스 이름 앞에 붙일 프로젝트 이름"
  type        = string
  default     = "minipro3"
}

variable "extra_tags" {
  description = "공통 태그에 더할 태그"
  type        = map(string)
  default     = {}
}

# ----- 네트워크 -----
variable "vpc_cidr" {
  description = "새로 만들 VPC 대역"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "서브넷을 나눠 만들 가용 영역 (개수만큼 퍼블릭/프라이빗 서브넷 생성)"
  type        = list(string)
  default     = ["ap-northeast-2a", "ap-northeast-2c"]
}

# ----- WEB/WAS (ASG) -----
variable "instance_type" {
  description = "WEB/WAS EC2 인스턴스 유형"
  type        = string
  default     = "t3.micro"
}

variable "asg_min" {
  type    = number
  default = 2
}

variable "asg_desired" {
  type    = number
  default = 2
}

variable "asg_max" {
  type    = number
  default = 4
}

# ----- CI/CD (GitHub 소스) -----
variable "github_owner" {
  description = "애플리케이션 소스가 있는 GitHub 계정(또는 조직) 이름"
  type        = string
}

variable "github_repo" {
  description = "애플리케이션 소스 저장소 이름"
  type        = string
  default     = "minipro3-app"
}

variable "github_branch" {
  description = "파이프라인이 감시할 브랜치"
  type        = string
  default     = "main"
}

# ----- DB (선택) -----
variable "enable_db" {
  description = "true이면 Aurora MySQL 클러스터를 함께 만든다. (비용·생성 시간 때문에 기본값 false)"
  type        = bool
  default     = false
}

variable "db_name" {
  type    = string
  default = "webdb"
}

variable "db_username" {
  type    = string
  default = "admin"
}

variable "db_password" {
  description = "DB 관리자 암호 (enable_db = true일 때 terraform.tfvars에서 지정)"
  type        = string
  sensitive   = true
  default     = ""
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.medium"
}

variable "db_instance_count" {
  type    = number
  default = 2
}
