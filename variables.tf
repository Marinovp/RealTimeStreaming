variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "aws_profile" {
  type        = string
  description = "Local AWS CLI profile used for credentials"
  default     = "dataengineering"
}


variable "kinesis_stream_arn" {
  type    = string
  default = "arn:aws:kinesis:us-east-1:123456789012:stream/dummy-stream"
}
