terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0" }
  }
}

provider "aws" {
  region = var.region
}

locals {
  name_prefix = var.project
}

# -----------------------
# DynamoDB
# -----------------------
resource "aws_dynamodb_table" "reviews" {
  name         = "${local.name_prefix}-reviews"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "requestId"

  attribute {
    name = "requestId"
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }
}

# -----------------------
# EventBridge + SQS
# -----------------------
resource "aws_cloudwatch_event_bus" "bus" {
  name = var.event_bus_name
}

resource "aws_sqs_queue" "notify_dlq" {
  name = "${local.name_prefix}-notify-dlq"
}

resource "aws_sqs_queue" "notify_queue" {
  name = "${local.name_prefix}-notify-queue"
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.notify_dlq.arn
    maxReceiveCount     = 5
  })
}

resource "aws_cloudwatch_event_rule" "review_completed_rule" {
  name           = "${local.name_prefix}-review-completed"
  event_bus_name = aws_cloudwatch_event_bus.bus.name
  event_pattern  = jsonencode({
    "source": [var.event_source],
    "detail-type": ["driver.review.completed"]
  })
}

resource "aws_cloudwatch_event_target" "to_notify_queue" {
  rule           = aws_cloudwatch_event_rule.review_completed_rule.name
  event_bus_name = aws_cloudwatch_event_bus.bus.name
  arn            = aws_sqs_queue.notify_queue.arn
}

data "aws_iam_policy_document" "notify_queue_policy" {
  statement {
    sid     = "AllowEventBridgeSendMessage"
    effect  = "Allow"
    actions = ["sqs:SendMessage"]
    resources = [aws_sqs_queue.notify_queue.arn]

    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }

    condition {
      test     = "ArnEquals"
      variable = "aws:SourceArn"
      values   = [aws_cloudwatch_event_rule.review_completed_rule.arn]
    }
  }
}

resource "aws_sqs_queue_policy" "notify_queue_policy" {
  queue_url = aws_sqs_queue.notify_queue.id
  policy    = data.aws_iam_policy_document.notify_queue_policy.json
}

# -----------------------
# Build artifacts (archive_file)
# -----------------------
data "archive_file" "ingest_zip" {
  type        = "zip"
  source_file = "${path.module}
data "archive_file" "getReview_zip" {
  type        = "zip"
  source_file = "${path.module}/../dist/handlers/getReview.js"
  output_path = "${path.module}/.build/getReview.zip"
}
/../dist/handlers/ingest.js"
  output_path = "${path.module}/.build/ingest.zip"
}
data "archive_file" "validate_zip" {
  type        = "zip"
  source_file = "${path.module}/../dist/handlers/validate.js"
  output_path = "${path.module}/.build/validate.zip"
}
data "archive_file" "evaluate_zip" {
  type        = "zip"
  source_file = "${path.module}/../dist/handlers/evaluate.js"
  output_path = "${path.module}/.build/evaluate.zip"
}
data "archive_file" "persist_zip" {
  type        = "zip"
  source_file = "${path.module}/../dist/handlers/persistResult.js"
  output_path = "${path.module}/.build/persist.zip"
}
data "archive_file" "publish_zip" {
  type        = "zip"
  source_file = "${path.module}/../dist/handlers/publishEvent.js"
  output_path = "${path.module}/.build/publish.zip"
}
data "archive_file" "notify_zip" {
  type        = "zip"
  source_file = "${path.module}/../dist/handlers/notifyWorker.js"
  output_path = "${path.module}/.build/notify.zip"
}

# -----------------------
# IAM Roles
# -----------------------
data "aws_iam_policy_document" "lambda_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals { type = "Service" identifiers = ["lambda.amazonaws.com"] }
  }
}

resource "aws_iam_role" "lambda_role" {
  name               = "${local.name_prefix}-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume.json
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn  = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "aws_iam_policy_document" "lambda_inline" {
  statement {
    actions = [
      "dynamodb:PutItem","dynamodb:UpdateItem","dynamodb:GetItem",
      "events:PutEvents",
      "states:StartExecution"
    ]
    resources = ["*"]
  }
  statement {
    actions = ["sqs:ReceiveMessage","sqs:DeleteMessage","sqs:GetQueueAttributes","sqs:ChangeMessageVisibility"]
    resources = [aws_sqs_queue.notify_queue.arn]
  }
}

resource "aws_iam_role_policy" "lambda_inline" {
  name = "${local.name_prefix}-lambda-inline"
  role = aws_iam_role.lambda_role.id
  policy = data.aws_iam_policy_document.lambda_inline.json
}

# Step Functions role
data "aws_iam_policy_document" "sfn_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals { type = "Service" identifiers = ["states.amazonaws.com"] }
  }
}

