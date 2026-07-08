## Real Time Streaming Project
Objective

The objective of this project is to create a real-time data streaming pipeline that captures, processes, and stores data using AWS services and Snowflake. The pipeline will simulate data ingestion via Postman, process it through AWS services (API Gateway, Lambda, Kinesis, Firehose, and S3), and utilize Snowflake features such as Snowpipe for seamless data integration into the Snowflake environment.

![alt text](image.png)

## Architecture Overview
### Data Ingestion

Simulate data generation using Postman to send HTTP POST requests to AWS API Gateway.

### Data Processing

API Gateway acts as the entry point for the data, validating and routing the incoming requests.

API Gateway triggers an AWS Lambda function, which processes the data by checking if the format of the data is as expected and forwards it to Amazon Kinesis else write the incorrect data to error bucket

### Data Streaming and Storage

Amazon Kinesis Data Streams captures the real-time stream of data.
![alt text](image-1.png)

Kinesis Firehose delivers the data from the stream to an S3 data bucket for long-term storage in a structured format JSON
![alt text](image-2.png)

![alt text](image-3.png)
### Snowflake Integration

Use Snowpipe, Snowflake’s data ingestion feature, to continuously ingest data from the S3 bucket into Snowflake tables.

### Lambda error patters using cloudwatch
https://aws.amazon.com/blogs/mt/get-notified-specific-lambda-function-error-patterns-using-cloudwatch/ 


## Deployment Steps
1. Setup an IAM role and policy : Create an AWS IAM policy which will be used by APU gateway and lambda to write the data to the respective AWS services

2. Provision S3 Bucket: Create two S3 buckets(data and error) and define folder structures for data storage.

3. Configure Kinesis Stream: Set up Kinesis Data Streams and Firehose for data streaming and delivery.

4. Create Lambda Function: Write and deploy a Lambda function to process the incoming data to check the format of the data and process them accordingly to Kinesis or S3 error bucket

5. Set up API Gateway: Configure an endpoint to accept HTTP POST requests.

6. Enable Snowpipe in Snowflake: Configure Snowpipe to monitor the S3 bucket and ingest data automatically.

7. Test with Postman: Simulate data ingestion by sending test payloads via Postman.

8. Validate Data Flow: Ensure the data flows through all components and is queryable in Snowflake.



# Additional Info
# Real-Time Streaming Pipeline: AWS → S3 → Snowflake (Terraform)

This project implements a small, production-style real-time data pipeline on AWS and Snowflake using Terraform. It demonstrates how to take JSON events from an HTTP client (Postman), stream them through AWS, land them in S3, and expose them to Snowflake via an external stage and Snowpipe.

**High-level flow:**

Postman → API Gateway → Lambda (producer) → Kinesis Data Stream → Kinesis Firehose → S3 (data + error buckets) → Snowflake (external stage + Snowpipe)

The focus is on:

- Clear Terraform modularization
- Least-privilege IAM
- End-to-end observability

---

## Architecture Overview

### Ingestion (API Layer)

- **API Gateway HTTP API (v2)** exposes a `POST /events` endpoint.
- **AWS Lambda (producer)** is integrated via AWS_PROXY, receiving API Gateway proxy events.
- Designed to be easily testable from **Postman**.

### Streaming Layer

- **AWS Lambda (Python)**:
  - Parses API Gateway proxy events.
  - Performs simple validation.
  - Sends valid JSON records to an **Amazon Kinesis Data Stream** using `PutRecord`.

- **Kinesis Data Stream**:
  - Runs in **PROVISIONED** mode.
  - Configurable:
    - `shard_count` (default: 1) to control capacity and cost.
    - `retention_period` and encryption with KMS.

### Delivery Layer (Firehose → S3)

- **Kinesis Data Firehose delivery stream**:
  - **Source**: Kinesis Data Stream.
  - **Destination**: S3 data bucket.
  - Uses `extended_s3_configuration`:
    - `bucket_arn` pointing to the data bucket.
    - `prefix` (e.g. `raw/`) for organizing delivered data.
    - `buffering_size` and `buffering_interval` for batching.
    - `compression_format = "GZIP"`.
    - CloudWatch logging for debugging and monitoring.

### Storage Layer (S3 Buckets)

- **Data bucket**:
  - Main destination for successful events delivered by Firehose.
  - Uses key prefixes (e.g. `raw/`) to support partitioning strategies for Snowflake.

