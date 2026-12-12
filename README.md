# kimi-cli-worker — Скилл подключения Kimi Code CLI к Antigravity

**`kimi-cli-worker`** — универсальный модульный скилл-аддон для Antigravity, который позволяет использовать **Kimi Code CLI** (`kimi`) как вспомогательного исполнителя для изолированных задач — как в паре с оркестратором **[Project-Ork](https://github.com/MaximilianDeLesion/Project-Ork)**, так и самостоятельно.

---

## Зачем нужен этот скилл

- **Экономия облачных лимитов основного агента:** отдаёт лёгкие и средние изолированные карточки (модули с чётким контрактом, тесты, рефакторинг одного файла, скрипты, тексты) во внешний CLI `kimi`.
- **Работа без VPN:** во многих регионах Kimi CLI работает напрямую без прокси/VPN.
- **Предохранители бюджета и безопасности:** в скилл вшиты ограничения по расходу подписки, изоляция в `git worktree` и запрет на опасные git-операции.

---

## Требования

1. Установленный **Kimi Code CLI** (`kimi` должен быть доступен в `PATH`, либо на Windows находиться по стандартному пути `%USERPROFILE%\.kimi-code\bin\kimi.exe`).
2. Активная авторизация в Kimi CLI (подписка Kimi Plus / настроенный аккаунт в `kimi`).
3. PowerShell 7+ (`pwsh`) для запуска обёртки `scripts/kimi-worker.ps1` (на Linux/macOS без `pwsh` агент может вызывать `kimi -p "<prompt>" --auto` напрямую).

---

## Установка в Antigravity

**Через [skills.sh](https://skills.sh) (рекомендуется, работает для Antigravity, Claude Code, Cursor, Codex и др.):**
```bash
npx skills add MaximilianDeLesion/kimi-cli-worker
```

Или вручную:

**Windows (PowerShell):**
```powershell
git clone https://github.com/MaximilianDeLesion/kimi-cli-worker.git "$env:USERPROFILE\.gemini\config\skills\kimi-cli-worker"
```

**macOS / Linux:**
```bash
git clone https://github.com/MaximilianDeLesion/kimi-cli-worker.git ~/.gemini/config/skills/kimi-cli-worker
```

---

## Как работает и встроенные предохранители

1. **Контроль квоты (≤ 15–20%):** скилл предписывает не тратить на один крупный проект более 15–20% месячного лимита Kimi Plus и не использовать Kimi для тяжёлой архитектуры с нуля.
2. **Правило 2 попыток:** если Kimi не смог закрыть задачу за 2 итерации, оркестратор прекращает гонять его по кругу и эскалирует задачу себе или более сильной модели.
3. **Изоляция в `git worktree`:** при совместной работе с `Project-Ork` Kimi запускается строго в отдельной рабочей папке (`..\<repo>-wt\task-<id>`) с явным запретом на `git push`, `git merge`, `git reset --hard`, `git checkout main` и `git switch main`.
4. **Проверка результата Оркестратором:** после завершения Kimi-воркера основной агент сам проверяет `git diff` и прогоняет тесты перед слиянием ветки.

---

## Примеры запуска

Через PowerShell-обёртку (автоматически контролирует рабочую директорию, UTF-8 и таймаут):

```powershell
# Базовый запуск в изолированном worktree (--auto)
pwsh -File "$env:USERPROFILE\.gemini\config\skills\kimi-cli-worker\scripts\kimi-worker.ps1" `
  -WorkDir "..\my-project-wt\task-01" `
  -Prompt "Выполни задачу task-01 из PLAN.md строго в этом worktree. Запрещено выполнять git push, git merge, git reset --hard и переключаться на main. Запусти тесты до 100% pass и закоммить изменения в текущую ветку."

# Запуск с промптом из файла и флагом -Yolo (kimi -y)
pwsh -File "$env:USERPROFILE\.gemini\config\skills\kimi-cli-worker\scripts\kimi-worker.ps1" `
  -Yolo `
  -WorkDir "..\my-project-wt\task-02" `
  -PromptFile ".\task-02.prompt.txt" `
  -TimeoutSec 420
```

Прямой вызов CLI (из каталога worktree):
```bash
kimi -p "Реализуй парсер по SPEC.md и прогони pytest" --auto
```

---

## Структура репозитория

```text
kimi-cli-worker/
├── SKILL.md                  # Инструкция для агента: когда подключать Kimi, лимиты и изоляция
├── README.md                 # Документация для людей
├── LICENSE                   # MIT
└── scripts/
    └── kimi-worker.ps1       # Универсальная PowerShell-обёртка (UTF-8, таймаут, поиск kimi в PATH)
```
