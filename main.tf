terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.53.0"
    }
  }
}

module "iam" {
  source             = "./modules/iam"
  environment        = var.environment
  kinesis_stream_arn = module.kinesis.stream_arn
  s3_bucket_arn      = module.s3.data_bucket_arn
}

module "s3" {
  source      = "./modules/s3"
  environment = var.environment
}

module "kinesis" {
  source      = "./modules/kinesis"
  environment = var.environment
  stream_name = "rt-stream-${var.environment}"
  # shard_count = module.kinesis.stream_shard_count
}


module "firehose" {
  source             = "./modules/firehose"
  environment        = var.environment
  kinesis_stream_arn = module.kinesis.stream_arn
  data_bucket_arn    = module.s3.data_bucket_arn
  data_bucket_prefix = "raw/"
  firehose_name      = "rt-firehose-${var.environment}"
  # Later: error_bucket_arn = module.s3.error_bucket_arn, error_bucket_prefix = "errors/"
}

module "lambda_producer" {
  source               = "./modules/lambda_producer"
  environment          = var.environment
  lambda_role_arn      = module.iam.lambda_execution_role_arn
  kinesis_stream_name  = module.kinesis.stream_name
  lambda_zip_path      = "${path.module}/lambda/producer.zip"
  lambda_function_name = "rt-producer-${var.environment}"

}


module "api_gateway" {
  source = "./modules/api_gateway"

  environment       = var.environment
  lambda_arn        = module.lambda_producer.function_arn
  lambda_invoke_arn = module.lambda_producer.invoke_arn
  api_name          = "rt-api-${var.environment}"
}
