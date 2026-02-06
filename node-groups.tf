# Grup de nodes administrat per EKS
resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.cluster_name}-ng"
  node_role_arn   = data.aws_iam_role.lab_role.arn
  subnet_ids      = module.vpc.private_subnets

  scaling_config {
    desired_size = var.desired_size
    min_size     = var.min_size
    max_size     = var.max_size
  }

  # Utilitzar instance_types directament sense launch template
  instance_types = var.instance_types

  # Disc EBS de 20GB gp3
  disk_size = 20

  capacity_type = "ON_DEMAND"

  update_config {
    max_unavailable_percentage = 25
  }

  labels = {
    role = "worker"
  }

  tags = {
    Name = "${var.cluster_name}-node"
  }

  depends_on = [
    aws_eks_cluster.this
  ]

  # Per AWS Academy, permetre reutilitzar nodes si ja existeixen
  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}
