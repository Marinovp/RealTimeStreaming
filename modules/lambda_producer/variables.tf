variable "environment" {
  type = string
}

variable "lambda_role_arn" {
  type = string
}

variable "kinesis_stream_name" {
  type = string
}

variable "lambda_zip_path" {
  type = string
}

variable "lambda_function_name" {
  type    = string
  default = ""
}

variable "runtime" {
  type    = string
  default = "python3.11"
}

variable "handler" {
  type    = string
  default = "app.lambda_handler"
}
