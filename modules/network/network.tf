##############################################################
# network 모듈 - network.tf
# 새로운 VPC와 가용 영역 2개에 걸친 서브넷을 만든다.
#
#   VPC (10.0.0.0/16)
#   ├─ Public  Subnet x 2  (AZ-a, AZ-c) ── IGW  ← ALB, NAT GW 위치
#   └─ Private Subnet x 2  (AZ-a, AZ-c) ── NAT  ← WEB/WAS EC2, DB 위치
##############################################################

# ------------------------------------------------------------
# 1) VPC
# * enable_dns_support / enable_dns_hostnames
#   - VPC 안에서 DNS 이름(예: RDS 엔드포인트)을 사용하기 위해 켠다.
# ------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project}-vpc"
  }
}

# ------------------------------------------------------------
# 2) Internet Gateway
# * VPC와 인터넷을 연결한다. (퍼블릭 서브넷의 기본 경로 대상)
# ------------------------------------------------------------
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${var.project}-igw"
  }
}

# ------------------------------------------------------------
# 3) Public Subnet x 2
# * count = 2 → var.public_subnets[0], [1]을 각각 var.azs[0], [1]에 만든다.
# * map_public_ip_on_launch = true : 이 서브넷의 인스턴스에 공인 IP 자동 할당
# * ALB와 NAT 게이트웨이가 위치한다.
# ------------------------------------------------------------
resource "aws_subnet" "public" {
  count = length(var.public_subnets)

  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnets[count.index]
  availability_zone       = var.azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project}-public-${count.index + 1}"
  }
}

# ------------------------------------------------------------
# 4) Private Subnet x 2
# * 공인 IP를 받지 않는다. (인터넷에서 직접 접근 불가)
# * WEB/WAS EC2(ASG)와 DB 클러스터가 위치한다.
# ------------------------------------------------------------
resource "aws_subnet" "private" {
  count = length(var.private_subnets)

  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnets[count.index]
  availability_zone = var.azs[count.index]

  tags = {
    Name = "${var.project}-private-${count.index + 1}"
  }
}

# ------------------------------------------------------------
# 5) NAT Gateway (+ EIP)
# * 프라이빗 서브넷의 EC2가 dnf로 httpd, php를 설치하려면
#   밖으로 나가는 인터넷 경로가 필요하다.
# * NAT GW는 첫 번째 퍼블릭 서브넷에 1개만 만든다. (실습 비용 절감)
# * depends_on : IGW가 먼저 VPC에 붙어 있어야 NAT GW가 동작한다.
# ------------------------------------------------------------
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.project}-nat-eip"
  }
}

resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${var.project}-nat-gw"
  }

  depends_on = [aws_internet_gateway.this]
}

# ------------------------------------------------------------
# 6) Public Routing Table
# * 0.0.0.0/0 → IGW
# * 퍼블릭 서브넷 2개에 연결
# ------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }

  tags = {
    Name = "${var.project}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# ------------------------------------------------------------
# 7) Private Routing Table
# * 0.0.0.0/0 → NAT GW (nat_gateway_id 사용)
# * 프라이빗 서브넷 2개에 연결
# ------------------------------------------------------------
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }

  tags = {
    Name = "${var.project}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
