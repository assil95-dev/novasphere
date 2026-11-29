resource "aws_ssm_parameter" "app_secret" {
  name        = "/${var.project}/${var.environment}/app_secret"
  description = "Secret applicatif ${var.environment}"
  type        = "SecureString"
  # value_wo : le secret ne reste pas dans le state
  value_wo         = var.app_secret
  value_wo_version = var.app_secret_version
}
