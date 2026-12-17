# КТ 6 · Конвергентная инфраструктура PaaS + IaaS

Александр Королев · Безопасность облачных сервисов

Terraform описывает три ВМ в разных зонах VK Cloud и управляемую MySQL 8.0. Ansible настраивает защиту ОС, разворачивает два экземпляра [Flask-приложения](https://github.com/mmumshad/simple-webapp-flask) и настраивает HAProxy. Публичный адрес получает только балансировщик.

| Узел | Зона | Разрешённые входящие подключения |
|---|---|---|
| HAProxy | MS1 | HTTP и HTTPS от клиентов, SSH из сети администратора |
| app1 и app2 | PA2 и ME1 | TCP 80 и 22 от балансировщика |
| MySQL 8.0 | MS1 | TCP 3306 от группы безопасности приложений |

## Как проверить код без доступа к облаку

Для воспроизведения подойдут Terraform 1.13.5, Python 3, Ansible Core 2.19.3 и коллекция community.general. Команды выполняются из корня проекта в Linux. При первом запуске потребуется загрузить провайдер и коллекцию.

```bash
set -e
for dir in 00-network modules/vm modules/mysql kt6/terraform; do
  terraform -chdir="$dir" init -backend=false -input=false
  terraform -chdir="$dir" validate
done
terraform -chdir=modules/mysql test
terraform -chdir=kt6/terraform test
ansible-galaxy collection install -r ansible/requirements.yml
(cd ansible && ansible-playbook -i inventory.example.yml production.yml --syntax-check)
```

Тесты Terraform используют имитацию провайдера и проверяют план создания ресурсов. Тестовые адреса и UUID в примерах следует заменить перед развёртыванием.

## Развёртывание в учебном проекте

1. Настройте профиль VK Cloud через переменные окружения провайдера. Проверьте квоты, доступность зон, образ Ubuntu 22.04, идентификаторы тарифных планов ВМ и MySQL, внешнюю сеть и зарегистрированный SSH-ключ.
2. Для новой сети используйте [00-network](00-network) с переменной `external_network_id`. Проверьте доступность подсети `10.77.0.0/24`. После применения сетевого плана подставьте `network_id` и `subnet_id` в копию [terraform.tfvars.example](kt6/terraform/terraform.tfvars.example) с именем `kt6/terraform/terraform.tfvars`. Для существующей сети укажите её параметры сразу.
3. Заполните остальные параметры, в том числе `admin_cidr` с адресом администратора и маской /32. При необходимости задайте `zone_flavor_ids` для отдельных зон. В каталоге `ansible` создайте зашифрованный файл командой `ansible-vault create vault.yml`. Внутри задайте строку `vault_db_password` длиной от 20 символов. Сохраните ключ Vault отдельно от репозитория.
4. Для подготовки плана установите PyYAML. В примере файл ключа находится в закрытом каталоге пользователя. Terraform сохраняет пароли в плане и состоянии, поэтому ограничьте доступ к обоим файлам.

```bash
umask 077
mkdir -p private
python3 scripts/plan_from_vault.py kt6/terraform ansible/vault.yml \
  --vault-password-file ~/.vault-pass --plan-file private/kt6.tfplan
terraform -chdir=kt6/terraform show ../../private/kt6.tfplan
```

После проверки плана и условий учебного проекта примените его командой `terraform -chdir=kt6/terraform apply ../../private/kt6.tfplan`. Сохраните выходные параметры и создайте inventory, указав тот же адрес администратора, что и в Terraform.

```bash
terraform -chdir=kt6/terraform output -json > private/outputs.json
python3 scripts/inventory_from_outputs.py private/outputs.json \
  --admin-cidr 192.0.2.10/32 --out ansible/inventory.yml
cp ansible/group_vars/all.example.yml ansible/group_vars/all.yml
```

Укажите домен и почту для Let's Encrypt в `all.yml`. Направьте DNS-запись домена на публичный IP балансировщика. Если сертификат БД выдан на DNS-имя, задайте его в `db_host`. Для частного центра сертификации задайте `db_ca_source` и `db_ca_path`. Сверьте отпечатки SSH и проверьте доступ по ключу через ssh-agent. Для подключения к приложениям используется ProxyJump через HAProxy.

```bash
cd ansible
ansible -i inventory.yml all -m ping
ansible-playbook -i inventory.yml production.yml --ask-vault-pass
```

## Результаты проверок

12 декабря 2026 года на локальном стенде два экземпляра Gunicorn по очереди возвращали запись из MySQL 8.0.46 через HAProxy. При остановке одного процесса балансировщик направлял запросы на второй. При остановке БД проверка `/healthz` возвращала HTTP 503. После восстановления БД запросы снова проходили. Данные записаны в [журнале испытаний](evidence/integration-results.json), который также содержит проверку генератора из КТ 1.

В [отдельном протоколе](evidence/hardening-isolation.json) приведены результаты проверки сетевой политики в изолированной сети и параметров sshd. На стенде использовался локальный центр сертификации. Для подтверждения облачного запуска остаётся проверить реальные ВМ, доступ к PaaS, применение ролей UFW и fail2ban, выпуск и продление сертификата Let's Encrypt.
