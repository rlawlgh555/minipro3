##############################################################
# cicd 모듈 - GitHub 연결, CodeBuild, CodeDeploy, CodePipeline
#
#   GitHub(push) ─▶ [Source] ─▶ [Build: CodeBuild] ─▶ [Deploy: CodeDeploy] ─▶ ASG(EC2 x 2)
#                      └──────── 아티팩트 S3 버킷 ────────┘
##############################################################

# 1) GitHub 연결
# * Terraform으로 만들면 상태가 PENDING이다.
#   콘솔(개발자 도구 > 설정 > 연결)에서 '대기 중인 연결 업데이트'로 GitHub 인증을 1회 해야 AVAILABLE이 된다.
resource "aws_codestarconnections_connection" "github" {
  name          = "${var.project}-github"
  provider_type = "GitHub"
}

# 2) CodeBuild 프로젝트
# * 소스 저장소의 buildspec.yml을 읽어 문법 검사 후 배포 묶음(zip)을 만든다.
resource "aws_cloudwatch_log_group" "codebuild" {
  name              = "/codebuild/${var.project}"
  retention_in_days = 7 # 로그 보관 기간 제한 (비용 점검 항목)
}

resource "aws_codebuild_project" "this" {
  name          = "${var.project}-build"
  service_role  = aws_iam_role.this["codebuild"].arn
  build_timeout = 10

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec.yml"
  }

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type = "BUILD_GENERAL1_SMALL" # 가장 작은 빌드 환경 (비용 점검 항목)
    image        = "aws/codebuild/amazonlinux-x86_64-standard:5.0"
    type         = "LINUX_CONTAINER"
  }

  logs_config {
    cloudwatch_logs {
      group_name = aws_cloudwatch_log_group.codebuild.name
    }
  }
}

# 3) CodeDeploy 애플리케이션 / 배포 그룹
resource "aws_codedeploy_app" "this" {
  name             = "${var.project}-app"
  compute_platform = "Server" # EC2/온프레미스
}

resource "aws_codedeploy_deployment_group" "this" {
  app_name               = aws_codedeploy_app.this.name
  deployment_group_name  = "${var.project}-dg"
  service_role_arn       = aws_iam_role.this["codedeploy"].arn
  deployment_config_name = "CodeDeployDefault.OneAtATime" # 한 대씩 배포 → 무중단
  autoscaling_groups     = [var.asg_name]

  # 배포 중인 인스턴스를 Target Group에서 잠시 빼고, 끝나면 다시 넣는다.
  deployment_style {
    deployment_option = "WITH_TRAFFIC_CONTROL"
    deployment_type   = "IN_PLACE"
  }

  load_balancer_info {
    target_group_info {
      name = var.target_group_name
    }
  }

  # 배포가 실패하면 직전 버전으로 자동 롤백
  auto_rollback_configuration {
    enabled = true
    events  = ["DEPLOYMENT_FAILURE"]
  }
}

# 4) CodePipeline (V2)
resource "aws_codepipeline" "this" {
  name          = "${var.project}-pipeline"
  role_arn      = aws_iam_role.this["codepipeline"].arn
  pipeline_type = "V2"

  artifact_store {
    location = aws_s3_bucket.artifacts.bucket
    type     = "S3"
  }

  # Stage 1. Source : GitHub 브랜치에 push가 들어오면 시작
  stage {
    name = "Source"

    action {
      name             = "GitHub_Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["source_output"]

      configuration = {
        ConnectionArn    = aws_codestarconnections_connection.github.arn
        FullRepositoryId = "${var.github_owner}/${var.github_repo}"
        BranchName       = var.github_branch
      }
    }
  }

  # Stage 2. Build : CodeBuild
  stage {
    name = "Build"

    action {
      name             = "CodeBuild"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["source_output"]
      output_artifacts = ["build_output"]

      configuration = {
        ProjectName = aws_codebuild_project.this.name
      }
    }
  }

  # Stage 3. Deploy : CodeDeploy → ASG
  stage {
    name = "Deploy"

    action {
      name            = "CodeDeploy"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "CodeDeploy"
      version         = "1"
      input_artifacts = ["build_output"]

      configuration = {
        ApplicationName     = aws_codedeploy_app.this.name
        DeploymentGroupName = aws_codedeploy_deployment_group.this.deployment_group_name
      }
    }
  }
}
