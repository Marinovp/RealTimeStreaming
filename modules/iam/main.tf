# 1) Trust policy: Lambda can assume this role
data "aws_iam_policy_document" "realtime-lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

# 2) Lambda execution role with that trust policy
resource "aws_iam_role" "realtime-lambda_execution_role" {
  name               = "${var.environment}-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.realtime-lambda_assume_role.json
}

# 3) AWS managed policy for CloudWatch Logs (basic execution)
data "aws_iam_policy" "realtime-lambda_basic_execution" {
  arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy_attachment" "realtime-lambda_basic_execution_attach" {
  role       = aws_iam_role.realtime-lambda_execution_role.name
  policy_arn = data.aws_iam_policy.realtime-lambda_basic_execution.arn
}

# 4) Custom permissions for Kinesis and S3
data "aws_iam_policy_document" "realtime-lambda_kinesis_s3_permissions" {
  # Kinesis: allow Lambda to put records into ONE stream
  statement {
    actions   = ["kinesis:PutRecord", "kinesis:PutRecords"]
    resources = [var.kinesis_stream_arn]
  }

  # S3: allow Lambda to put objects into ONE bucket
  statement {
    actions   = ["s3:PutObject"]
    resources = ["${var.s3_bucket_arn}/*"]
  }
}

resource "aws_iam_policy" "realtime-lambda_kinesis_s3_policy" {
  name   = "${var.environment}-lambda-kinesis-s3-policy"
  policy = data.aws_iam_policy_document.realtime-lambda_kinesis_s3_permissions.json
}

resource "aws_iam_role_policy_attachment" "realtime-lambda_kinesis_s3_attach" {
  role       = aws_iam_role.realtime-lambda_execution_role.name
  policy_arn = aws_iam_policy.realtime-lambda_kinesis_s3_policy.arn
}
