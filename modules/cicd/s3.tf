##############################################################
# cicd 모듈 - 아티팩트 저장용 S3 버킷
# * CodePipeline 단계 사이에서 소스·빌드 결과(zip)를 주고받는다.
##############################################################
data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "artifacts" {
  # 버킷 이름은 전 세계에서 유일해야 하므로 계정 ID를 붙인다. (format 함수)
  bucket        = format("%s-artifacts-%s", var.project, data.aws_caller_identity.current.account_id)
  force_destroy = true # terraform destroy 때 안에 든 아티팩트까지 삭제
}

# 퍼블릭 접근 차단 (보안 점검 항목)
resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 오래된 아티팩트 자동 삭제 (비용 점검 항목)
resource "aws_s3_bucket_lifecycle_configuration" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  rule {
    id     = "expire-artifacts"
    status = "Enabled"
    filter {}
    expiration {
      days = 30
    }
  }
}
