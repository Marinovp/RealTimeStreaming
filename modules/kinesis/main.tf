## From https://github.com/snowplow-devops/terraform-aws-kinesis-stream/blob/main/main.tf
locals {
  base_tags = {
    Environment = var.environment
    Component   = "kinesis-stream"
  }

  all_tags = merge(local.base_tags, var.tags)
}

resource "aws_kinesis_stream" "stream" {
  name             = var.stream_name
  retention_period = var.retention_period
  encryption_type  = var.encryption_type
  kms_key_id       = var.kms_key_id

  stream_mode_details {
    stream_mode = var.stream_mode
  }

  # Only required when PROVISIONED stream mode is used
  shard_count = var.stream_mode == "PROVISIONED" ? var.shard_count : null

  tags = local.all_tags
}
