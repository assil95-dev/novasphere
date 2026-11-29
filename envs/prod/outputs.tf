output "alb_dns_name" {
  description = "URL (DNS) de l'application."
  value       = module.web.alb_dns_name
}

output "vpc_id" {
  description = "ID du VPC."
  value       = module.vpc.vpc_id
}