- **Error bucket**:
  - Dedicated bucket for invalid/rejected events.
  - Lambda writes error records directly to this bucket under an `error/` prefix.
  - Enables easy inspection and replay of problematic events.

### Analytics Layer (Snowflake)

- **Snowflake external stage**:
  - Points at the S3 data bucket.
  - Uses a **Snowflake storage integration** wired to an AWS IAM role to securely access S3.
- **Snowpipe** (work in progress) will:
  - Automatically load new data files from S3 into Snowflake tables.
- Work includes:
  - Configuring the IAM role trust policy to allow Snowflake to assume the role via `sts:AssumeRole`.
  - Ensuring the storage integration and external stage are aligned with Snowflake’s S3 integration guidelines.

---

## Terraform Modules

The infrastructure is organized into reusable Terraform modules for clarity and reuse.

### `modules/s3`

- Creates two S3 buckets:
  - **Data bucket** for successful events from Firehose.
  - **Error bucket** for invalid events from Lambda.
- Exposes:
  - `data_bucket_arn`, `data_bucket_name`
  - `error_bucket_arn`, `error_bucket_name`
- Uses S3 key prefixes (e.g. `raw/`, `error/`) to emulate folder structures.

### `modules/iam`

- **Lambda execution role**:
  - Trust policy:
    - Allows `lambda.amazonaws.com` to assume the role (`sts:AssumeRole`).
  - Permissions:
    - AWS managed `AWSLambdaBasicExecutionRole` (CloudWatch Logs).
    - Custom policy granting:
      - `kinesis:PutRecord` / `kinesis:PutRecords` on a specific Kinesis stream ARN.
      - `s3:PutObject` on a specific S3 bucket/prefix (data bucket).
- Emphasis:
  - Clear separation of **trust policies** (who can assume a role) and **permission policies** (what the role can do).
  - Least-privilege access for Lambda and other components.

### `modules/kinesis`

- Provisioned **Amazon Kinesis Data Stream**:
  - Configurable:
    - `stream_name`
    - `stream_mode` (`PROVISIONED` or `ON_DEMAND`)
    - `shard_count` (default: 1)
    - `retention_period` (hours)
    - `encryption_type` and `kms_key_id`
    - `shard_level_metrics` for monitoring
- Outputs:
  - `stream_arn`
  - `stream_name`

### `modules/firehose`

- **Kinesis Data Firehose delivery stream**:
  - `kinesis_source_configuration`:
    - Points to the Kinesis Data Stream.
    - Uses a dedicated Firehose IAM role.
  - `extended_s3_configuration`:
    - Sends data to the S3 data bucket.
    - Configurable prefix (e.g. `raw/`).
    - Buffering, compression, and CloudWatch logging configured.

- **Firehose IAM role**:
  - Trust policy:
    - Allows `firehose.amazonaws.com` to assume the role.
  - Permissions:
    - Read from the Kinesis stream (`DescribeStream`, `GetShardIterator`, `GetRecords`).
    - Write to the S3 data bucket (appropriate `s3:*` actions scoped to the bucket and objects).

### `modules/lambda_producer`

- **AWS Lambda function**:
  - Deploys a pre-built zip (e.g. `lambda/producer.zip`).
  - Runtime: Python 3.x (e.g. `python3.11`).
  - Handler: `app.lambda_handler`.
  - Environment variables:
    - `ENVIRONMENT`
    - `KINESIS_STREAM_NAME`
  - Integrates with:
    - The Lambda execution role from `modules/iam`.
    - The Kinesis stream from `modules/kinesis`.

- **Lambda business logic**:
  - Expects an API Gateway proxy event:
    - `data = json.loads(event["body"])`.
  - Routing logic:
    - If `data["Id"]` is missing, `None`, or empty:
      - Writes the record to the **error S3 bucket** under `error/error_<timestamp>.json`.
      - Returns a 200 response indicating error data was staged.
    - Otherwise:
      - Sends the record to Kinesis via `put_record`.
      - Returns a 200 response indicating success.
  - On error:
    - Logs to CloudWatch.
    - Returns a 500 response with error details.

### `modules/api_gateway`

- **API Gateway HTTP API (v2)**:
  - `aws_apigatewayv2_api` with `protocol_type = "HTTP"`.
  - `aws_apigatewayv2_integration`:
    - AWS_PROXY integration wired to the Lambda producer’s `invoke_arn`.
    - `payload_format_version = "2.0"`.
  - Route:
    - `POST /events` mapped to the Lambda integration.
  - Stage:
    - `$default` stage with `auto_deploy = true`.

