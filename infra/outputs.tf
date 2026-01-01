output "api_url" {
  value = aws_apigatewayv2_stage.prod.invoke_url
}

output "event_bus_name" {
  value = aws_cloudwatch_event_bus.bus.name
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.reviews.name
}

output "notify_queue_url" {
  value = aws_sqs_queue.notify_queue.id
}

output "dashboard_name" {
  value = aws_cloudwatch_dashboard.dashboard.dashboard_name
}

output "sns_topic_arn" {
  value = aws_sns_topic.alarms.arn
}
