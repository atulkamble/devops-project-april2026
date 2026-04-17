# ============================================
# Data Sources
# ============================================
data "aws_availability_zones" "available" {
  state = "available"
}

# ============================================
# VPC Module
# ============================================
module "vpc" {
  source = "./modules/vpc"

  project_name          = var.project_name
  environment           = var.environment
  vpc_cidr              = var.vpc_cidr
  public_subnet_cidrs   = var.public_subnet_cidrs
  private_subnet_cidrs  = var.private_subnet_cidrs
  database_subnet_cidrs = var.database_subnet_cidrs
  availability_zones    = slice(data.aws_availability_zones.available.names, 0, 3)
}

# ============================================
# ECR Module
# ============================================
module "ecr" {
  source = "./modules/ecr"

  project_name = var.project_name
  environment  = var.environment
}

# ============================================
# EKS Module
# ============================================
module "eks" {
  source = "./modules/eks"

  project_name        = var.project_name
  environment         = var.environment
  cluster_version     = var.eks_cluster_version
  vpc_id              = module.vpc.vpc_id
  private_subnet_ids  = module.vpc.private_subnet_ids
  node_instance_types = var.eks_node_instance_types
  desired_capacity    = var.eks_desired_capacity
  min_capacity        = var.eks_min_capacity
  max_capacity        = var.eks_max_capacity
}

# ============================================
# RDS Module
# ============================================
module "rds" {
  source = "./modules/rds"

  project_name       = var.project_name
  environment        = var.environment
  vpc_id             = module.vpc.vpc_id
  database_subnet_ids = module.vpc.database_subnet_ids
  instance_class     = var.db_instance_class
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
  allowed_security_groups = [module.eks.node_security_group_id]
}

# ============================================
# S3 Module
# ============================================
module "s3" {
  source = "./modules/s3"

  project_name = var.project_name
  environment  = var.environment
}
