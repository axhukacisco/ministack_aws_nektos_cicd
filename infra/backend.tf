# MiniStack S3 backend.
# The state bucket is created by the GitHub Actions workflow before terraform init.
# Non-default workspace state paths are:
# env:/test/infra/terraform.tfstate
# env:/dev/infra/terraform.tfstate
# env:/prod/infra/terraform.tfstate
#
# This backend is for the local MiniStack lab only. For real AWS, use a secured
# S3 bucket, bucket versioning, IAM least privilege, and state locking.

terraform {
  backend "s3" {
    bucket = "argotest-terraform-state"
    key    = "infra/terraform.tfstate"
    region = "us-east-1"

    access_key = "test"
    secret_key = "test"

    endpoints = {
      s3 = "http://localhost:4566"
    }

    use_path_style              = true
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_metadata_api_check     = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true

    # Keep disabled for maximum compatibility with local S3 emulators such as MiniStack.
    # GitHub Actions concurrency serializes this workflow. Enable S3 lockfiles
    # only after verifying conditional-write support in your MiniStack version.
    use_lockfile = false
  }
}
