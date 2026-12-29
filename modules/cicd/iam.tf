##############################################################
# cicd 모듈 - 서비스 역할 (CodePipeline, CodeBuild, CodeDeploy)
# * 각 서비스가 필요한 리소스에만 권한을 준다. (최소 권한)
##############################################################

# 서비스 이름 => 신뢰 주체(Principal)  : for_each로 역할 3개를 한 번에 만든다.
locals {
  services = {
    codepipeline = "codepipeline.amazonaws.com"
    codebuild    = "codebuild.amazonaws.com"
    codedeploy   = "codedeploy.amazonaws.com"
  }
}

resource "aws_iam_role" "this" {
  for_each = local.services

  name = "${var.project}-${each.key}-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = each.value }
      Action    = "sts:AssumeRole"
    }]
  })
}

# 1) CodeDeploy : AWS 관리형 정책
resource "aws_iam_role_policy_attachment" "codedeploy" {
  role       = aws_iam_role.this["codedeploy"].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole"
}

# 2) CodeBuild : 로그 기록 + 아티팩트 버킷 읽기/쓰기
resource "aws_iam_role_policy" "codebuild" {
  name = "${var.project}-codebuild-policy"
  role = aws_iam_role.this["codebuild"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject", "s3:GetBucketLocation"]
        Resource = [aws_s3_bucket.artifacts.arn, "${aws_s3_bucket.artifacts.arn}/*"]
      }
    ]
  })
}

# 3) CodePipeline : 아티팩트 버킷, GitHub 연결, CodeBuild 실행, CodeDeploy 배포
resource "aws_iam_role_policy" "codepipeline" {
  name = "${var.project}-codepipeline-policy"
  role = aws_iam_role.this["codepipeline"].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:GetObjectVersion", "s3:PutObject", "s3:GetBucketVersioning", "s3:GetBucketLocation"]
        Resource = [aws_s3_bucket.artifacts.arn, "${aws_s3_bucket.artifacts.arn}/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["codestar-connections:UseConnection", "codeconnections:UseConnection"]
        Resource = aws_codestarconnections_connection.github.arn
      },
      {
        Effect   = "Allow"
        Action   = ["codebuild:StartBuild", "codebuild:BatchGetBuilds"]
        Resource = aws_codebuild_project.this.arn
      },
      {
        Effect = "Allow"
        Action = [
          "codedeploy:CreateDeployment",
          "codedeploy:GetApplication",
          "codedeploy:GetApplicationRevision",
          "codedeploy:GetDeployment",
          "codedeploy:GetDeploymentConfig",
          "codedeploy:RegisterApplicationRevision"
        ]
        Resource = "*"
      }
    ]
  })
}
