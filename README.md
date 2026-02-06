# EKS Cluster - Kubernetes 1.30 per AWS Academy

Configuració de Terraform per desplegar un cluster EKS v1.30 a AWS Academy amb emmagatzematge dinàmic EBS.

## Característiques

- ✅ Kubernetes v1.30
- ✅ 2 nodes t3.medium (ON_DEMAND)
- ✅ VPC amb 2 AZs (subxarxes públiques i privades)
- ✅ Addons: VPC-CNI, CoreDNS, kube-proxy, EBS CSI Driver
- ✅ StorageClass gp3 per defecte (encriptat)
- ✅ Compatible amb AWS Academy (utilitza rol LabRole existent)

## Limitacions d'AWS Academy

No es poden crear nous rols d'IAM. Aquesta configuració:
- Utilitza el rol `LabRole` existent de l'AWS Academy
- No crea policies ni rols nous
- Utilitza les polítiques AWS gestionades estàndard

## Requisits previs

- Terraform >= 1.5.0
- AWS CLI configurat amb credencials d'AWS Academy
- kubectl instal·lat

## Ús

```bash
# Inicialitzar Terraform
terraform init

# Veure el pla
terraform plan

# Desplegar
terraform apply

# Configurar kubectl
aws eks update-kubeconfig --region us-east-1 --name k8s-lab-cluster

# Verificar nodes
kubectl get nodes

# Verificar StorageClass
kubectl get sc
```

## Emmagatzematge dinàmic

L'StorageClass `gp3` està configurada com a per defecte. Per utilitzar-la:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: my-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
  storageClassName: gp3
```

## Destruir el cluster

```bash
terraform destroy
```

## Estructura dels fitxers

- `providers.tf` - Configuració dels providers AWS
- `variables.tf` - Variables configurables
- `vpc.tf` - Xarxa VPC amb subxarxes
- `eks.tf` - Cluster EKS i addons
- `node-groups.tf` - Grup de nodes amb 2 t3.medium
- `ebs-csi.tf` - Configuració StorageClass per EBS
- `outputs.tf` - Sortides útils
