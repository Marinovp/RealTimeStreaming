locals {
  function_name = var.lambda_function_name != "" ? var.lambda_function_name : "rt-producer-${var.environment}"
}

resource "aws_lambda_function" "producer" {
  function_name = local.function_name
  role          = var.lambda_role_arn
  handler       = var.handler
  runtime       = var.runtime

  filename         = var.lambda_zip_path
  source_code_hash = filebase64sha256(var.lambda_zip_path)

  environment {
    variables = {
      ENVIRONMENT         = var.environment
      KINESIS_STREAM_NAME = var.kinesis_stream_name
    }
  }
}
