output "alb_dns" {
  description = "DNS do Application Load Balancer"
  value       = aws_lb.main.dns_name
}

output "s3_bucket_name" {
  description = "Nome do bucket S3"
  value       = aws_s3_bucket.backups.bucket
}

output "private_key_path" {
  description = "Caminho da chave SSH"
  value       = local_file.private_key.filename
}
