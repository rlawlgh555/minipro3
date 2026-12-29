#################################
# Mini Project 3 - CI/CD 파이프라인 코드화
# GitHub → CodePipeline(Source → CodeBuild → CodeDeploy) → ALB - TG(ASG(EC2 x 2)) [- DB Cluster]
#################################
# 작업 절차
# 1. network  : VPC, IGW, Public/Private Subnet x 2, NAT GW, Routing Table
# 2. security : ALB SG, WEB SG, DB SG
# 3. db       : (enable_db = true일 때만) Aurora MySQL Cluster
# 4. alb      : ALB, Target Group, Listener
# 5. asg      : EC2 IAM Role, Launch Template(httpd, php, CodeDeploy Agent), ASG
# 6. cicd     : S3(아티팩트), GitHub 연결, CodeBuild, CodeDeploy, CodePipeline, IAM Role
#################################

# 1. 네트워크
module "network" {
  source = "./modules/network"

  project         = var.project
  vpc_cidr        = var.vpc_cidr
  azs             = var.azs
  public_subnets  = local.public_subnets
  private_subnets = local.private_subnets
}

# 2. 보안 그룹
module "security" {
  source = "./modules/security"

  project = var.project
  vpc_id  = module.network.vpc_id
}

# 3. DB 클러스터 (조건부 생성)
# * count = 조건 ? 1 : 0  →  enable_db가 false이면 모듈 자체를 만들지 않는다.
module "db" {
  source = "./modules/db"
  count  = var.enable_db ? 1 : 0

  project            = var.project
  private_subnet_ids = module.network.private_subnet_ids
  db_sg_id           = module.security.db_sg_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
  instance_class     = var.db_instance_class
  instance_count     = var.db_instance_count
}

# 4. 로드 밸런서
module "alb" {
  source = "./modules/alb"

  project           = var.project
  vpc_id            = module.network.vpc_id
  public_subnet_ids = module.network.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_id
}

# 5. WEB/WAS Auto Scaling 그룹 (CodeDeploy 배포 대상)
module "asg" {
  source = "./modules/asg"

  project            = var.project
  region             = var.region
  instance_type      = var.instance_type
  private_subnet_ids = module.network.private_subnet_ids
  web_sg_id          = module.security.web_sg_id
  target_group_arn   = module.alb.target_group_arn
  min_size           = var.asg_min
  desired_capacity   = var.asg_desired
  max_size           = var.asg_max

  # DB를 만들지 않으면 빈 문자열을 넘긴다. (one 함수: 0개면 null, 1개면 그 값)
  db_enabled  = var.enable_db
  db_host     = var.enable_db ? one(module.db[*].writer_endpoint) : ""
  db_name     = var.db_name
  db_username = var.db_username
  db_password = var.db_password

  # NAT 게이트웨이와 라우팅이 끝난 뒤 EC2가 부팅되어야 dnf 설치가 된다.
  depends_on = [module.network]
}

# 6. CI/CD 파이프라인
module "cicd" {
  source = "./modules/cicd"

  project           = var.project
  github_owner      = var.github_owner
  github_repo       = var.github_repo
  github_branch     = var.github_branch
  asg_name          = module.asg.asg_name
  target_group_name = module.alb.target_group_name
}
