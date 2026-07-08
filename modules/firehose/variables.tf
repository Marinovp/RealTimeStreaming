variable "environment" {
  type = string
}

variable "kinesis_stream_arn" {
  type = string
}

variable "data_bucket_arn" {
  type = string
}

variable "data_bucket_prefix" {
  type    = string
  default = "data/"
}

variable "error_bucket_arn" {
  type    = string
  default = ""
}

variable "error_bucket_prefix" {
  type    = string
  default = "error/"
}

variable "firehose_name" {
  type    = string
  default = ""
}