- **Lambda permission**:
  - `aws_lambda_permission` that:
    - Grants `apigateway.amazonaws.com` permission to invoke the Lambda function.
    - Scopes access via the API’s `execution_arn`.

- Output:
  - `api_endpoint` (base URL) so the full endpoint is `POST {api_endpoint}/events`.

---

## Testing and Usage

### 1. Terraform Setup

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

Ensure:

- AWS credentials are configured (e.g., via `~/.aws/credentials`).
- `.terraform.lock.hcl` is committed to version control to pin provider versions.

### 2. Manual Lambda Testing

Create `event.json` with an API Gateway-style event:

```json
{
  "body": "{\"Id\": 123, \"message\": \"hello-from-cli\", \"source\": \"manual-test\"}"
}
```

Invoke the Lambda:

```bash
aws lambda invoke \
  --function-name <your-lambda-name> \
  --payload file://event.json \
  --profile <your-aws-profile> \
  --region <your-region> \
  output.json
``` 

Check:

- CloudWatch Logs for Lambda execution logs.
- S3 data bucket for new GZIP files (via Firehose).
- S3 error bucket for error files if you send `Id` as empty.

### 3. Testing with Postman

1. Get the API endpoint from Terraform output:
   - `module.api_gateway.api_endpoint`
2. In Postman:
   - Method: `POST`
   - URL: `{api_endpoint}/events`
   - Headers:
     - `Content-Type: application/json`
   - Body (JSON):

```json
{
  "Id": 123,
  "message": "hello-from-postman",
  "source": "api-gateway"
}
```

Expected:

- Lambda parses the event, validates `Id`, and sends to Kinesis.
- Firehose delivers to S3 (data bucket).
- Snowflake (once configured) can see files via the external stage.

---

## Snowflake Integration (Work in Progress)

- External stage pointing at the S3 data bucket.
- Storage integration configured with:
  - An AWS IAM role that Snowflake can assume via `sts:AssumeRole`.
  - Proper trust policy with Snowflake’s AWS account and external ID.
- Snowpipe will be added to automatically load new S3 files into Snowflake tables.

---

## Future Enhancements

- Time-based S3 prefixes (e.g. `raw/year=!{timestamp:yyyy}/month=!{timestamp:MM}/...`) for better partitioning.
- Parameterizing stream names, prefixes, and error-handling strategies per environment.
- Adding Snowpipe and external tables in Terraform for fully automated Snowflake ingestion.
- Enhanced validation and schema enforcement in the Lambda producer.


## How to Run This Project

### 1. Prerequisites

- Terraform installed (v1.0+ recommended)
- AWS account and credentials configured (e.g. via `~/.aws/credentials`)
- Snowflake account (for external stage/Snowpipe, optional at first)
- Python 3.x (if you want to modify/rebuild the Lambda code)

### 2. Clone and configure

```bash
git clone <this-repo-url>
cd <this-repo-folder>
```

Update the main variables (e.g. `environment`, AWS region) in `variables.tf` or `terraform.tfvars` as needed.

### 3. Package the Lambda function

If you change the Lambda code:

```bash
cd lambda
zip producer.zip app.py
cd ..
```

Make sure `lambda/producer.zip` exists (Terraform points to this file).

### 4. Deploy with Terraform

From the root of the project:

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

Terraform will:

- Create S3 data and error buckets
- Create IAM roles and policies
- Provision Kinesis, Firehose, Lambda, and API Gateway

Note the outputs, especially:

- `module.api_gateway.api_endpoint`
- `module.lambda_producer.function_name`

### 5. Test the pipeline with Postman

1. Copy the API endpoint from Terraform output, e.g.:

   ```text
   https://<api-id>.execute-api.<region>.amazonaws.com
   ```

2. In Postman:

   - Method: `POST`
   - URL: `{api_endpoint}/events`
   - Headers:
     - `Content-Type: application/json`
   - Body (raw JSON):

   ```json
   {
     "Id": 123,
     "message": "hello-from-postman",
     "source": "api-gateway"
   }
   ```

3. Verify:

   - Lambda succeeds (check CloudWatch Logs).
   - Files appear in the **data S3 bucket** under the configured prefix (e.g. `raw/`).
   - If you send `Id` as empty, error records appear in the **error S3 bucket**.

### 6. (Optional) Connect Snowflake

- Create a Snowflake storage integration pointing to your S3 data bucket.
- Create an external stage using that integration.
- Use `LIST @<stage_name>` and `COPY INTO` or Snowpipe to load data.
