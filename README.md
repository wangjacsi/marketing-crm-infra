# OurTeam Infrastructure

AWS EKS 기반 OurTeam 인프라 설정 및 Kubernetes 배포 리소스

## 🏗️ 인프라 구성

- **AWS EKS**: Kubernetes 클러스터
- **VPC**: 전용 네트워크 (10.0.0.0/16)
- **ECR**: Docker 이미지 레지스트리
- **ALB**: Application Load Balancer + Ingress Controller
- **Route53**: 도메인 관리 (ourteam.click)

## 📁 디렉토리 구조

```
ourteam-infra/
├── eks/                    # EKS 클러스터 설정
│   ├── vpc-setup.sh       # VPC 생성 스크립트
│   ├── cluster-config.yaml # EKS 클러스터 설정
│   └── vpc-config.env     # VPC 환경 변수
├── k8s/                   # Kubernetes 리소스
│   ├── namespaces/        # 네임스페이스 정의
│   ├── base/             # Kustomize 기본 리소스
│   ├── overlays/         # 환경별 설정
│   │   ├── dev/         # 개발 환경
│   │   └── prod/        # 프로덕션 환경
│   └── ingress/          # ALB Ingress 설정
└── scripts/               # 배포/관리 스크립트
    ├── build-and-push.sh # 이미지 빌드 및 푸시
    └── deploy.sh         # Kubernetes 배포
```

## 🚀 배포 플로우

1. **인프라 구성**: VPC → EKS → ALB Controller
2. **이미지 배포**: ECR에 Docker 이미지 푸시
3. **Kubernetes 배포**: Kustomize로 환경별 배포

## 🌐 환경 구성

- **개발**: `dev` 브랜치 → `ourteam-front-dev` 네임스페이스
- **프로덕션**: `prod` 브랜치 → `ourteam-front-prod` 네임스페이스

---

🤖 Generated with [Claude Code](https://claude.ai/code)