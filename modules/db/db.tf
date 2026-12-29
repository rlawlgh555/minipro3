##############################################################
# db 모듈 - Aurora MySQL 클러스터 (DB x 2 : Writer 1 + Reader 1)
##############################################################

# 1) DB Subnet Group : 프라이빗 서브넷 2개(가용 영역 2개)
resource "aws_db_subnet_group" "this" {
  name       = "${var.project}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = { Name = "${var.project}-db-subnet-group" }
}

# 2) Aurora MySQL 클러스터
# * skip_final_snapshot = true : 실습이라 destroy할 때 최종 스냅샷을 만들지 않는다.
resource "aws_rds_cluster" "this" {
  cluster_identifier      = "${var.project}-aurora"
  engine                  = "aurora-mysql"
  database_name           = var.db_name
  master_username         = var.db_username
  master_password         = var.db_password
  db_subnet_group_name    = aws_db_subnet_group.this.name
  vpc_security_group_ids  = [var.db_sg_id]
  backup_retention_period = 1
  skip_final_snapshot     = true
}

# 3) 클러스터 DB 인스턴스 x 2
# * 첫 번째가 Writer, 나머지는 Reader가 된다.
# * 서로 다른 가용 영역에 배치된다. (DB 서브넷 그룹이 2개 AZ)
resource "aws_rds_cluster_instance" "this" {
  count = var.instance_count

  identifier          = "${var.project}-aurora-${count.index + 1}"
  cluster_identifier  = aws_rds_cluster.this.id
  instance_class      = var.instance_class
  engine              = aws_rds_cluster.this.engine
  engine_version      = aws_rds_cluster.this.engine_version
  publicly_accessible = false
}