resource "aws_iam_role" "sfn_role" {
  name               = "${local.name_prefix}-sfn-role"
  assume_role_policy = data.aws_iam_policy_document.sfn_assume.json
}

data "aws_iam_policy_document" "sfn_inline" {
  statement {
    actions = ["lambda:InvokeFunction"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "sfn_inline" {
  name = "${local.name_prefix}-sfn-inline"
  role = aws_iam_role.sfn_role.id
  policy = data.aws_iam_policy_document.sfn_inline.json
}

# -----------------------
# Lambda Functions
# -----------------------
resource "aws_lambda_function" "ingest" {
  function_name = "${local.name_prefix}
resource "aws_lambda_function" "getReview" {
  function_name = "${local.name_prefix}-get-review"
  role          = aws_iam_role.lambda_role.arn
  handler       = "getReview.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.getReview_zip.output_path
  source_code_hash = data.archive_file.getReview_zip.output_base64sha256

  environment {
    variables = {
      AWS_REGION     = var.region
      DDB_TABLE_NAME = aws_dynamodb_table.reviews.name
    }
  }
}
-ingest"
  role          = aws_iam_role.lambda_role.arn
  handler       = "ingest.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.ingest_zip.output_path
  source_code_hash = data.archive_file.ingest_zip.output_base64sha256

  environment {
    variables = {
      AWS_REGION        = var.region
      DDB_TABLE_NAME    = aws_dynamodb_table.reviews.name
      EVENT_BUS_NAME    = aws_cloudwatch_event_bus.bus.name
      EVENT_SOURCE      = var.event_source
      STATE_MACHINE_ARN = aws_sfn_state_machine.review_flow.arn
    }
  }
}

resource "aws_lambda_function" "validate" {
  function_name = "${local.name_prefix}-validate"
  role          = aws_iam_role.lambda_role.arn
  handler       = "validate.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.validate_zip.output_path
  source_code_hash = data.archive_file.validate_zip.output_base64sha256

  environment { variables = { AWS_REGION=var.region, DDB_TABLE_NAME=aws_dynamodb_table.reviews.name } }
}

resource "aws_lambda_function" "evaluate" {
  function_name = "${local.name_prefix}-evaluate"
  role          = aws_iam_role.lambda_role.arn
  handler       = "evaluate.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.evaluate_zip.output_path
  source_code_hash = data.archive_file.evaluate_zip.output_base64sha256
}

resource "aws_lambda_function" "persist" {
  function_name = "${local.name_prefix}-persist"
  role          = aws_iam_role.lambda_role.arn
  handler       = "persistResult.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.persist_zip.output_path
  source_code_hash = data.archive_file.persist_zip.output_base64sha256

  environment { variables = { AWS_REGION=var.region, DDB_TABLE_NAME=aws_dynamodb_table.reviews.name } }
}

resource "aws_lambda_function" "publish" {
  function_name = "${local.name_prefix}-publish"
  role          = aws_iam_role.lambda_role.arn
  handler       = "publishEvent.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.publish_zip.output_path
  source_code_hash = data.archive_file.publish_zip.output_base64sha256

  environment { variables = { AWS_REGION=var.region, EVENT_BUS_NAME=aws_cloudwatch_event_bus.bus.name, EVENT_SOURCE=var.event_source } }
}

resource "aws_lambda_function" "notify" {
  function_name = "${local.name_prefix}-notify-worker"
  role          = aws_iam_role.lambda_role.arn
  handler       = "notifyWorker.handler"
  runtime       = "nodejs20.x"
  filename      = data.archive_file.notify_zip.output_path
  source_code_hash = data.archive_file.notify_zip.output_base64sha256
}

# SQS trigger for notify worker
resource "aws_lambda_event_source_mapping" "notify_mapping" {
  event_source_arn = aws_sqs_queue.notify_queue.arn
  function_name    = aws_lambda_function.notify.arn
  batch_size       = 10
  enabled          = true
}

# -----------------------
# Step Functions State Machine
# -----------------------
resource "aws_sfn_state_machine" "review_flow" {
  name     = "${local.name_prefix}-review-flow"
  role_arn = aws_iam_role.sfn_role.arn

  definition = jsonencode({
  Comment = "Kada review workflow (mais fiel: validação -> decisão -> persistência -> evento)"
  StartAt = "Validate"
  States = {
    Validate = {
      Type = "Task"
      Resource = aws_lambda_function.validate.arn
      Next = "IsManualReview"
    }

    IsManualReview = {
      Type = "Choice"
      Choices = [
        { Variable = "$.status", StringEquals = "NEEDS_MANUAL_REVIEW", Next = "PersistResult" }
      ]
      Default = "Evaluate"
    }

    Evaluate = {
      Type = "Task"
      Resource = aws_lambda_function.evaluate.arn
      Next = "PersistResult"
    }

    PersistResult = {
      Type = "Task"
      Resource = aws_lambda_function.persist.arn
      Next = "PublishEvent"
    }

    PublishEvent = {
      Type = "Task"
      Resource = aws_lambda_function.publish.arn
      End = true
    }
  }
})
}

# -----------------------
# API Gateway HTTP API -> Lambda
# -----------------------
resource "aws_apigatewayv2_api" "api" {
  name          = "${local.name_prefix}-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "ingest_integration" {
  api_id           = aws_apigatewayv2_api.api.id
  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.ingest.invoke_arn
  payload_format_version = "2.0"
}


resource "aws_apigatewayv2_integration" "get_review_integration" {
  api_id           = aws_apigatewayv2_api.api.id
  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.getReview.invoke_arn
  payload_format_version = "2.0"
}
resource "aws_apigatewayv2_route" "post_reviews" {
  api_id    = aws_apigatewayv2_api.api.id
  route_key = "POST /reviews"
  target    = "integrations/${aws_apigatewayv2_integration.ingest_integration.id}
resource "aws_apigatewayv2_route" "get_review" {
  api_id    = aws_apigatewayv2_api.api.id
  route_key = "GET /reviews/{requestId}"
  target    = "integrations/${aws_apigatewayv2_integration.get_review_integration.id}"
}
"
}

resource "aws_apigatewayv2_stage" "prod" {
  api_id      = aws_apigatewayv2_api.api.id
  name        = "prod"
  auto_deploy = true
}

resource "aws_lambda_permission" "allow_apigw" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingest.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.api.execution_arn}
resource "aws_lambda_permission" "allow_apigw_get" {
  statement_id  = "AllowAPIGatewayInvokeGet"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.getReview.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.api.execution_arn}/*/*"
}
/*/*"
}

# -----------------------
# CloudWatch Dashboard + Alarms
# -----------------------
resource "aws_sns_topic" "alarms" {
  name = "${local.name_prefix}-alarms"
}

# Opcional: crie subscriptions (email, SMS, HTTPS, etc.) após o deploy.
# Exemplo (email):
# resource "aws_sns_topic_subscription" "email" {
#   topic_arn = aws_sns_topic.alarms.arn
#   protocol  = "email"
#   endpoint  = "seu-email@dominio.com"
# }

resource "aws_cloudwatch_dashboard" "dashboard" {
  dashboard_name = "${local.name_prefix}-ops"
  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric",
        x = 0, y = 0, width = 12, height = 6,
        properties = {
          metrics = [
            ["AWS/Lambda","Invocations","FunctionName",aws_lambda_function.ingest.function_name],
            ["AWS/Lambda","Errors","FunctionName",aws_lambda_function.ingest.function_name],
            ["AWS/Lambda","Duration","FunctionName",aws_lambda_function.ingest.function_name]
          ],
          period = 300,
          stat = "Sum",
          title = "Lambda Ingest - Invocations/Errors/Duration"
        }
      },
      {
        type = "metric",
        x = 12, y = 0, width = 12, height = 6,
        properties = {
          metrics = [
            ["AWS/Lambda","Invocations","FunctionName",aws_lambda_function.getReview.function_name],
            ["AWS/Lambda","Errors","FunctionName",aws_lambda_function.getReview.function_name],
            ["AWS/Lambda","Duration","FunctionName",aws_lambda_function.getReview.function_name]
          ],
          period = 300,
          stat = "Sum",
          title = "Lambda GET Review - Invocations/Errors/Duration"
        }
      },
      {
        type = "metric",
        x = 0, y = 6, width = 12, height = 6,
        properties = {
          metrics = [
            ["AWS/States","ExecutionsFailed","StateMachineArn",aws_sfn_state_machine.review_flow.arn],
            ["AWS/States","ExecutionsSucceeded","StateMachineArn",aws_sfn_state_machine.review_flow.arn],
            ["AWS/States","ExecutionTime","StateMachineArn",aws_sfn_state_machine.review_flow.arn]
          ],
          period = 300,
          stat = "Sum",
          title = "Step Functions - Success/Failed/ExecutionTime"
        }
      },
      {
        type = "metric",
        x = 12, y = 6, width = 12, height = 6,
        properties = {
          metrics = [
            ["AWS/SQS","ApproximateNumberOfMessagesVisible","QueueName",aws_sqs_queue.notify_queue.name],
            ["AWS/SQS","ApproximateAgeOfOldestMessage","QueueName",aws_sqs_queue.notify_queue.name],
            ["AWS/SQS","NumberOfMessagesSent","QueueName",aws_sqs_queue.notify_queue.name]
          ],
          period = 300,
          stat = "Sum",
          title = "SQS Notify Queue - Depth/Age/Sent"
        }
      },
      {
        type = "metric",
        x = 0, y = 12, width = 12, height = 6,
        properties = {
          metrics = [
            ["AWS/DynamoDB","SuccessfulRequestLatency","TableName",aws_dynamodb_table.reviews.name],
            ["AWS/DynamoDB","ThrottledRequests","TableName",aws_dynamodb_table.reviews.name],
            ["AWS/DynamoDB","ReturnedItemCount","TableName",aws_dynamodb_table.reviews.name]
          ],
          period = 300,
          stat = "Sum",
          title = "DynamoDB Reviews - Latency/Throttles/ReturnedItems"
        }
      },
      {
        type = "metric",
        x = 12, y = 12, width = 12, height = 6,
        properties = {
          metrics = [
            ["AWS/ApiGateway","4xx","ApiId",aws_apigatewayv2_api.api.id,"Stage",aws_apigatewayv2_stage.prod.name],
            ["AWS/ApiGateway","5xx","ApiId",aws_apigatewayv2_api.api.id,"Stage",aws_apigatewayv2_stage.prod.name],
            ["AWS/ApiGateway","Latency","ApiId",aws_apigatewayv2_api.api.id,"Stage",aws_apigatewayv2_stage.prod.name]
          ],
          period = 300,
          stat = "Sum",
          title = "API Gateway - 4xx/5xx/Latency"
        }
      }
    ]
  })
}


