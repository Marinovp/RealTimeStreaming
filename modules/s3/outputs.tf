output "data_bucket_arn" {
  value = aws_s3_bucket.realtime-data-bucket.arn
}

output "error_bucket_arn" {
  value = aws_s3_bucket.realtime-error-bucket.arn
}

output "data_bucket_name" {
  value = aws_s3_bucket.realtime-data-bucket.bucket
}

output "error_bucket_name" {
  value = aws_s3_bucket.realtime-error-bucket.bucket
}
