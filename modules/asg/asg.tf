##############################################################
# asg 모듈 - Launch Template + Auto Scaling Group (WEB/WAS x 2)
# * CodeDeploy의 배포 대상(Deployment Group)이 되는 ASG
##############################################################

# 1) AMI : 최신 Amazon Linux 2023 (x86_64)
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# 2) Launch Template
# * user_data : httpd + php + CodeDeploy Agent 설치, 대기 페이지 생성
# * templatefile()로 리전·DB 정보를 스크립트에 넣는다.
resource "aws_launch_template" "this" {
  name                   = "${var.project}-lt"
  image_id               = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  vpc_security_group_ids = [var.web_sg_id]

  iam_instance_profile {
    arn = aws_iam_instance_profile.ec2.arn
  }

  # IMDSv2만 허용 (보안 점검 항목)
  metadata_options {
    http_tokens = "required"
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh.tftpl", {
    region     = var.region
    db_enabled = var.db_enabled
    db_host    = var.db_host
    db_name    = var.db_name
    db_user    = var.db_username
    db_pass    = var.db_password
  }))

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "${var.project}-web" }
  }
}

# 3) Auto Scaling Group
# * 프라이빗 서브넷 2개에 EC2를 나눠 배치
# * target_group_arns : 새로 뜨는 EC2를 Target Group에 자동 등록
# * CodeDeploy가 이 ASG 이름으로 배포 대상을 찾는다.
resource "aws_autoscaling_group" "this" {
  name                      = "${var.project}-asg"
  min_size                  = var.min_size
  desired_capacity          = var.desired_capacity
  max_size                  = var.max_size
  vpc_zone_identifier       = var.private_subnet_ids
  target_group_arns         = [var.target_group_arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.this.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project}-web"
    propagate_at_launch = true
  }
}