resource "aws_cloudwatch_metric_alarm" "ingest_errors" {
  alarm_name          = "${local.name_prefix}-ingest-errors"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "Errors"
  namespace           = "AWS/Lambda"
  period              = 300
  statistic           = "Sum"
  threshold           = var.lambda_error_threshold
  alarm_description   = "Lambda ingest errors detected"
  dimensions = { FunctionName = aws_lambda_function.ingest.function_name }
  alarm_actions = [aws_sns_topic.alarms.arn]
}


resource "aws_cloudwatch_metric_alarm" "sfn_failed" {
  alarm_name          = "${local.name_prefix}-sfn-failed"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ExecutionsFailed"
  namespace           = "AWS/States"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "Step Functions failures detected"
  dimensions = { StateMachineArn = aws_sfn_state_machine.review_flow.arn }  alarm_actions = [aws_sns_topic.alarms.arn]
}


resource "aws_cloudwatch_metric_alarm" "sqs_dlq_visible" {
  alarm_name          = "${local.name_prefix}-notify-dlq-messages"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "Mensagens na DLQ (notify) - investigar falhas"
  dimensions = { QueueName = aws_sqs_queue.notify_dlq.name }
  alarm_actions = [aws_sns_topic.alarms.arn]
}

resource "aws_cloudwatch_metric_alarm" "ingest_duration_p95" {
  alarm_name          = "${local.name_prefix}-ingest-duration-p95"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "Duration"
  namespace           = "AWS/Lambda"
  period              = 300
  extended_statistic  = "p95"
  threshold           = 3000
  alarm_description   = "P95 de duração da Lambda ingest acima de 3s"
  dimensions = { FunctionName = aws_lambda_function.ingest.function_name }
  alarm_actions = [aws_sns_topic.alarms.arn]
}

