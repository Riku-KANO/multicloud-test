# Multi-Cloud Failover Sample (AWS + GCP)

AWS（東京）がダウンした際に GCP（大阪）へ自動フェイルオーバーするサンプルプロジェクト。

## アーキテクチャ

```
              Route 53 (Failover Policy)
              app.your-domain.click
                      |
          PRIMARY     |     SECONDARY
             |        |        |
      AWS Tokyo       |    GCP Osaka
      ap-northeast-1  |    asia-northeast2
      (ALB + ECS      |    (Cloud Run)
       Fargate)       |
                      |
              Health Check
              (HTTP /health)
```

- **通常時**: Route 53 → AWS ALB → ECS Fargate
- **AWS障害時**: Route 53 ヘルスチェック失敗 → DNS自動切替 → GCP Cloud Run
- **フェイルオーバー時間**: 約2-3分

## 前提条件

- AWS アカウント（CLI設定済み）
- GCP アカウント（gcloud CLI設定済み、課金有効）
- [Terraform](https://www.terraform.io/) >= 1.5
- [Docker](https://www.docker.com/)
- Route 53 で登録済みのドメイン

## セットアップ手順

### 1. リポジトリクローン

```bash
git clone <this-repo>
cd multicloud-test
```

### 2. Terraform 初期化（ECR / Artifact Registry 作成）

まずコンテナレジストリだけを先に作成します:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars を編集: domain_name, gcp_project_id を設定
```

### 3. Docker イメージのビルド＆プッシュ

```bash
# ECR と Artifact Registry のリポジトリを先に作成
terraform init
terraform apply -target=module.aws.aws_ecr_repository.main -target=module.gcp.google_artifact_registry_repository.main -target=module.gcp.google_project_service.artifact_registry

# イメージをビルドしてプッシュ
chmod +x scripts/*.sh
./scripts/build-and-push.sh
```

スクリプトの出力に表示されるイメージ URI を `terraform.tfvars` に設定してください。

### 4. 全リソースのデプロイ

```bash
terraform apply
```

### 5. DNS 設定

`terraform output route53_name_servers` で表示されるネームサーバーを、ドメインの NS レコードとして設定してください（Route 53 で登録したドメインなら自動で設定されます）。

### 6. 動作確認

```bash
# アプリの応答を確認（AWS から返ってくるはず）
curl http://app.your-domain.click/

# 直接各クラウドにアクセス
curl $(terraform output -raw aws_alb_url)/
curl $(terraform output -raw gcp_cloud_run_url)/
```

## フェイルオーバーテスト

```bash
./scripts/test-failover.sh
```

このスクリプトは以下を実行します:

1. 正常時のレスポンスを確認（`cloud: "aws"`）
2. ALB のセキュリティグループルールを削除して AWS 障害をシミュレート
3. DNS が GCP に切り替わるのを監視（`cloud: "gcp"`）
4. ALB のルールを復元して AWS を復旧
5. DNS が AWS に戻るのを確認

### 手動テスト方法

```bash
# 方法1: ALB のトラフィックをブロック
ALB_SG_ID=$(terraform output -raw alb_security_group_id)
aws ec2 revoke-security-group-ingress --group-id $ALB_SG_ID --protocol tcp --port 80 --cidr 0.0.0.0/0

# 方法2: ECS サービスをスケールゼロに
aws ecs update-service --cluster multicloud-cluster --service multicloud-service --desired-count 0

# 方法3: AWS モジュールを破棄
terraform destroy -target=module.aws
```

## クリーンアップ

```bash
./scripts/cleanup.sh
# または
cd terraform && terraform destroy
```

## コスト概算

| コンポーネント | 稼働中 | 停止後 |
|---|---|---|
| ECS Fargate | ~$0.50/日 | $0 |
| ALB | ~$0.70/日 | $0 |
| Route 53 | $1.25/月 | $1.25/月 |
| Cloud Run (standby) | ~$0 | $0 |
| **合計** | **~$1.50/日** | **$1.25/月** |

テスト後は `terraform destroy` で全リソースを削除してください。

## ディレクトリ構成

```
├── app/                    # Go HTTP サーバー
│   ├── main.go
│   ├── Dockerfile
│   └── go.mod
├── terraform/
│   ├── main.tf             # ルートモジュール
│   ├── providers.tf        # AWS + GCP プロバイダー
│   ├── variables.tf
│   ├── outputs.tf
│   └── modules/
│       ├── aws/            # VPC, ECS, ALB, ECR
│       ├── gcp/            # Cloud Run, Artifact Registry
│       └── dns/            # Route 53 フェイルオーバー
└── scripts/
    ├── build-and-push.sh   # イメージビルド＆プッシュ
    ├── test-failover.sh    # フェイルオーバーテスト
    └── cleanup.sh          # 全リソース削除
```
