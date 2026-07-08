locals {
  api_name = var.api_name != "" ? var.api_name : "rt-api-${var.environment}"
}

# 1) Create HTTP API
resource "aws_apigatewayv2_api" "http_api" {
  name          = local.api_name
  protocol_type = "HTTP"
}

# 2) Integrate API with Lambda (proxy integration)
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id           = aws_apigatewayv2_api.http_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = var.lambda_invoke_arn

  integration_method     = "POST"
  payload_format_version = "2.0"
}

# 3) Route: POST /events -> Lambda integration
resource "aws_apigatewayv2_route" "post_events" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "POST /events"

  target = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# 4) Default stage (auto-deploy)
resource "aws_apigatewayv2_stage" "default" {
  api_id = aws_apigatewayv2_api.http_api.id
  name   = "$default"

  auto_deploy = true
}

# 5) Allow API Gateway to invoke Lambda
resource "aws_lambda_permission" "apigw_invoke_lambda" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_arn
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}
