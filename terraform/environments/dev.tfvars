# Development Environment
project_name = "devops-project"
environment  = "dev"
aws_region   = "us-east-1"

# VPC
vpc_cidr              = "10.0.0.0/16"
public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
private_subnet_cidrs  = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
database_subnet_cidrs = ["10.0.21.0/24", "10.0.22.0/24"]

# EKS
eks_cluster_version     = "1.31"
eks_node_instance_types = ["t3.medium"]
eks_desired_capacity    = 2
eks_min_capacity        = 1
eks_max_capacity        = 4

# RDS
db_instance_class = "db.t3.micro"
db_name           = "devopsdb"
db_username       = "dbadmin"