# -----------------------
# CloudWatch Logs Insights - Query Definitions (para troubleshooting)
# -----------------------
resource "aws_cloudwatch_query_definition" "lambda_errors" {
  name = "${local.name_prefix} - Lambda errors (top)"
  log_group_names = [
    "/aws/lambda/${aws_lambda_function.ingest.function_name}",
    "/aws/lambda/${aws_lambda_function.validate.function_name}",
    "/aws/lambda/${aws_lambda_function.persist.function_name}",
    "/aws/lambda/${aws_lambda_function.publish.function_name}",
    "/aws/lambda/${aws_lambda_function.getReview.function_name}",
    "/aws/lambda/${aws_lambda_function.notify.function_name}"
  ]
  query_string = <<-EOT
    fields @timestamp, @logStream, @message
    | filter @message like /ERROR|Error|Exception/
    | sort @timestamp desc
    | limit 50
  EOT
}

resource "aws_cloudwatch_query_definition" "requests_by_requestid" {
  name = "${local.name_prefix} - Trace by requestId"
  log_group_names = [
    "/aws/lambda/${aws_lambda_function.ingest.function_name}",
    "/aws/lambda/${aws_lambda_function.validate.function_name}",
    "/aws/lambda/${aws_lambda_function.persist.function_name}",
    "/aws/lambda/${aws_lambda_function.publish.function_name}"
  ]
  query_string = <<-EOT
    fields @timestamp, @message
    | filter @message like /REQ_/
    | sort @timestamp desc
    | limit 100
  EOT
}
