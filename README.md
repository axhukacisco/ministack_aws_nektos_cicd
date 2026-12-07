# Terraform + GitHub Actions + MiniStack

This repository is a local AWS-infrastructure lab using [MiniStack](https://github.com/ministackorg/ministack), the free, MIT-licensed AWS API emulator. Terraform provisions VPC networking, an EC2-shaped instance, IAM resources and S3 buckets. GitHub Actions runs Terraform from a self-hosted runner on your Mac.

> **Local lab only.** The provider and backend use dummy credentials and route AWS API calls to `localhost:4566`. They are not a real-AWS deployment configuration.

## Architecture

```text
GitHub repository
       |
       v
GitHub Actions workflow
       |
       v
Self-hosted GitHub runner on your Mac
       |                         Docker Compose
       |                                |
       +---- Terraform AWS provider ---> MiniStack :4566
       |                                |-- EC2 API
       |                                |-- VPC / networking API
       |                                |-- IAM / STS API
       |                                `-- S3 API
       |
       `---- Terraform S3 backend ------> MiniStack S3
                                         (Terraform state bucket)
```

- MiniStack listens on `http://localhost:4566`, the same default gateway port commonly used by LocalStack.
- The workflow starts MiniStack with Docker Compose and waits for `/_ministack/health`.
- Terraform sends EC2, IAM, S3 and STS API requests to MiniStack through the HashiCorp AWS provider.
- Terraform's S3 backend stores state in a dedicated bucket inside MiniStack.
- Terraform workspaces isolate `test`, `dev` and `prod` state.
- Pull requests run validation and three plans. Pushes to `main` apply TEST, then DEV, then PROD.
- Configure the GitHub `prod` environment with required reviewers to require approval before the PROD job runs.

## Repository layout

```text
.
├── .github/workflows/deploy.yml
├── docker-compose.yml
├── infra/
│   ├── backend.tf
│   ├── versions.tf
│   ├── providers.tf
│   ├── variables.tf
│   ├── locals.tf
│   ├── vpc.tf
│   ├── security.tf
│   ├── iam.tf
│   ├── s3.tf
│   ├── compute.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── .gitignore
└── README.md
```

Terraform loads every `.tf` file in `infra/` as one module. The files are split by responsibility for readability; Terraform does not execute them in filename order. It builds a dependency graph from resource references.

## Prerequisites on the Mac

1. Docker Desktop is installed and running.
2. The GitHub self-hosted runner is installed and online.
3. Docker Compose v2 is available as `docker compose`.
4. AWS CLI is installed and available on `PATH`.
5. `curl` is available.
6. The runner process can reach the MiniStack port on the same Mac (`localhost:4566`).

Check the runner architecture and tools:

```bash
uname -m
docker --version
docker compose version
aws --version
terraform version
```

On an Apple Silicon Mac, a native shell normally reports `arm64`. Terraform and its provider plugin must match the architecture of the runner process. The workflow installs Terraform `1.11.4` with `hashicorp/setup-terraform`.

## Start MiniStack locally

The included Compose file starts the free MiniStack Docker image and persists its state and S3 data in a named Docker volume.

```bash
docker compose pull ministack
docker compose up -d ministack
```

Check that it is healthy:

```bash
curl --fail http://localhost:4566/_ministack/health
```

You can also use the AWS CLI to confirm that the endpoint responds:

```bash
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
export AWS_EC2_METADATA_DISABLED=true

aws --endpoint-url=http://localhost:4566 sts get-caller-identity
```

The Compose file sets `PERSIST_STATE=1` and `STATE_DIR=/data/state` for service state, plus `S3_PERSIST=1` and `S3_DATA_DIR=/data/s3` for S3 objects. Both directories live in the `ministack-data` named volume. This matters because the Terraform backend bucket and its state objects must survive container recreation.

Useful commands:

```bash
docker compose ps
docker compose logs -f ministack
docker compose stop ministack
docker compose start ministack
```

To remove the container but keep persisted data, run `docker compose down`. To delete the persisted MiniStack data as well, run `docker compose down -v` — **that deletes the local emulated AWS resources and Terraform backend state**.

## GitHub setup

Create these GitHub Environments under **Settings → Environments**:

- `test`
- `dev`
- `prod`

In the `prod` environment, add required reviewers if you want an approval gate. The workflow declares `environment: prod`, so GitHub pauses that job until its protection rules are satisfied.

The optional repository or environment variable `MINISTACK_AMI_ID` overrides the EC2 AMI-shaped identifier used by the workflow. The default `ami-00000001` follows MiniStack's documented EC2 example. MiniStack can return emulated EC2 instance metadata for AMI IDs that do not refer to a real bootable image; this does not mean a real operating-system VM has been launched.

### Self-hosted runner security

This workflow intentionally uses `runs-on: self-hosted` because `localhost:4566` refers to MiniStack running on your Mac. Do not run untrusted pull-request code on a self-hosted runner that has access to your laptop, Docker socket, local files or credentials. For public repositories, use an isolated/ephemeral runner or move untrusted validation to a GitHub-hosted runner.

## What the workflow does

1. **validate** — checks formatting, initializes providers without the backend, and runs `terraform validate`.
2. **prepare** — checks out the repository, starts MiniStack through Docker Compose, waits for its health endpoint, and creates the S3 bucket used for Terraform state if it does not exist.
3. **plan** — on pull requests, selects/creates the `test`, `dev` and `prod` workspaces and produces a plan for each environment.
4. **apply-test** — on pushes to `main`, applies TEST.
5. **apply-dev** — runs only after TEST succeeds, then applies DEV.
6. **apply-prod** — runs only after DEV succeeds. GitHub environment protection can require a human approval here.

The three PR plans use separate Terraform workspaces. They can run in parallel. The push deployment jobs are deliberately sequential.

## Terraform state and workspaces

`infra/backend.tf` configures the Terraform S3 backend to use:

- Endpoint: `http://localhost:4566`
- Bucket: `argotest-terraform-state`
- Key: `infra/terraform.tfstate`
- Region: `us-east-1`
- Path-style S3 addressing
- Dummy local credentials (`test` / `test`)
- State lockfile disabled for this local emulator setup

The workflow creates the bucket before `terraform init`, because an S3 backend bucket must already exist when Terraform initializes the backend.

The non-default workspace state objects are stored under workspace-specific keys, for example:

```text
s3://argotest-terraform-state/env:/test/infra/terraform.tfstate
s3://argotest-terraform-state/env:/dev/infra/terraform.tfstate
s3://argotest-terraform-state/env:/prod/infra/terraform.tfstate
```

MiniStack persistence is important here: if you delete the `ministack-data` Docker volume, you delete the emulated S3 bucket and therefore the remote Terraform state. Do not run `docker compose down -v` unless you intend to reset the lab.

The S3 backend's `use_lockfile` is set to `false` in this local lab. GitHub Actions `concurrency` serializes this workflow's runs, but it does not coordinate manual Terraform commands or other workflows. Avoid running Terraform concurrently against the same state. For real AWS, use a dedicated versioned S3 bucket, IAM least privilege, and S3 native state locking (`use_lockfile = true`).

## Run Terraform manually from your Mac

Start MiniStack first, then export the local credentials:

```bash
docker compose up -d ministack

export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
export AWS_EC2_METADATA_DISABLED=true
```

Create the backend bucket once:

```bash
aws --endpoint-url=http://localhost:4566 \
  s3api head-bucket --bucket argotest-terraform-state \
  >/dev/null 2>&1 || \
aws --endpoint-url=http://localhost:4566 \
  s3api create-bucket --bucket argotest-terraform-state
```

Initialize Terraform and select the TEST workspace:

```bash
cd infra
terraform init
terraform workspace select test || terraform workspace new test
```

Plan and apply:

```bash
terraform plan \
  -var="env=test" \
  -var="vpc_cidr=10.1.0.0/16" \
  -var="subnet_cidr=10.1.1.0/24"

terraform apply \
  -var="env=test" \
  -var="vpc_cidr=10.1.0.0/16" \
  -var="subnet_cidr=10.1.1.0/24"
```

Inspect Terraform state and outputs:

```bash
terraform workspace show
terraform state list
terraform output
```

Inspect resources through MiniStack:

```bash
aws --endpoint-url=http://localhost:4566 ec2 describe-vpcs
aws --endpoint-url=http://localhost:4566 ec2 describe-subnets
aws --endpoint-url=http://localhost:4566 ec2 describe-route-tables
aws --endpoint-url=http://localhost:4566 ec2 describe-instances
aws --endpoint-url=http://localhost:4566 s3 ls
```

## What Terraform creates

| File | Responsibility |
|---|---|
| `versions.tf` | Terraform and AWS provider version constraints |
| `backend.tf` | Remote state in MiniStack's S3-compatible API |
| `providers.tf` | AWS provider credentials, endpoint overrides and default tags |
| `variables.tf` | Environment, region, CIDRs, AMI, instance type and SSH source inputs |
| `locals.tf` | Shared resource name prefix and tags |
| `vpc.tf` | VPC, subnet, Internet Gateway, route table, default route and association |
| `security.tf` | Security group and ingress/egress rules |
| `iam.tf` | EC2 trust role, S3 permissions policy and instance profile |
| `s3.tf` | Application bucket and public-access block |
| `compute.tf` | EC2-shaped instance with security group and instance profile attached |
| `outputs.tf` | IDs and names useful for inspection |

## MiniStack-specific notes and limitations

### API emulation is not a real AWS network

Terraform records AWS-style VPC, subnet, route, security group and EC2 resources in MiniStack. An emulated Internet Gateway does not provide real internet routing, and an emulated EC2 instance is not automatically a running VM with an operating system. MiniStack documents its EC2 API as an emulator; its example `RunInstances` call uses a placeholder AMI ID.

### Persistence

The included Docker Compose configuration persists both general MiniStack state and S3 data. Keep the named volume if you want your emulated AWS resources and Terraform remote state to remain available across container restarts and upgrades.

### Account and region

The Compose file sets the default account to `000000000000` and region to `us-east-1`. The AWS access key `test` maps to the default MiniStack account. Keep the same credentials and region in Terraform provider and backend configuration so Terraform sees the same emulated account and region.

### Real AWS is a separate configuration

Do not point this lab at real AWS by merely changing the endpoint. A real deployment needs a separate backend and provider configuration, real authentication (preferably GitHub OIDC), secured/versioned state storage, state locking, and a review of IAM permissions, network exposure and costs.

## Useful Terraform commands

```bash
terraform fmt -recursive
terraform init
terraform validate
terraform workspace list
terraform workspace show
terraform plan
terraform apply
terraform state list
terraform output
```

## References

- [MiniStack repository and quick start](https://github.com/ministackorg/ministack)
- [MiniStack Terraform integration](https://github.com/ministackorg/ministack#terraform--cdk--pulumi)
- [Terraform S3 backend documentation](https://developer.hashicorp.com/terraform/language/backend/s3)
aaaa