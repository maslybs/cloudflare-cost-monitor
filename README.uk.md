# Cloudflare Cost Monitor

[English](README.md) · [Завантажити](https://github.com/maslybs/cloudflare-cost-monitor/releases/latest) · [MIT](LICENSE)

Нативна утиліта для верхньої панелі macOS: моніторинг квот Cloudflare Workers AI, витрат AI Gateway та аномального споживання. Swift і SwiftUI, без сторонніх залежностей.

## Встановлення

**macOS 13 Ventura або новіша · Apple Silicon та Intel**

1. [Завантажте універсальний DMG](https://github.com/maslybs/cloudflare-cost-monitor/releases/latest) з останнього релізу.
2. Відкрийте DMG та перетягніть **Cloudflare Cost Monitor** у Applications.
3. Запустіть застосунок і натисніть його іконку у верхній панелі.

Xcode і термінал не потрібні. Автозапуск вмикається при першому запуску з Applications, за дозволом macOS. Вимкнути його можна в налаштуваннях застосунку або системних об’єктах входу.

### Перший запуск (Gatekeeper)

Готовий DMG має ad-hoc підпис і **не нотаризований Apple**. Продовжуйте лише якщо довіряєте цьому репозиторію та перевірили завантаження (контрольна сума SHA-256 є в релізі).

1. Перемістіть застосунок в Applications і спробуйте його відкрити. Закрийте попередження.
2. Відкрийте **Системні параметри → Приватність і безпека** та прокрутіть до розділу **Безпека**.
3. Натисніть **Відкрити попри все (Open Anyway)** поруч із Cloudflare Cost Monitor (приблизно протягом години після першої спроби).
4. Підтвердьте особу, якщо потрібно, та натисніть **Відкрити** або **Відкрити попри все**.

Виняток стосується лише цього застосунку; не вимикайте Gatekeeper глобально. Якщо macOS повідомляє про шкідливе ПЗ або пошкодження, не обходьте таке попередження. Див. [інструкцію Apple](https://support.apple.com/uk-ua/102445).

## Скриншоти

| Активність | Використання | Налаштування |
| :---: | :---: | :---: |
| <img src="docs/screenshots/activity.png" width="280" alt="Графіки квоти та витрат за днями"> | <img src="docs/screenshots/usage.png" width="280" alt="Споживання за моделями"> | <img src="docs/screenshots/settings-v0.4.1.png" width="280" alt="Налаштування бюджетів і сповіщень"> |

## Підключення Cloudflare

1. Створіть [власний API-токен](https://dash.cloudflare.com/profile/api-tokens) з правом **Account → Account Analytics → Read** для потрібного акаунта.
2. У **Settings** введіть Account ID і токен, натисніть **Save & refresh**.
3. Дозвольте сповіщення та перевірте їх кнопкою **Test alert**. Якщо банера немає, відкрийте параметри сповіщень із застосунку й перевірте режим фокусування. Додаткові пороги — у розширених налаштуваннях.

## Можливості

- 14 мов інтерфейсу: англійська, українська, французька, польська, іспанська, італійська, китайська (спрощена), японська, хінді, іврит, арабська, португальська, німецька й корейська. За замовчуванням — підтримувана мова системи, інакше англійська. Перемикання в **Settings → Language** без перезапуску.

- Добова квота Neurons, орієнтовна доплата та витрати Gateway.
- Історія по днях, графіки та деталізація за моделями, токенами й запитами.
- Налаштовувані бюджети, аномалії та системні сповіщення.
- Оновлення кожні 1–30 хвилин, локальна історія до 365 днів.
- Ключі у macOS Keychain; без сторонньої телеметрії.

Статистика Cloudflare може бути вибірковою або надходити із затримкою. Оцінки Workers AI і Gateway можуть перетинатися; це не рахунок і не жорсткий ліміт витрат. Розподіл за проєктами потребує метаданих Gateway.

## Збірка з вихідного коду

Потрібні Swift 5.9+ та Xcode або Command Line Tools.

```bash
git clone https://github.com/maslybs/cloudflare-cost-monitor.git
cd cloudflare-cost-monitor
swift test
bash scripts/build.sh --universal
open "dist/Cloudflare Cost Monitor.app"
```

Створення DMG: `bash scripts/package.sh`. Див. [інструкцію з підготовки релізу](docs/RELEASING.md).

[Тарифи Workers AI](https://developers.cloudflare.com/workers-ai/platform/pricing/) · [Аналітика AI Gateway](https://developers.cloudflare.com/ai-gateway/observability/analytics/)

Незалежний проєкт, не пов'язаний із Cloudflare.
