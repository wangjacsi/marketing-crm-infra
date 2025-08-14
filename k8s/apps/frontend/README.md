# Frontend Kubernetes 배포 가이드

## ⚠️ 중요 사항

### 버전 라벨 불일치 이슈
- **현상**: Pod의 version 라벨이 `v1.1.0`으로 고정되어 있음
- **원인**: Kubernetes Deployment의 selector는 불변(immutable)이며, 초기 배포 시 `version: v1.1.0`이 포함됨
- **영향**: 
  - 실제 실행 이미지와 라벨 버전이 다름
  - 기능적 문제는 없으나 모니터링/디버깅 시 혼란 가능

### 실제 버전 확인 방법
```bash
# 실제 실행 중인 이미지 버전 확인
kubectl get pods -n ourteam-dev -o jsonpath='{.items[*].spec.containers[0].image}'
kubectl get pods -n ourteam-prod -o jsonpath='{.items[*].spec.containers[0].image}'

# 또는
kubectl describe deployment frontend -n ourteam-dev | grep Image
```

## 📋 버전 업데이트 절차

### 1. 새 버전 이미지 빌드
```bash
cd /Users/sean/Development/ourteam/ourteam_project/ourteam-frontend
docker build -t ourteam-frontend:v1.4.0 .
```

### 2. ECR 푸시
```bash
# ECR 로그인
aws ecr get-login-password --region ap-northeast-2 | \
    docker login --username AWS --password-stdin \
    095352988860.dkr.ecr.ap-northeast-2.amazonaws.com

# 태그 및 푸시
docker tag ourteam-frontend:v1.4.0 \
    095352988860.dkr.ecr.ap-northeast-2.amazonaws.com/ourteam-frontend:v1.4.0
docker push 095352988860.dkr.ecr.ap-northeast-2.amazonaws.com/ourteam-frontend:v1.4.0
```

### 3. Kustomize 업데이트
```yaml
# base/kustomization.yaml 수정
images:
- name: 095352988860.dkr.ecr.ap-northeast-2.amazonaws.com/ourteam-frontend
  newTag: v1.4.0  # 새 버전으로 변경
```

### 4. 배포
```bash
# Dev 환경
kubectl apply -k /Users/sean/Development/ourteam/ourteam_project/ourteam-infra/k8s/apps/frontend/overlays/dev

# Prod 환경
kubectl apply -k /Users/sean/Development/ourteam/ourteam_project/ourteam-infra/k8s/apps/frontend/overlays/prod
```

### 5. 배포 확인
```bash
kubectl rollout status deployment/frontend -n ourteam-dev
kubectl rollout status deployment/frontend -n ourteam-prod
```

## 🔄 장기적 해결 방안

추후 클린 재배포 시:
1. 모든 Pod 삭제
2. Deployment 삭제
3. selector에서 version 제외하여 재생성
4. 이미지 태그만으로 버전 관리

---

**참고**: 현재는 기능적 문제없이 정상 작동하므로, 서비스 중단이 필요한 재배포는 신중히 결정하세요.