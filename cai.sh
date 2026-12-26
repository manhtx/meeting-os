#!/bin/bash
# Cài Meeting OS vào thư mục Ứng dụng. Tải từ trang phát hành, so mã SHA-256 rồi mới cài. Không cần mật khẩu máy.
set -euo pipefail
main() {
  local nguon="${MEETINGOS_NGUON:-https://github.com/manhtx/meeting-os/releases/latest/download}"
  local dich="${MEETINGOS_DICH:-/Applications}" ten="Meeting OS.app" tam o ban ma may cu
  loi() { echo "✗ $1" >&2; exit 1; }
  [ "$(uname -s)" = Darwin ] || loi "Meeting OS chỉ chạy trên máy Mac."
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ] || loi "Meeting OS cần Mac chip Apple (M1 trở lên)."
  may=$(sw_vers -productVersion)
  [ "$(printf '%s\n14.4\n' "$may" | sort -V | head -1)" = 14.4 ] || loi "Meeting OS cần macOS 14.4 trở lên. Máy này đang dùng $may."
  [ -w "$dich" ] || loi "Tài khoản này không ghi được vào $dich. Hãy dùng tài khoản quản trị."
  pgrep -xq "Meeting OS" && [ -z "${MEETINGOS_DICH:-}" ] && loi "Hãy thoát Meeting OS trước, rồi chạy lại lệnh."
  tam=$(mktemp -d); o="$tam/o"
  trap 'hdiutil detach -quiet "'"$o"'" 2>/dev/null || true; rm -f "'"$tam"'/moi.json" "'"$tam"'/app.dmg"; rmdir "'"$o"'" "'"$tam"'" 2>/dev/null || true' EXIT
  curl -fsSL "$nguon/ban-moi.json" -o "$tam/moi.json" || loi "Không tải được thông tin bản mới. Hãy kiểm tra mạng."
  ban=$(plutil -extract version raw "$tam/moi.json"); ma=$(plutil -extract sha256 raw "$tam/moi.json")
  echo "Đang tải Meeting OS $ban…"
  curl -fL --progress-bar "$nguon/Meeting-OS-mac-arm64.dmg" -o "$tam/app.dmg" || loi "Tải bị dừng giữa chừng. Hãy chạy lại lệnh."
  [ "$(shasum -a 256 "$tam/app.dmg" | cut -d' ' -f1)" = "$ma" ] || loi "File tải về không khớp mã kiểm tra nên không cài. Hãy chạy lại lệnh."
  mkdir "$o"; hdiutil attach -quiet -nobrowse -readonly -mountpoint "$o" "$tam/app.dmg" || loi "Không mở được bộ cài."
  codesign --verify --deep "$o/$ten" || loi "Bộ cài bị hỏng nên không cài."
  # chép xong xuôi rồi mới thay bản cũ, và bản cũ vào Thùng rác chứ không xóa hẳn
  ditto "$o/$ten" "$dich/.$ten.moi"
  if [ -e "$dich/$ten" ]; then cu="$HOME/.Trash/Meeting OS $(date +%Y%m%d-%H%M%S).app"; mv "$dich/$ten" "$cu"; echo "Bản cũ đã chuyển vào Thùng rác."; fi
  mv "$dich/.$ten.moi" "$dich/$ten"
  echo "✓ Đã cài Meeting OS $ban. Cuộc họp cũ, nếu có, vẫn còn nguyên."
  [ -n "${MEETINGOS_DICH:-}" ] || open "$dich/$ten"
}
main
