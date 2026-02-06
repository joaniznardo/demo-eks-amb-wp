data "aws_caller_identity" "current" {}

# Per AWS Academy, utilitzem el rol LabRole existent
locals {
  lab_role_name = "LabRole"
  account_id    = data.aws_caller_identity.current.account_id
  lab_role_arn  = "arn:aws:iam::${local.account_id}:role/${local.lab_role_name}"
}

# Cercar el rol LabRole existent (per AWS Academy)
data "aws_iam_role" "lab_role" {
  name = local.lab_role_name
}

# Cluster EKS
resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = data.aws_iam_role.lab_role.arn
  version  = var.kubernetes_version

  vpc_config {
    subnet_ids              = module.vpc.private_subnets
    endpoint_private_access = true
    endpoint_public_access  = true
  }

  enabled_cluster_log_types = ["api", "audit", "authenticator"]

  depends_on = [
    module.vpc
  ]

  tags = {
    Name = var.cluster_name
  }
}

# Addon VPC CNI
resource "aws_eks_addon" "vpc_cni" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "vpc-cni"
  addon_version = "v1.18.1-eksbuild.1"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
}

# Addon CoreDNS
resource "aws_eks_addon" "coredns" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "coredns"
  addon_version = "v1.11.1-eksbuild.6"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  depends_on = [aws_eks_node_group.this]
}

# Addon kube-proxy
resource "aws_eks_addon" "kube_proxy" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "kube-proxy"
  addon_version = "v1.30.0-eksbuild.3"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"
}

# NOTA: L'EBS CSI Driver s'instal·la via Helm a ebs-csi.tf
# No utilitzem l'addon EKS perquè requereix OIDC provider (no disponible a AWS Academy)
