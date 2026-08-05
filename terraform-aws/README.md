# terraform-aws

Provisionamento de infraestrutura como código na AWS free tier.

## Arquitetura
- VPC `10.0.0.0/16` com DNS habilitado
- Subnet pública `10.0.1.0/24` (us-east-1a)
- Internet Gateway + Route Table
- Security Group (SSH 22 inbound, all outbound)
- EC2 `t3.micro` com Ubuntu 22.04 LTS
- Par de chaves SSH gerado via Terraform (`tls_private_key`)

## Como usar
    terraform init
    terraform plan
    terraform apply

## Acesso
    chmod 400 lab-deployer-key.pem
    ssh -i lab-deployer-key.pem ubuntu@<IP>

## Serviços AWS utilizados
VPC, Subnet, Internet Gateway, Route Table, Security Group, EC2, EBS, Key Pair
