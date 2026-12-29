#################################
# Root 모듈 출력 변수
#################################
output "alb_url" {
  description = "웹 접속 주소"
  value       = "http://${module.alb.alb_dns_name}"
}

output "public_subnets" {
  description = "for 표현식 + cidrsubnet으로 계산한 퍼블릭 서브넷 대역"
  value       = local.public_subnets
}

output "private_subnets" {
  description = "for 표현식 + cidrsubnet으로 계산한 프라이빗 서브넷 대역"
  value       = local.private_subnets
}

output "asg_name" {
  value = module.asg.asg_name
}

output "github_connection_arn" {
  description = "콘솔에서 '대기 중인 연결 업데이트'로 GitHub 인증을 마쳐야 하는 연결"
  value       = module.cicd.connection_arn
}

output "github_connection_status" {
  value = module.cicd.connection_status
}

output "pipeline_name" {
  value = module.cicd.pipeline_name
}

output "artifact_bucket" {
  value = module.cicd.artifact_bucket
}

output "codedeploy_app" {
  value = module.cicd.codedeploy_app
}

output "db_writer_endpoint" {
  description = "enable_db = false이면 \"DB 미사용\""
  value       = var.enable_db ? one(module.db[*].writer_endpoint) : "DB 미사용"
}
