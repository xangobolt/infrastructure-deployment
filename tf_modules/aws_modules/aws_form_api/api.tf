resource "aws_apigatewayv2_api" "forms" {
  name          = "${var.name}-forms"
  protocol_type = "HTTP"

  cors_configuration {
    allow_origins = var.allowed_origins
    allow_methods = ["POST"]
    allow_headers = ["content-type"]
    max_age       = 3600
  }
}

resource "aws_apigatewayv2_integration" "forms" {
  api_id                 = aws_apigatewayv2_api.forms.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.forms.invoke_arn
  payload_format_version = "2.0"
}

resource "aws_apigatewayv2_route" "forms" {
  api_id    = aws_apigatewayv2_api.forms.id
  route_key = "POST /forms"
  target    = "integrations/${aws_apigatewayv2_integration.forms.id}"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.forms.id
  name        = "$default"
  auto_deploy = true

  # Plenty for real visitors, and caps what a flood of junk can cost.
  default_route_settings {
    throttling_rate_limit  = 5
    throttling_burst_limit = 20
  }
}

resource "aws_lambda_permission" "api" {
  statement_id  = "api"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.forms.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.forms.execution_arn}/*/*/forms"
}
