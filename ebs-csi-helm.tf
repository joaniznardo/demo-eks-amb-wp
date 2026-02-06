# ============================================================================
# EBS CSI Driver via Helm per AWS Academy
# ============================================================================
# AWS Academy no suporta OIDC providers, per tant no podem usar IRSA
# Solució: Desplegar EBS CSI via Helm amb credencials AWS en un secret
# ============================================================================

# Data source per obtenir credencials AWS actuals
data "external" "aws_credentials" {
  program = ["bash", "-c", <<-EOF
    aws configure get aws_access_key_id > /dev/null 2>&1 || exit 1
    aws configure get aws_secret_access_key > /dev/null 2>&1 || exit 1
    
    ACCESS_KEY=$(aws configure get aws_access_key_id)
    SECRET_KEY=$(aws configure get aws_secret_access_key)
    SESSION_TOKEN=$(aws configure get aws_session_token || echo "")
    
    jq -n \
      --arg access_key "$ACCESS_KEY" \
      --arg secret_key "$SECRET_KEY" \
      --arg session_token "$SESSION_TOKEN" \
      '{access_key: $access_key, secret_key: $secret_key, session_token: $session_token}'
  EOF
  ]

  depends_on = [aws_eks_node_group.this]
}

# Secret amb credencials AWS per l'EBS CSI driver
resource "kubernetes_secret_v1" "aws_credentials" {
  metadata {
    name      = "aws-secret"
    namespace = "kube-system"
  }

  data = {
    key_id        = data.external.aws_credentials.result.access_key
    access_key    = data.external.aws_credentials.result.secret_key
    session_token = data.external.aws_credentials.result.session_token
  }

  type = "Opaque"

  depends_on = [aws_eks_cluster.this]
}

# Desplegament del EBS CSI Driver via Helm
resource "helm_release" "aws_ebs_csi_driver" {
  name       = "aws-ebs-csi-driver"
  repository = "https://kubernetes-sigs.github.io/aws-ebs-csi-driver"
  chart      = "aws-ebs-csi-driver"
  version    = "2.55.1" # Correspon a driver v1.55.0
  namespace  = "kube-system"

  # Valors de configuració per AWS Academy (sense IRSA)
  values = [
    yamlencode({
      controller = {
        region = var.aws_region
        serviceAccount = {
          create      = true
          name        = "ebs-csi-controller-sa"
          annotations = {}
        }
        # Injectar AWS_SESSION_TOKEN via environment variable
        env = [
          {
            name = "AWS_SESSION_TOKEN"
            valueFrom = {
              secretKeyRef = {
                name     = "aws-secret"
                key      = "session_token"
                optional = false
              }
            }
          }
        ]
      }
      node = {
        serviceAccount = {
          create      = true
          name        = "ebs-csi-node-sa"
          annotations = {}
        }
      }
    })
  ]

  depends_on = [
    aws_eks_node_group.this,
    kubernetes_secret_v1.aws_credentials
  ]
}

# ============================================================================
# Storage Classes
# ============================================================================

# StorageClass gp3 (default)
resource "kubernetes_storage_class_v1" "gp3" {
  metadata {
    name = "gp3"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner = "ebs.csi.aws.com"
  volume_binding_mode = "WaitForFirstConsumer"

  parameters = {
    type      = "gp3"
    fsType    = "ext4"
    encrypted = "true"
  }

  allow_volume_expansion = true

  depends_on = [helm_release.aws_ebs_csi_driver]
}

# Eliminar la StorageClass gp2 per defecte de Kubernetes si existeix
resource "null_resource" "remove_default_gp2" {
  provisioner "local-exec" {
    command = <<-EOT
      aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.this.name} && \
      kubectl delete storageclass gp2 --ignore-not-found=true || true
    EOT
  }

  depends_on = [
    aws_eks_cluster.this,
    helm_release.aws_ebs_csi_driver
  ]

  triggers = {
    always_run = timestamp()
  }
}
