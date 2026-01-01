variable "region" { type = string  default = "us-east-1" }
variable "project" { type = string default = "kada" }
variable "event_bus_name" { type = string default = "kada-bus" }
variable "event_source" { type = string default = "br.kada.review" }

# alarm thresholds
variable "lambda_error_threshold" { type = number default = 1 }
