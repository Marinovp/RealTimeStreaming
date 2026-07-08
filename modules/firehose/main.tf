locals {
  firehose_name = var.firehose_name != "" ? var.firehose_name : "rt-firehose-${var.environment}"
}

# 1) Firehose trust policy: firehose.amazonaws.com can assume this role
data "aws_iam_policy_document" "firehose_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["firehose.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "firehose_role" {
  name               = "${var.environment}-firehose-role"
  assume_role_policy = data.aws_iam_policy_document.firehose_assume_role.json
}

# 2) Firehose permissions: read from Kinesis, write to S3
data "aws_iam_policy_document" "firehose_permissions" {
  # Kinesis read
  statement {
    actions = [
      "kinesis:DescribeStream",
      "kinesis:GetShardIterator",
      "kinesis:GetRecords"
    ]
    resources = [var.kinesis_stream_arn]
  }

  # S3 write
  statement {
    actions = [
      "s3:AbortMultipartUpload",
      "s3:GetBucketLocation",
      "s3:GetObject",
      "s3:ListBucket",
      "s3:ListBucketMultipartUploads",
      "s3:PutObject"
    ]
    resources = [
      var.data_bucket_arn,
      "${var.data_bucket_arn}/*"
    ]
  }
}

resource "aws_iam_policy" "firehose_policy" {
  name   = "${var.environment}-firehose-policy"
  policy = data.aws_iam_policy_document.firehose_permissions.json
}

resource "aws_iam_role_policy_attachment" "firehose_policy_attach" {
  role       = aws_iam_role.firehose_role.name
  policy_arn = aws_iam_policy.firehose_policy.arn
}

# 3) Firehose delivery stream: Kinesis source -> S3 destination
resource "aws_kinesis_firehose_delivery_stream" "to_s3" {
  name        = local.firehose_name
  destination = "extended_s3"

  kinesis_source_configuration {
    kinesis_stream_arn = var.kinesis_stream_arn
    role_arn           = aws_iam_role.firehose_role.arn
  }

  extended_s3_configuration {
    role_arn   = aws_iam_role.firehose_role.arn
    bucket_arn = var.data_bucket_arn

    prefix             = var.data_bucket_prefix
    buffering_size     = 5
    buffering_interval = 60
    compression_format = "GZIP"

    cloudwatch_logging_options {
      enabled         = true
      log_group_name  = "/aws/kinesisfirehose/${local.firehose_name}"
      log_stream_name = "S3Delivery"
    }
  }
}
