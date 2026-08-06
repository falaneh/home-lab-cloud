# storage-ha

Alta disponibilidade e storage na AWS.

## Arquitetura
- VPC com 2 subnets públicas (us-east-1a e us-east-1b)
- 2 EC2 t3.micro com Nginx (uma em cada AZ)
- Application Load Balancer distribuindo tráfego entre as 2 instâncias
- EBS extra (5GB) anexado à EC2 da AZ A
- S3 bucket para backups

## Teste de HA
Acesse o DNS do ALB no navegador. Ao atualizar, alterna entre Server A e Server B.

## Serviços AWS
VPC, Subnet, IGW, Route Table, Security Group, EC2, EBS, Volume Attachment, S3, ALB, Target Group
