<!-- START doctoc generated TOC please keep comment here to allow auto update -->
<!-- DON'T EDIT THIS SECTION, INSTEAD RE-RUN doctoc TO UPDATE -->
**Table of Contents**

- [practica-sre-tonipl](#practica-sre-tonipl)
  - [Descripción](#descripci%C3%B3n)
  - [Software necesario](#software-necesario)
  - [Ejecución de la aplicación](#ejecuci%C3%B3n-de-la-aplicaci%C3%B3n)
    - [Ejecución directa con Python](#ejecuci%C3%B3n-directa-con-python)
    - [Ejecución a través de Docker](#ejecuci%C3%B3n-a-trav%C3%A9s-de-docker)
  - [Tests](#tests)
  - [CI/CD](#cicd)
    - [Workflow de Testing](#workflow-de-testing-testyaml)
    - [Workflow de Release](#workflow-de-release-releaseyaml)
    - [Semantic Release](#semantic-release)
  - [Despliegue en Kubernetes](#despliegue-en-kubernetes)
    - [Arrancar minikube](#1-arrancar-minikube)
    - [Instalar kube-prometheus-stack](#2-instalar-kube-prometheus-stack)
    - [Construir la imagen dentro de minikube](#3-construir-la-imagen-dentro-de-minikube)
    - [Instalar la aplicación](#4-instalar-la-aplicaci%C3%B3n)
    - [Verificar el despliegue](#5-verificar-el-despliegue)
    - [Acceder a la aplicación](#6-acceder-a-la-aplicaci%C3%B3n)
  - [Monitorización y Alertas](#monitorizaci%C3%B3n-y-alertas)
    - [Prometheus](#prometheus)
    - [Alertas configuradas](#alertas-configuradas)
    - [Slack](#slack)
    - [Prueba de estrés](#prueba-de-estr%C3%A9s)
  - [Grafana](#grafana)
    - [Acceder a Grafana](#acceder-a-grafana)
    - [Dashboard](#dashboard)

<!-- END doctoc generated TOC please keep comment here to allow auto update -->

# practica-sre-tonipl

## Descripción

Práctica final del módulo SRE (Liberando Productos) del Bootcamp DevOps de KeepCoding.

Se ha partido de un servidor basado en [FastAPI](https://fastapi.tiangolo.com/) que implementa los endpoints `/` y `/health`, y se han realizado las siguientes mejoras:

- Nuevo endpoint `/bye` con su contador de Prometheus asociado
- Tests unitarios para todos los endpoints
- Helm chart para despliegue en Kubernetes mediante `helm create`
- Pipelines CI/CD con GitHub Actions y [semantic-release](https://github.com/semantic-release/semantic-release)
- Monitorización con [kube-prometheus-stack](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack) (Prometheus, Grafana, AlertManager)
- Alertas con severity `critical` y envío a Slack (alertas y recuperaciones)
- Dashboard de Grafana exportado a JSON

El servidor expone los siguientes endpoints en el puerto `8081`:

| Endpoint | Respuesta | Métrica específica |
|----------|-----------|-------------------|
| `GET /` | `{"msg": "Hello World"}` | `main_requests_total` |
| `GET /health` | `{"health": "ok"}` | `healthcheck_requests_total` |
| `GET /bye` | `{"msg": "Bye Bye"}` | `bye_requests_total` |

Además, se exponen métricas de Prometheus en el puerto `8000`. Todos los endpoints incrementan el contador global `server_requests_total`.

## Software necesario

Es necesario disponer del siguiente software:

- `Python` en versión `3.12` o superior, disponible en la [página oficial de descargas](https://www.python.org/downloads/)

- `virtualenv` para poder instalar las librerías necesarias de Python, se puede instalar a través del siguiente comando:

    ```sh
    pip3 install virtualenv
    ```

- `Docker` para poder arrancar el servidor mediante contenedores, es posible descargarlo a [través de su página oficial](https://docs.docker.com/get-docker/)

- `minikube` para poder crear un cluster de Kubernetes local, es posible instalarlo siguiendo la [guía oficial](https://minikube.sigs.k8s.io/docs/start/)

- `kubectl` para interactuar con el cluster de Kubernetes, es posible instalarlo siguiendo la [guía oficial](https://kubernetes.io/docs/tasks/tools/)

- `Helm 3` para gestionar charts de Kubernetes, es posible instalarlo siguiendo la [guía oficial](https://helm.sh/docs/intro/install/)

- `Node.js 24+` necesario para semantic-release, es posible instalarlo siguiendo la [guía oficial](https://nodejs.org/)

## Ejecución de la aplicación

### Ejecución directa con Python

1. Crear el virtualenv e instalar dependencias:

    ```sh
    python3 -m venv venv
    source venv/bin/activate
    pip3 install -r requirements.txt
    ```

2. Arrancar el servidor:

    ```sh
    python3 src/app.py
    ```

    El comando anterior debería mostrar algo como lo siguiente:

    ```sh
    [2026-04-16 09:44:22 +0000] [1] [INFO] Running on http://0.0.0.0:8081 (CTRL + C to quit)
    ```

3. Probar los endpoints:

    ```sh
    curl -X 'GET' 'http://0.0.0.0:8081/' -H 'accept: application/json'
    ```

    Debería devolver la siguiente respuesta:

    ```json
    {"msg":"Hello World"}
    ```

    ```sh
    curl -X 'GET' 'http://0.0.0.0:8081/health' -H 'accept: application/json'
    ```

    Debería devolver la siguiente respuesta:

    ```json
    {"health":"ok"}
    ```

    ```sh
    curl -X 'GET' 'http://0.0.0.0:8081/bye' -H 'accept: application/json'
    ```

    Debería devolver la siguiente respuesta:

    ```json
    {"msg":"Bye Bye"}
    ```

4. Comprobar métricas de Prometheus accediendo a `http://0.0.0.0:8000`, se deberían ver los contadores `server_requests_total`, `main_requests_total`, `healthcheck_requests_total` y `bye_requests_total`.

### Ejecución a través de Docker

1. Construir la imagen Docker:

    ```sh
    docker build -t simple-server:0.0.1 .
    ```

2. Arrancar el contenedor mapeando ambos puertos (API y métricas):

    ```sh
    docker run -d -p 8000:8000 -p 8081:8081 --name simple-server simple-server:0.0.1
    ```

3. Verificar que el servidor responde:

    ```sh
    curl http://localhost:8081/
    curl http://localhost:8081/bye
    curl http://localhost:8081/health
    curl http://localhost:8000
    ```

    Debería devolver las siguientes respuestas:

    ```json
    {"msg":"Hello World"}
    {"msg":"Bye Bye"}
    {"health":"ok"}
    ```

    En el puerto 8000 se verán las métricas de Prometheus.

4. Limpiar el contenedor:

    ```sh
    docker stop simple-server && docker rm simple-server
    ```

## Tests

Se han implementado tests unitarios para todos los endpoints en [`src/tests/app_test.py`](./src/tests/app_test.py).

1. Activar el virtualenv, **sólo en caso de no estar ya activado**:

    ```sh
    source venv/bin/activate
    ```

2. Ejecución de todos los tests:

    ```sh
    pytest
    ```

3. Ejecución de todos los tests y mostrar cobertura:

    ```sh
    pytest --cov
    ```

    El comando anterior debería mostrar algo como lo siguiente:

    ```sh
    src/tests/app_test.py::TestSimpleServer::read_health_test PASSED    [ 33%]
    src/tests/app_test.py::TestSimpleServer::read_main_test PASSED      [ 66%]
    src/tests/app_test.py::TestSimpleServer::read_bye_test PASSED       [100%]

    ---------- coverage: platform linux, python 3.12.3-final-0 ----------
    Name                          Stmts   Miss  Cover
    -------------------------------------------------
    src/application/__init__.py       0      0   100%
    src/application/app.py           32      4    88%
    src/tests/__init__.py             0      0   100%
    src/tests/app_test.py            20      0   100%
    -------------------------------------------------
    TOTAL                            52      4    92%

    3 passed
    ```

4. Ejecución de todos los tests y generación de report de cobertura:

    ```sh
    pytest --cov --cov-report=html
    ```

## CI/CD

Se han configurado dos workflows de GitHub Actions en [`.github/workflows/`](./.github/workflows/).

### Workflow de Testing (`test.yaml`)

- **Trigger:** push y pull request en cualquier rama
- **Qué hace:** configura Python 3.11.8, instala dependencias y ejecuta `pytest --cov`

### Workflow de Release (`release.yaml`)

- **Trigger:** se ejecuta automáticamente cuando el workflow Test pasa en la rama `main`
- **Qué hace:**
  1. Instala dependencias de Node.js, `yq` y `helm-docs`
  2. Ejecuta `semantic-release`, que analiza los commits y decide si crear un nuevo release
  3. Si hay release, actualiza el tag de imagen en el Helm chart mediante el script [`scripts/update_helm_chart_version.sh`](./scripts/update_helm_chart_version.sh)
  4. Construye la imagen Docker y la publica en GHCR (`ghcr.io/<owner>/<repo>:<version>`)

### Semantic Release

Se utiliza [semantic-release](https://github.com/semantic-release/semantic-release) para el versionado automático. Los mensajes de commit deben seguir [Conventional Commits](https://www.conventionalcommits.org/):

- `fix: ...` genera un patch (1.0.**X**)
- `feat: ...` genera un minor (1.**X**.0)
- `BREAKING CHANGE` genera un major (**X**.0.0)

La configuración está en [`package.json`](./package.json).

## Despliegue en Kubernetes

Se ha creado un Helm chart en [`helm/fast-api-webapp/`](./helm/fast-api-webapp/) mediante `helm create` que incluye:

- Deployment con puertos para API (8081) y métricas (8000)
- Service con ambos puertos
- ServiceMonitor para que Prometheus descubra la aplicación automáticamente
- HPA con autoescalado por CPU (70%) y memoria (70%)
- Probes de liveness/readiness apuntando a `/health`
- Recursos: requests CPU 100m / memoria 128Mi, limits CPU 200m / memoria 256Mi

### 1. Arrancar minikube

```sh
minikube start
```

### 2. Instalar kube-prometheus-stack

Añadir el repositorio de Helm y actualizar:

```sh
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
```

Instalar kube-prometheus-stack con la configuración de alertas:

```sh
helm install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -f ./helm/kube-prometheus-stack/values.yaml \
  --namespace monitoring --create-namespace
```

> **Nota sobre el webhook de Slack:** El webhook no se incluye en el repositorio por seguridad. Para configurarlo, crear un archivo `helm/kube-prometheus-stack/values-secrets.yaml` con el siguiente contenido y pasarlo como segundo `-f`:
>
> ```yaml
> alertmanager:
>   config:
>     receivers:
>       - name: "null"
>       - name: "slack"
>         slack_configs:
>           - api_url: "https://hooks.slack.com/services/TU/WEBHOOK/AQUI"
> ```
>
> ```sh
> helm install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
>   -f ./helm/kube-prometheus-stack/values.yaml \
>   -f ./helm/kube-prometheus-stack/values-secrets.yaml \
>   --namespace monitoring --create-namespace
> ```

El comando anterior debería mostrar algo como lo siguiente:

```sh
NAME: kube-prometheus-stack
LAST DEPLOYED: ...
NAMESPACE: monitoring
STATUS: deployed
```

### 3. Construir la imagen dentro de minikube

Para que el cluster pueda acceder a la imagen, es necesario construirla dentro del Docker de minikube:

```sh
eval $(minikube docker-env)
docker build -t ghcr.io/toni-pl/practica-sre-tonipl:develop .
```

### 4. Instalar la aplicación

```sh
helm install my-app helm/fast-api-webapp/ --namespace fast-api --create-namespace
```

### 5. Verificar el despliegue

Comprobar que todos los pods están en estado Running:

```sh
kubectl get pods -n fast-api
kubectl get pods -n monitoring
```

El comando anterior debería mostrar algo como lo siguiente:

```sh
# Namespace fast-api
NAME                                      READY   STATUS    RESTARTS   AGE
my-app-fast-api-webapp-xxxxx-xxxxx        1/1     Running   0          xxs

# Namespace monitoring
NAME                                                        READY   STATUS    RESTARTS   AGE
alertmanager-kube-prometheus-stack-alertmanager-0            2/2     Running   0          xxs
kube-prometheus-stack-grafana-xxxxx-xxxxx                    3/3     Running   0          xxs
kube-prometheus-stack-kube-state-metrics-xxxxx-xxxxx         1/1     Running   0          xxs
kube-prometheus-stack-operator-xxxxx-xxxxx                   1/1     Running   0          xxs
kube-prometheus-stack-prometheus-node-exporter-xxxxx         1/1     Running   0          xxs
prometheus-kube-prometheus-stack-prometheus-0                2/2     Running   0          xxs
```

### 6. Acceder a la aplicación

```sh
kubectl port-forward -n fast-api svc/my-app-fast-api-webapp 8081:8081
```

En otra terminal:

```sh
curl http://localhost:8081/
curl http://localhost:8081/bye
curl http://localhost:8081/health
```

## Monitorización y Alertas

### Prometheus

Prometheus se despliega con `kube-prometheus-stack` y descubre automáticamente la aplicación mediante un ServiceMonitor configurado en el Helm chart de la aplicación.

La configuración de Prometheus se encuentra en [`helm/kube-prometheus-stack/values.yaml`](./helm/kube-prometheus-stack/values.yaml), donde se ha establecido `serviceMonitorSelectorNilUsesHelmValues: false` para que descubra todos los ServiceMonitor del cluster.

Para verificar que Prometheus está haciendo scrape de la aplicación:

```sh
kubectl port-forward -n monitoring prometheus-kube-prometheus-stack-prometheus-0 9090:9090
```

Acceder a `http://localhost:9090/targets` y comprobar que `serviceMonitor/fast-api/my-app-fast-api-webapp` aparece con estado **UP**.

### Alertas configuradas

Se ha configurado la siguiente alerta personalizada en [`helm/kube-prometheus-stack/values.yaml`](./helm/kube-prometheus-stack/values.yaml):

| Alerta | Condición | Severidad | Duración |
|--------|-----------|-----------|----------|
| `fastApiConsumingMoreThanRequest` | CPU del pod supera el resource request (100m) | `critical` | 2 minutos |

### Slack

Se ha creado el canal `#toni-pl-prometheus-alarms` en Slack y se ha configurado un webhook entrante para el envío de alertas.

AlertManager está configurado para:

- Enviar alertas al canal de Slack `#toni-pl-prometheus-alarms` mediante webhook entrante
- Enviar tanto alertas como recuperaciones (`send_resolved: true`)
- Utilizar una plantilla personalizada que muestra: nombre de alerta, severidad, descripción y detalles de labels

### Prueba de estrés

Para verificar que las alertas funcionan correctamente, se puede generar carga sobre la aplicación:

1. Lanzar pods de estrés:

    ```sh
    kubectl run -n fast-api stress-test --image=busybox --restart=Never \
      -- /bin/sh -c "while true; do wget -q -O- http://my-app-fast-api-webapp:8081/; done"
    kubectl run -n fast-api stress-test-2 --image=busybox --restart=Never \
      -- /bin/sh -c "while true; do wget -q -O- http://my-app-fast-api-webapp:8081/; done"
    kubectl run -n fast-api stress-test-3 --image=busybox --restart=Never \
      -- /bin/sh -c "while true; do wget -q -O- http://my-app-fast-api-webapp:8081/; done"
    kubectl run -n fast-api stress-test-4 --image=busybox --restart=Never \
      -- /bin/sh -c "while true; do wget -q -O- http://my-app-fast-api-webapp:8081/; done"
    kubectl run -n fast-api stress-test-5 --image=busybox --restart=Never \
      -- /bin/sh -c "while true; do wget -q -O- http://my-app-fast-api-webapp:8081/; done"
    ```

2. Monitorizar el consumo de CPU:

    ```sh
    kubectl top pod -n fast-api -l app.kubernetes.io/name=fast-api-webapp --containers
    ```

3. Verificar la alerta en Prometheus accediendo a `http://localhost:9090/alerts`. La alerta `fastApiConsumingMoreThanRequest` debería pasar de **inactive** a **pending** y finalmente a **firing**.

4. Comprobar que la notificación llega al canal de Slack `#toni-pl-prometheus-alarms`.

5. Limpiar los pods de estrés:

    ```sh
    kubectl delete pod -n fast-api stress-test stress-test-2 stress-test-3 stress-test-4 stress-test-5
    ```

6. Esperar unos minutos y verificar que llega la notificación de recuperación `[RESOLVED]` al canal de Slack.

## Grafana

### Acceder a Grafana

1. Hacer port-forward al servicio de Grafana:

    ```sh
    kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80
    ```

2. Obtener la contraseña del usuario `admin`:

    ```sh
    kubectl get secret -n monitoring kube-prometheus-stack-grafana \
      -o jsonpath="{.data.admin-password}" | base64 -d; echo
    ```

3. Acceder a `http://localhost:3000` con usuario `admin` y la contraseña obtenida.

### Dashboard

Se ha creado un dashboard con métricas de la aplicación. El dashboard exportado se encuentra en [`helm/grafana-dashboard.json`](./helm/grafana-dashboard.json).

Para importarlo:

1. Ir a **Dashboards** > **New** > **Import**
2. Pulsar **Upload JSON file**
3. Seleccionar el archivo `helm/grafana-dashboard.json`

El dashboard incluye los siguientes paneles:

- **Total Requests**: número total de llamadas al servidor
- **Main Endpoint Requests**: llamadas al endpoint `/`
- **Health Endpoint Requests**: llamadas al endpoint `/health`
- **Bye Endpoint Requests**: llamadas al endpoint `/bye`
- **App Instances Running**: número de instancias de la aplicación en ejecución
- **Total Server Requests** (gráfico temporal): tasa de peticiones por segundo al servidor
