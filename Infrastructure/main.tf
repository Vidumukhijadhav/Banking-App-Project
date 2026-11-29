
locals {
  azs = [
    "${var.aws_region}a",
    "${var.aws_region}b"
  ]

  public_subnets = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]

  private_subnets = [
    "10.0.11.0/24",
    "10.0.12.0/24"
  ]

  common_tags = {
    Project     = "bankapp"
    Environment = var.environment
    Terraform   = "true"
  }
}

# ---------------- VPC ----------------

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = "${var.cluster_name}-vpc"
  cidr = var.vpc_cidr

  azs             = local.azs
  public_subnets  = local.public_subnets
  private_subnets = local.private_subnets

  # NAT Gateway for private subnet outbound connectivity
  enable_nat_gateway = true
  single_nat_gateway = true

  enable_dns_hostnames = true
  enable_dns_support   = true

  # Public subnet for internet-facing load balancers
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }

  # Private subnet for internal load balancers
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }

  tags = local.common_tags
}

# ---------------- EKS CLUSTER ----------------

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  vpc_id = module.vpc.vpc_id

  # Worker nodes in private subnets
  subnet_ids = module.vpc.private_subnets

  # EKS control plane network placement
  control_plane_subnet_ids = module.vpc.private_subnets

  # EKS API endpoint access
  endpoint_private_access = true
  endpoint_public_access  = true

  endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs

  enable_cluster_creator_admin_permissions = true

  # Enable IAM OIDC provider
  enable_irsa = true

  # ---------------- EKS ADD-ONS ----------------

  addons = {
    vpc-cni = {
      before_compute = true
    }

    kube-proxy = {
      before_compute = true
    }

    coredns = {
      before_compute = true
    }

    eks-pod-identity-agent = {
      before_compute = true
    }
  }

  # ---------------- MANAGED NODE GROUP ----------------

  eks_managed_node_groups = {
    dev-worker-nodes = {
      name = "dev-worker-nodes"

      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = var.instance_types

      capacity_type = "ON_DEMAND"

      min_size     = var.min_size
      max_size/*  */     = var.max_size
      desired_size = var.desired_size

      # Worker nodes in private subnets
      subnet_ids = module.vpc.private_subnets

      # Permissions required by AWS VPC CNI
      iam_role_additional_policies = {
        AmazonEKS_CNI_Policy = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
      }

      update_config = {
        max_unavailable = 1
      }

      labels = {
        Environment = var.environment
        Application = "bankapp"
      }

      tags = local.common_tags
    }
  }

  tags = local.common_tags
}
