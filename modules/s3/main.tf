## Create S3 buckets for real-time data and error storage
resource "aws_s3_bucket" "realtime-data-bucket" {
  bucket = "${var.environment}-realtime-data-bucket"
}

## Crete Key (folder) inside the data bucket to store the data files
resource "aws_s3_object" "realtime-data" {
  bucket       = aws_s3_bucket.realtime-data-bucket.bucket
  key          = "data/"
  content_type = "application/x-directory"
}

resource "aws_s3_bucket" "realtime-error-bucket" {
  bucket = "${var.environment}-realtime-error-bucket"
}

resource "aws_s3_object" "realtime-error" {
  bucket       = aws_s3_bucket.realtime-error-bucket.bucket
  key          = "error/"
  content_type = "application/x-directory"
}


