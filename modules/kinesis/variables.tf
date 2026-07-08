variable "environment" {
  type = string
}

variable "stream_name" {
  type = string
}

variable "shard_count" {
  type    = number
  default = 1
}

variable "retention_period" {
  type    = number
  default = 24 # hours
}

variable "stream_mode" {
  type    = string
  default = "PROVISIONED" ## ON_DEMAND or PROVISIONED
}

variable "encryption_type" {
  type    = string
  default = "KMS" ## KMS or NONE
}

variable "kms_key_id" {
  type    = string
  default = "alias/aws/kinesis" # AWS-managed Kinesis key
}

variable "shard_level_metrics" {
  type    = list(string)
  default = ["IncomingBytes", "OutgoingBytes"]
}

variable "tags" {
  type    = map(string)
  default = {}
}
