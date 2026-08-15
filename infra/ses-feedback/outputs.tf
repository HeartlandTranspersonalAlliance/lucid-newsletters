output "topic_arn" {
  description = "SNS topic receiving SES bounce and complaint notifications."
  value       = aws_sns_topic.feedback.arn
}

output "listmonk_webhook_endpoint" {
  description = "Public HTTPS endpoint subscribed to the feedback topic."
  value       = aws_sns_topic_subscription.listmonk.endpoint
}

output "configured_identities" {
  description = "SES identities bound to bounce and complaint notifications."
  value       = sort(tolist(var.ses_identities))
}
