resource "aws_s3_bucket" "app_data" {
  bucket = "${local.name_prefix}-app-data-bucket"

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-app-data-bucket"
  })
}

resource "aws_s3_bucket_public_access_block" "app_data" {
  bucket = aws_s3_bucket.app_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
