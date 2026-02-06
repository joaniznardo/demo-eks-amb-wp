# WordPress en Alta Disponibilitat - POC

Aquest directori conté els manifests de Kubernetes per desplegar WordPress amb alta disponibilitat com a Proof of Concept (POC).

## Arquitectura

### Components:
- **WordPress**: 3 rèpliques per alta disponibilitat
- **MySQL**: 1 rèplica amb volum persistent
- **Emmagatzematge**: 2 volums EBS gp3 de 5GB cada un
- **Load Balancer**: AWS ELB per distribuir el tràfic

### Característiques d'Alta Disponibilitat:
1. **3 rèpliques de WordPress** distribuïdes en diferents nodes
2. **Pod Anti-Affinity** per evitar que múltiples pods de WordPress estiguin al mateix node
3. **Rolling Updates** amb maxSurge=1 i maxUnavailable=1
4. **Health Checks** amb liveness i readiness probes
5. **Session Affinity** al LoadBalancer (ClientIP amb 3h de timeout)
6. **Resource limits** per garantir disponibilitat de recursos

## Estructura de Fitxers

```
wordpress-ha/
├── 00-namespace.yaml           # Namespace wordpress
├── 01-secret.yaml              # Credencials MySQL
├── 02-mysql-pvc.yaml           # PVC 5GB per MySQL
├── 03-mysql-deployment.yaml    # Deployment MySQL
├── 04-mysql-service.yaml       # Service ClusterIP per MySQL
├── 05-wordpress-pvc.yaml       # PVC 5GB per WordPress
├── 06-wordpress-deployment.yaml # Deployment WordPress (3 rèpliques)
├── 07-wordpress-service.yaml   # Service LoadBalancer per WordPress
└── README.md                   # Aquest fitxer
```

## Desplegament

### 1. Aplicar tots els manifests:
```bash
kubectl apply -f wordpress-ha/
```

### 2. Verificar el desplegament:
```bash
# Veure tots els recursos
kubectl get all -n wordpress

# Veure els PVCs i PVs
kubectl get pvc,pv -n wordpress

# Veure l'estat dels pods
kubectl get pods -n wordpress -o wide

# Veure els logs de WordPress
kubectl logs -n wordpress -l app=wordpress --tail=50
```

### 3. Obtenir la URL del LoadBalancer:
```bash
kubectl get svc wordpress -n wordpress
```

Espera que l'EXTERNAL-IP estigui disponible (pot trigar uns minuts).

### 4. Accedir a WordPress:
```bash
# Obtenir la URL
export WORDPRESS_URL=$(kubectl get svc wordpress -n wordpress -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')
echo "WordPress URL: http://$WORDPRESS_URL"
```

## Credencials (POC - No utilitzar en producció)

**NOTA**: Aquestes credencials són només per al POC. En producció, utilitzar secrets externs o AWS Secrets Manager.

- **Base de dades**: wordpress
- **Usuari MySQL**: wpuser
- **Contrasenya MySQL**: WpP@ssw0rd123
- **Root Password MySQL**: RootP@ssw0rd123

## Monitorització

### Verificar la distribució dels pods:
```bash
kubectl get pods -n wordpress -o wide
```

Els pods de WordPress haurien d'estar distribuïts en diferents nodes.

### Veure els esdeveniments:
```bash
kubectl get events -n wordpress --sort-by='.lastTimestamp'
```

### Descripció detallada:
```bash
kubectl describe deployment wordpress -n wordpress
kubectl describe deployment mysql -n wordpress
```

## Tests d'Alta Disponibilitat

### 1. Test de resiliència - Eliminar un pod:
```bash
# Eliminar un pod de WordPress
kubectl delete pod -n wordpress -l app=wordpress --field-selector=status.phase=Running | head -1

# Verificar que es crea automàticament
kubectl get pods -n wordpress -w
```

### 2. Test d'escalat:
```bash
# Escalar a 5 rèpliques
kubectl scale deployment wordpress -n wordpress --replicas=5

# Tornar a 3 rèpliques
kubectl scale deployment wordpress -n wordpress --replicas=3
```

### 3. Test de rolling update:
```bash
# Actualitzar la imatge
kubectl set image deployment/wordpress wordpress=wordpress:6.4-apache -n wordpress

# Veure l'estat del rollout
kubectl rollout status deployment/wordpress -n wordpress
```

## Emmagatzematge Persistent

### Verificar els volums:
```bash
# Veure PVCs
kubectl get pvc -n wordpress

# Veure PVs
kubectl get pv | grep wordpress
```

### Descripció dels volums EBS:
```bash
# Descriure el PVC de MySQL
kubectl describe pvc mysql-pvc -n wordpress

# Descriure el PVC de WordPress
kubectl describe pvc wordpress-pvc -n wordpress
```

## Neteja

Per eliminar tot el desplegament:
```bash
kubectl delete namespace wordpress
```

**NOTA**: Els volums EBS es mantindran segons la política de reclaim (Delete). Verificar-ho a la consola d'AWS.

## Limitacions del POC

Aquest és un POC i té les següents limitacions:

1. **MySQL amb 1 sola rèplica**: No és altament disponible. Per producció utilitzar RDS o MySQL en cluster.
2. **Shared Storage**: WordPress amb 3 rèpliques comparteix el mateix volum EBS (ReadWriteOnce). Això pot causar problemes. Per producció utilitzar EFS o S3 per fitxers estàtics.
3. **Credencials en plain text**: Les credencials estan en un Secret de K8s. Per producció utilitzar AWS Secrets Manager o Vault.
4. **Sense SSL/TLS**: El LoadBalancer serveix tràfic HTTP. Per producció configurar HTTPS amb ACM.
5. **Sense backup**: No hi ha backups automàtics. Per producció configurar backups amb Velero o AWS Backup.

## Millores per Producció

1. Utilitzar Amazon RDS per MySQL (Multi-AZ)
2. Utilitzar Amazon EFS per emmagatzematge compartit de WordPress
3. Configurar AWS Application Load Balancer amb SSL/TLS
4. Implementar AWS Secrets Manager per credencials
5. Configurar Horizontal Pod Autoscaler (HPA)
6. Afegir Ingress Controller amb cert-manager per SSL automàtic
7. Implementar solució de backup (Velero)
8. Afegir monitoring amb Prometheus i Grafana
9. Configurar CDN (CloudFront) per fitxers estàtics
10. Implementar Web Application Firewall (WAF)
