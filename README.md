# Сервис телеметрии «СмартДом»: доставка по модели GitOps

Репозиторий содержит код сервиса телеметрии, манифесты, описание стенда на Terraform и конвейер GitHub Actions.
Argo CD получает манифесты из каталога `infra/` и синхронизирует с ними кластер kind.

| Каталог | Содержимое |
| --- | --- |
| `app/` | код сервиса (Node.js 22, Express), тесты, `Dockerfile` |
| `infra/` | `Deployment` и `Service`, за которыми следит Argo CD |
| `terraform/` | namespace и ConfigMap стенда, настройки хранилища state |
| `argocd/` | объекты `Application` |
| `policy/` | правила conftest (OPA) для манифестов и плана Terraform |
| `.github/workflows/` | `ci.yml` (конвейер) и `policy.yml` (проверка правил) |

## Путь коммита

`push в app/` → тесты и проверка правил → образ `ghcr.io/anastasia05-j/telemetry:<sha>` → коммит бота
с новым тегом в `infra/deployment.yaml` → автосинхронизация Argo CD.

Конвейер не имеет доступа к кластеру. Дополнительно конвейер открывает Pull Request с тем же тегом в репозиторий
[telemetry-gitops-infra](https://github.com/Anastasia05-j/telemetry-gitops-infra). Слияние выполняет человек,
после чего Argo Rollouts проводит постепенный выпуск.

Команды развёртывания стенда приведены в `src/README.md` личного репозитория.
