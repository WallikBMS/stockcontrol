# StockControl — Flutter + Supabase

Стартовый проект практической №6. Один Flutter-клиент для Android, Web и Windows. Интерфейс подключается к Supabase через публичный publishable/anon key; секрет `service_role` в клиент не помещается.

## 1. Что уже включено
- Flutter-приложение с тёмной адаптивной панелью, входом через Supabase Auth, обзором, каталогом и остатками.
- Создание складских операций через атомарную RPC `apply_stock_movement`: проверка роли, количества, блокировка строки остатка, защита от повторного `operation_id`.
- SQL-схема: профили, роли, склады, категории, товары, цены, остатки, движения, поставщики, закупки, заявки, инвентаризация, доступы, аудит.
- Seed для 3 складов, 8 категорий, 100 товаров, 300 связей товар-склад и 12 поставщиков.
- GitHub Actions: analyze, test, build web.

Это рабочая основа, а не полностью завершённая реализация каждого пункта ТЗ: расширенные сценарии закупок, выдачи заявок, инвентаризации с подтверждением, фото Storage, штрихкодный сценарий, Realtime subscriptions, полный набор RLS и 500 согласованных движений ещё нужно реализовать/проверить на занятиях.

## 2. Создать Supabase
1. Открой https://supabase.com/dashboard и нажми New project.
2. Выбери организацию, имя `stockcontrol`, регион поближе, задай пароль БД и сохрани его вне репозитория.
3. После запуска проекта открой SQL Editor → New query.
4. Скопируй и выполни целиком `supabase/migrations/001_initial_schema.sql`.
5. Отдельным запросом выполни `supabase/seed.sql`.
6. Открой Project Settings → API. Скопируй Project URL и Publishable key (в старом интерфейсе anon/public key). Не используй `service_role`/secret key в Flutter.
7. Authentication → Providers: Email включён. Для учебного проекта можно временно отключить Confirm email в Authentication → Settings, чтобы тестовые пользователи входили сразу.
8. Authentication → Users → Add user: создай тестовый email и пароль.
9. После создания пользователя открой SQL Editor и выполни (подставь UID из Authentication → Users):
   `insert into public.profiles(id,full_name,role) values ('UUID_ПОЛЬЗОВАТЕЛЯ','Руководитель','manager');`
   Роли: `manager`, `storekeeper`, `procurement`, `employee`.
10. Добавь склады пользователю (для расширения доступа): `insert into public.warehouse_access(user_id,warehouse_id) select 'UUID_ПОЛЬЗОВАТЕЛЯ',id from public.warehouses;`
11. В Storage создай bucket `product-images` (public bucket для учебных фото; перед реальным использованием добавь политики доступа).

## 3. Запустить на Windows
Установи Flutter SDK и проверь `flutter doctor`. В PowerShell из папки проекта:
```powershell
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```
Windows:
```powershell
flutter run -d windows --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```
Android подключи устройство с USB debugging или запусти эмулятор:
```powershell
flutter devices
flutter run -d DEVICE_ID --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```
Вставляй свои значения вместо `YOUR_PROJECT` и `YOUR_PUBLISHABLE_OR_ANON_KEY`. Не публикуй их в скриншотах, если не хочешь раскрывать URL/ключ.

## 4. GitHub — пошагово
1. Создай пустой репозиторий на https://github.com/new, имя `stockcontrol`, не добавляй README/license (они уже есть).
2. В PowerShell в корне распакованного проекта:
```powershell
git init
git add .
git commit -m "chore: create Flutter project structure"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/stockcontrol.git
git push -u origin main
```
3. В GitHub открой вкладку Actions и проверь workflow. Он запускает `flutter analyze`, `flutter test`, `flutter build web`.
4. В дальнейшем делай отдельные ветки и небольшие коммиты:
```powershell
git checkout -b feature/product-catalog
git add .
git commit -m "feat: add product catalog"
git push -u origin feature/product-catalog
```
5. На GitHub нажми Compare & pull request → Create pull request → Merge pull request. Повтори для операций, заявок, аналитики. Для ТЗ создай 10 Issues и доведи историю до 15 содержательных коммитов, 4 feature-веток и 3 PR реальными этапами, не фиктивными коммитами.

## 5. Полезные команды
```powershell
flutter doctor
flutter pub get
flutter analyze
flutter test
flutter build web
git status
```

## Важно по безопасности и ТЗ
- Никогда не вставляй пароль БД, `service_role` или секреты в Flutter, SQL seed или GitHub.
- RLS в этом starter включён, но перед сдачей расширь политики под все операции и проверь каждый endpoint под каждой ролью.
- Тестовые пользователи создаются через Supabase Auth отдельно; SQL seed не создаёт Auth-пользователей и не хранит пароли.
- Перед защитой проверь конфликт двух списаний, идемпотентность, права сотрудника, повторное подтверждение инвентаризации и синхронизацию на трёх клиентах.
