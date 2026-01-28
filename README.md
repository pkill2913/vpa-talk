# Laboratorio VPA (Vertical Pod Autoscaler)

Este laboratorio compara modos de VPA sobre un Deployment de ejemplo, incluyendo el modo in-place (`InPlaceOrRecreate`).

## Requisitos

- Minikube con Kubernetes 1.33+ para usar in-place.
- Metrics Server habilitado.
- VPA instalado con el feature gate `InPlaceOrRecreate`.

## Preparacion del cluster (Minikube)

1) Inicia Minikube con el feature gate de in-place en el cluster:

```sh
minikube start \
  --kubernetes-version=v1.33.0 \
  --extra-config=apiserver.feature-gates=InPlacePodVerticalScaling=true \
  --extra-config=controller-manager.feature-gates=InPlacePodVerticalScaling=true \
  --extra-config=scheduler.feature-gates=InPlacePodVerticalScaling=true \
  --extra-config=kubelet.feature-gates=InPlacePodVerticalScaling=true
```

Si ya tenias Minikube corriendo, tendras que recrearlo para aplicar estos flags:

```sh
minikube delete
```

2) Habilita Metrics Server:

```sh
minikube addons enable metrics-server
```

3) Verifica version y estado:

```sh
kubectl version --client
kubectl get --raw /apis/metrics.k8s.io/v1beta1/nodes | head -n 1
```

## Instalar VPA (con in-place habilitado)

Instalacion desde cero (sin dejar el repo en este laboratorio):

```sh
VPA_RELEASE="vpa-release-1.4"
git clone https://github.com/kubernetes/autoscaler.git /tmp/autoscaler
cd /tmp/autoscaler/vertical-pod-autoscaler
git checkout "${VPA_RELEASE}"
FEATURE_GATES="InPlaceOrRecreate=true" ./hack/vpa-up.sh
```

Verifica que los pods esten arriba:

```sh
kubectl -n kube-system get pods | grep vpa
```

## Archivos del laboratorio

- `1-deployment-demo.yaml`: Deployment base.
- `2-vpa-modo-off.yaml`: VPA en modo `Off`.
- `3-vpa-modo-initial.yaml`: VPA en modo `Initial`.
- `4-vpa-modo-auto.yaml`: VPA en modo `Auto`.
- `5-vpa-modo-inplace.yaml`: VPA en modo `InPlaceOrRecreate`.
- `6-service.yaml`: Service para exponer el deployment.
- `curl-watch.sh`: Verifica con curl constante si el servicio se cae.

## Ejecutar el laboratorio

1) (Opcional, para reiniciar el estado) Re-crear el Deployment antes de probar `Auto` o `InPlaceOrRecreate`:

```sh
kubectl delete deployment vpa-demo-deployment --ignore-not-found
kubectl apply -f 1-deployment-demo.yaml
```

2) Crear el Deployment (si no lo hiciste arriba):

```sh
kubectl apply -f 1-deployment-demo.yaml
```

3) Aplica un Service (una sola vez):

```sh
kubectl apply -f 6-service.yaml
```

4) Aplica un VPA (elige uno):

```sh
kubectl apply -f 2-vpa-modo-off.yaml
# o
kubectl apply -f 3-vpa-modo-initial.yaml
# o
kubectl apply -f 4-vpa-modo-auto.yaml
# o (demo in-place)
kubectl apply -f 5-vpa-modo-inplace.yaml
```

5) Ver recomendaciones y eventos:

```sh
kubectl describe vpa
kubectl get pods -l app=vpa-demo -o wide
kubectl describe pod -l app=vpa-demo
```

## Prueba con curl constante

Este script hace requests cada 1s y te muestra si el servicio responde o no.

```sh
./curl-watch.sh
```

Opcionalmente puedes pasar el nombre del Service y el puerto local:

```sh
./curl-watch.sh vpa-demo-svc 8080
```

## Notas importantes (in-place)

- El modo in-place requiere `InPlacePodVerticalScaling` habilitado en el cluster.
- VPA debe tener `InPlaceOrRecreate=true` en updater y admission-controller.
- Si no se puede hacer in-place, VPA puede recrear el pod (fallback).

## Referencias locales

- Este laboratorio no incluye el repo de VPA. Si necesitas la documentacion oficial, consulta el repo de Kubernetes Autoscaler.
