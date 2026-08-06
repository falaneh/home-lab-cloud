# k3s-kubernetes

Orquestração local com K3s.

## Stack
- K3s (Kubernetes leve)
- Docker (build de imagem local)
- Flask app containerizada

## Manifestos
- deployment.yaml — 2 réplicas, imagePullPolicy: Never
- service.yaml — NodePort
- ingress.yaml — Traefik ingress

## Comandos
```bash
docker build -t flask-k3s:latest .
docker save flask-k3s:latest | sudo k3s ctr images import -
kubectl apply -f .
kubectl get pods
curl http://localhost:30399
