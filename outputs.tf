output "cluster_endpoint" {
  description = "Endpoint del cluster EKS"
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_name" {
  description = "Nom del cluster EKS"
  value       = aws_eks_cluster.this.name
}

output "cluster_certificate_authority_data" {
  description = "Dades del certificat de l'autoritat certificadora"
  value       = aws_eks_cluster.this.certificate_authority[0].data
  sensitive   = true
}

output "configure_kubectl" {
  description = "Commanda per configurar kubectl"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.this.name}"
}

output "node_group_name" {
  description = "Nom del grup de nodes"
  value       = aws_eks_node_group.this.node_group_name
}

output "vpc_id" {
  description = "ID de la VPC creada"
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "IDs de les subxarxes privades"
  value       = module.vpc.private_subnets
}
