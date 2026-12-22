#!/bin/bash
# ====================================================
# Лабораторна робота №2
# Підрахунок звичайних файлів (без директорій та посилань)
#
# Використання: ./count_files.sh [-r] [-e розширення] [директорія]
#   -r             рекурсивний підрахунок у всіх піддиректоріях
#   -e розширення  рахувати лише файли з цим розширенням
#   директорія     де рахувати (за замовчуванням /etc)
# ====================================================

usage() {
    echo "Використання: $0 [-r] [-e розширення] [директорія]"
}

recursive=0
extension=""

# Обробка опцій командного рядка
while getopts ":re:h" opt; do
    case "$opt" in
        r) recursive=1 ;;
        e) extension="${OPTARG#.}" ;;   # ".conf" та "conf" працюють однаково
        h) usage; exit 0 ;;
        :) echo "Помилка: опція -$OPTARG потребує значення" >&2; exit 1 ;;
        *) echo "Помилка: невідома опція -$OPTARG" >&2; usage >&2; exit 1 ;;
    esac
done
shift $((OPTIND - 1))

if [ $# -gt 1 ]; then
    echo "Помилка: вкажіть лише одну директорію, а опції пишіть перед нею" >&2
    usage >&2
    exit 1
fi

TARGET_DIR="${1:-/etc}"

# Перевірка існування директорії та прав доступу
if [ ! -d "$TARGET_DIR" ]; then
    echo "Помилка: директорія $TARGET_DIR не існує" >&2
    exit 1
fi
if [ ! -r "$TARGET_DIR" ] || [ ! -x "$TARGET_DIR" ]; then
    echo "Помилка: немає доступу до директорії $TARGET_DIR" >&2
    exit 1
fi

# Формування параметрів для find ("/" у кінці дозволяє передати посилання на директорію)
find_args=("$TARGET_DIR/")
[ "$recursive" -eq 0 ] && find_args+=(-maxdepth 1)
find_args+=(-type f)
[ -n "$extension" ] && find_args+=(-name "*.$extension")

# find виводить розмір кожного файлу, awk рахує кількість і суму
read -r file_count total_size < <(
    find "${find_args[@]}" -printf '%s\n' 2>/dev/null |
        awk '{ count++; size += $1 } END { printf "%d %.0f\n", count, size }'
)

# Виведення результатів
echo "======================================"
echo "Директорія: $TARGET_DIR"
if [ "$recursive" -eq 1 ]; then
    echo "Режим: рекурсивний"
else
    echo "Режим: без піддиректорій"
fi
[ -n "$extension" ] && echo "Розширення: .$extension"
echo "======================================"
echo "Кількість звичайних файлів: $file_count"
echo "Загальний розмір: $total_size байт ($(numfmt --to=iec "$total_size"))"
echo "(Директорії та символічні посилання не враховані)"

echo "Дата перевірки: $(date +%d.%m.%Y)"
exit 0
