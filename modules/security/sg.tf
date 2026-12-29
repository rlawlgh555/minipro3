##############################################################
# security 모듈 - 계층별 보안 그룹
#   인터넷 --80--> ALB SG --80--> WEB SG --3306--> DB SG
##############################################################

# 1) ALB SG : 인터넷(0.0.0.0/0)에서 80/tcp 허용
resource "aws_security_group" "alb" {
  name        = "${var.project}-alb-sg"
  description = "Allow 80/tcp from internet"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.project}-alb-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "alb_80" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_all" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# 2) WEB SG : ALB SG에서 오는 80/tcp만 허용
resource "aws_security_group" "web" {
  name        = "${var.project}-web-sg"
  description = "Allow 80/tcp from ALB SG"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.project}-web-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "web_80" {
  security_group_id            = aws_security_group.web.id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "web_all" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# 3) DB SG : WEB SG에서 오는 3306/tcp(MySQL)만 허용
resource "aws_security_group" "db" {
  name        = "${var.project}-db-sg"
  description = "Allow 3306/tcp from WEB SG"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.project}-db-sg" }
}

resource "aws_vpc_security_group_ingress_rule" "db_3306" {
  security_group_id            = aws_security_group.db.id
  referenced_security_group_id = aws_security_group.web.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "db_all" {
  security_group_id = aws_security_group.db.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
