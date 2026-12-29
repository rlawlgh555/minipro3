##############################################################
# asg 모듈 - EC2용 IAM Role / Instance Profile
# * CodeDeploy Agent가 S3 아티팩트를 내려받고, SSM으로 접속할 수 있게 한다.
##############################################################

resource "aws_iam_role" "ec2" {
  name = "${var.project}-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# for_each로 관리형 정책 여러 개를 한 번에 연결한다.
resource "aws_iam_role_policy_attachment" "ec2" {
  for_each = toset([
    "arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforAWSCodeDeploy", # S3 아티팩트 읽기
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",               # Session Manager 접속
  ])

  role       = aws_iam_role.ec2.name
  policy_arn = each.value
}

resource "aws_iam_instance_profile" "ec2" {
  name = "${var.project}-ec2-profile"
  role = aws_iam_role.ec2.name
}
