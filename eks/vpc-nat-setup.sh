#!/bin/bash
set -e

# 스크립트 디렉토리 기준으로 경로 설정
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "Adding NAT Gateway to existing VPC for OurTeam EKS Cluster..."

# 기존 VPC 설정 로드
source "$SCRIPT_DIR/vpc-config.env"

echo "VPC ID: $VPC_ID"
echo "Public Subnet 1: $PUBLIC_SUBNET_1"

# NAT 게이트웨이 설정 (필수 - 프라이빗 서브넷의 아웃바운드 통신)
echo "Setting up NAT Gateway for private subnet outbound connectivity..."

# 탄력적 IP 할당
EIP_ALLOC=$(aws ec2 allocate-address \
    --domain vpc \
    --tag-specifications 'ResourceType=elastic-ip,Tags=[{Key=Name,Value=ourteam-nat-eip}]' \
    --query 'AllocationId' \
    --output text)

echo "Elastic IP allocated: $EIP_ALLOC"

# NAT 게이트웨이 생성
NAT_GW_ID=$(aws ec2 create-nat-gateway \
    --subnet-id $PUBLIC_SUBNET_1 \
    --allocation-id $EIP_ALLOC \
    --query 'NatGateway.NatGatewayId' \
    --output text)

echo "NAT Gateway created: $NAT_GW_ID"

# NAT Gateway에 태그 추가
aws ec2 create-tags --resources $NAT_GW_ID --tags Key=Name,Value=ourteam-nat-2a

echo "Waiting for NAT Gateway to become available (this may take 2-3 minutes)..."

# NAT 게이트웨이가 available 상태가 될 때까지 대기
aws ec2 wait nat-gateway-available --nat-gateway-ids $NAT_GW_ID

echo "NAT Gateway is now available"

# 프라이빗 라우트 테이블 생성
PRIVATE_RTB=$(aws ec2 create-route-table \
    --vpc-id $VPC_ID \
    --tag-specifications 'ResourceType=route-table,Tags=[{Key=Name,Value=ourteam-private-rtb}]' \
    --query 'RouteTable.RouteTableId' \
    --output text)

# NAT 게이트웨이로 향하는 라우트 추가
aws ec2 create-route \
    --route-table-id $PRIVATE_RTB \
    --destination-cidr-block 0.0.0.0/0 \
    --nat-gateway-id $NAT_GW_ID

# 프라이빗 서브넷에 라우트 테이블 연결
aws ec2 associate-route-table --subnet-id $PRIVATE_SUBNET_1 --route-table-id $PRIVATE_RTB
aws ec2 associate-route-table --subnet-id $PRIVATE_SUBNET_2 --route-table-id $PRIVATE_RTB

echo "Private route table configured with NAT Gateway"

# 업데이트된 설정을 파일에 저장
cat > "$SCRIPT_DIR/vpc-config.env" << EOF
VPC_ID=$VPC_ID
PUBLIC_SUBNET_1=$PUBLIC_SUBNET_1
PUBLIC_SUBNET_2=$PUBLIC_SUBNET_2
PRIVATE_SUBNET_1=$PRIVATE_SUBNET_1
PRIVATE_SUBNET_2=$PRIVATE_SUBNET_2
NAT_GW_ID=$NAT_GW_ID
EIP_ALLOC=$EIP_ALLOC
PRIVATE_RTB=$PRIVATE_RTB
EOF

echo "VPC configuration updated with NAT Gateway info"
echo ""
echo "========================================="
echo "NAT Gateway Setup Completed Successfully!"
echo "========================================="
echo "VPC ID: $VPC_ID"
echo "NAT Gateway ID: $NAT_GW_ID"
echo "Elastic IP Allocation ID: $EIP_ALLOC"
echo ""
echo "⚠️  Important: NAT Gateway costs approximately $0.045/hour"
echo "Make sure to delete it when not needed to avoid charges"