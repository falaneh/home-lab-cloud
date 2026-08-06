# helm

Helm charts para deploy declarativo no K3s.

## Como usar
```bash
helm install meu-flask ./flask-chart
helm list
kubectl get pods

# Escalar
helm upgrade meu-flask ./flask-chart --set replicaCount=3

# Remover
helm uninstall meu-flask
