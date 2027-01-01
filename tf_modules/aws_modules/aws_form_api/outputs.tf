output "endpoint" {
  description = "Address the website posts forms to."
  value       = "${aws_apigatewayv2_api.forms.api_endpoint}/forms"
}
