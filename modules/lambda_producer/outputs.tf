output "function_name" {
  value = aws_lambda_function.producer.function_name
}

output "function_arn" {
  value = aws_lambda_function.producer.arn
}

output "invoke_arn" {
  value = aws_lambda_function.producer.invoke_arn
}
